#include <winsock2.h>
#include <windows.h>

#include "wsm/window_streamer.hpp"

#include <algorithm>
#include <array>
#include <charconv>
#include <chrono>
#include <cstdint>
#include <filesystem>
#include <iostream>
#include <span>
#include <stdexcept>
#include <string>
#include <string_view>
#include <system_error>
#include <thread>
#include <utility>
#include <vector>

namespace {

using namespace std::chrono_literals;
using wsm::compositor::RootlessCompositor;
using wsm::runtime::WindowStreamer;
using Bytes = std::vector<uint8_t>;

constexpr uint32_t kDesktopSize = 0xffffff21u;
constexpr uint32_t kAlphaCursor = 0xfffffec6u;
constexpr std::string_view kVersion = "RFB 003.008\n";
constexpr std::array<uint8_t, 16> kPixelFormat{32, 24, 0, 1, 0, 255, 0, 255, 0, 255, 16, 8, 0, 0, 0, 0};

void require(bool condition, std::string_view message) {
    if (!condition) throw std::runtime_error(std::string(message));
}

class Winsock {
public:
    Winsock() {
        WSADATA data{};
        require(WSAStartup(MAKEWORD(2, 2), &data) == 0, "WSAStartup failed");
    }
    ~Winsock() { WSACleanup(); }
};

class Socket {
public:
    explicit Socket(SOCKET handle) : handle_(handle) {
        require(handle_ != INVALID_SOCKET, "Could not open loopback socket");
    }
    Socket(const Socket&) = delete;
    Socket& operator=(const Socket&) = delete;
    Socket(Socket&& other) noexcept : handle_(std::exchange(other.handle_, INVALID_SOCKET)) {}
    ~Socket() { close(); }
    SOCKET get() const { return handle_; }
    void close() {
        if (handle_ != INVALID_SOCKET) closesocket(std::exchange(handle_, INVALID_SOCKET));
    }

private:
    SOCKET handle_;
};

class ScratchRoot {
public:
    ScratchRoot() : path(std::filesystem::temp_directory_path() /
        ("wsm-desktop-rfb-" + std::to_string(GetCurrentProcessId()) + "-" + std::to_string(GetTickCount64()))) {
        require(std::filesystem::create_directory(path), "Could not create an isolated streamer root");
    }
    ~ScratchRoot() {
        std::error_code error;
        std::filesystem::remove_all(path, error);
    }
    const std::filesystem::path path;
};

void append_u16(Bytes& bytes, uint16_t value) {
    bytes.push_back(static_cast<uint8_t>(value >> 8));
    bytes.push_back(static_cast<uint8_t>(value));
}

void append_u32(Bytes& bytes, uint32_t value) {
    append_u16(bytes, static_cast<uint16_t>(value >> 16));
    append_u16(bytes, static_cast<uint16_t>(value));
}

void send_bytes(SOCKET socket, std::span<const uint8_t> bytes) {
    while (!bytes.empty()) {
        const int sent = send(socket, reinterpret_cast<const char*>(bytes.data()), static_cast<int>(bytes.size()), 0);
        require(sent > 0, "Could not send mock RFB data");
        bytes = bytes.subspan(static_cast<size_t>(sent));
    }
}

Bytes receive_bytes(SOCKET socket, size_t count) {
    Bytes bytes(count);
    std::span<uint8_t> remaining(bytes);
    while (!remaining.empty()) {
        const int received = recv(socket, reinterpret_cast<char*>(remaining.data()), static_cast<int>(remaining.size()), 0);
        require(received > 0, "Timed out or disconnected while receiving RFB client data");
        remaining = remaining.subspan(static_cast<size_t>(received));
    }
    return bytes;
}

void expect_request(SOCKET socket, bool incremental, uint16_t width, uint16_t height) {
    Bytes expected{3, static_cast<uint8_t>(incremental), 0, 0, 0, 0};
    append_u16(expected, width);
    append_u16(expected, height);
    require(receive_bytes(socket, expected.size()) == expected, "Unexpected framebuffer update request");
}

Socket accept_client(SOCKET listener, uint16_t width, uint16_t height) {
    fd_set readable;
    FD_ZERO(&readable);
    FD_SET(listener, &readable);
    timeval deadline{5, 0};
    require(select(0, &readable, nullptr, nullptr, &deadline) == 1, "Streamer did not connect to the mock RFB port");
    Socket client(accept(listener, nullptr, nullptr));
    const SOCKET socket = client.get();
    const DWORD timeout = 5000;
    const auto* timeout_bytes = reinterpret_cast<const char*>(&timeout);
    require(setsockopt(socket, SOL_SOCKET, SO_RCVTIMEO, timeout_bytes, sizeof(timeout)) == 0 &&
            setsockopt(socket, SOL_SOCKET, SO_SNDTIMEO, timeout_bytes, sizeof(timeout)) == 0,
            "Could not set mock RFB socket timeouts");

    const Bytes version(kVersion.begin(), kVersion.end());
    send_bytes(socket, version);
    require(receive_bytes(socket, version.size()) == version, "Unexpected RFB client version");
    send_bytes(socket, std::array<uint8_t, 2>{1, 1}); // One security type, None.
    require(receive_bytes(socket, 1) == Bytes{1}, "Client did not select the offered security type");
    send_bytes(socket, std::array<uint8_t, 4>{});
    require(receive_bytes(socket, 1) == Bytes{1}, "Client did not request a shared connection");

    Bytes server_init;
    append_u16(server_init, width);
    append_u16(server_init, height);
    server_init.insert(server_init.end(), kPixelFormat.begin(), kPixelFormat.end());
    constexpr std::string_view name = "WSM mock framebuffer";
    append_u32(server_init, static_cast<uint32_t>(name.size()));
    server_init.insert(server_init.end(), name.begin(), name.end());
    send_bytes(socket, server_init);

    Bytes expected_format(4, 0);
    expected_format.insert(expected_format.end(), kPixelFormat.begin(), kPixelFormat.end());
    require(receive_bytes(socket, expected_format.size()) == expected_format, "Client did not request BGRX pixels");
    const auto encodings_header = receive_bytes(socket, 4);
    const size_t count = (static_cast<size_t>(encodings_header[2]) << 8) | encodings_header[3];
    require(encodings_header[0] == 2 && count <= 32, "Unexpected SetEncodings message");
    const auto encodings = receive_bytes(socket, 4 * count);
    bool accepts_raw = false;
    bool accepts_resize = false;
    bool accepts_cursor = false;
    for (size_t index = 0; index < encodings.size(); index += 4) {
        uint32_t encoding = 0;
        for (size_t byte = 0; byte < 4; ++byte) encoding = (encoding << 8) | encodings[index + byte];
        accepts_raw |= encoding == 0;
        accepts_resize |= encoding == kDesktopSize;
        accepts_cursor |= encoding == kAlphaCursor;
    }
    require(accepts_raw && accepts_resize && accepts_cursor,
            "Client did not advertise Raw, DesktopSize, and AlphaCursor support");
    expect_request(socket, false, width, height);
    return client;
}

void send_rect(SOCKET socket, uint16_t x, uint16_t y, uint16_t width, uint16_t height,
               uint32_t encoding, const std::array<uint8_t, 4>& color = {}) {
    Bytes update{0, 0, 0, 1}; // FramebufferUpdate with one rectangle.
    append_u16(update, x);
    append_u16(update, y);
    append_u16(update, width);
    append_u16(update, height);
    append_u32(update, encoding);
    if (encoding == 0) {
        const size_t pixels = static_cast<size_t>(width) * height;
        update.reserve(update.size() + pixels * color.size());
        for (size_t pixel = 0; pixel < pixels; ++pixel) update.insert(update.end(), color.begin(), color.end());
    }
    send_bytes(socket, update);
}

void send_alpha_cursor(SOCKET socket, uint16_t hot_x, uint16_t hot_y, uint16_t width, uint16_t height,
                       const std::array<uint8_t, 4>& color = {}) {
    Bytes update{0, 0, 0, 1}; // FramebufferUpdate with one cursor pseudo-rectangle.
    append_u16(update, hot_x);
    append_u16(update, hot_y);
    append_u16(update, width);
    append_u16(update, height);
    append_u32(update, kAlphaCursor);
    append_u32(update, 0); // Raw subencoding word
    const size_t pixels = static_cast<size_t>(width) * height;
    update.reserve(update.size() + pixels * color.size());
    for (size_t pixel = 0; pixel < pixels; ++pixel) update.insert(update.end(), color.begin(), color.end());
    send_bytes(socket, update);
}

int64_t number_field(std::string_view json, std::string_view field) {
    const std::string prefix = '"' + std::string(field) + "\":";
    const auto position = json.find(prefix);
    require(position != std::string_view::npos, "Missing Desktop metric " + std::string(field));
    json.remove_prefix(position + prefix.size());
    int64_t number = 0;
    const auto result = std::from_chars(json.data(), json.data() + json.size(), number);
    require(result.ec == std::errc{}, "Invalid Desktop metric " + std::string(field));
    return number;
}

bool dimensions_and_bytes(std::string_view metrics, int width, int height, int64_t bytes) {
    return number_field(metrics, "width") == width && number_field(metrics, "height") == height &&
           number_field(metrics, "rfb_raw_bytes") == bytes;
}

bool has_desktop(RootlessCompositor& compositor, std::string_view title, uint64_t presented) {
    const auto windows = compositor.list_windows();
    return std::ranges::any_of(windows, [&](const auto& window) {
        return window.window_id == WindowStreamer::kDesktopId && window.visible &&
               window.title == title && window.frames_presented == presented;
    });
}

template<typename Predicate>
bool wait_for(Predicate predicate) {
    const auto deadline = std::chrono::steady_clock::now() + 5s;
    while (!predicate()) {
        if (std::chrono::steady_clock::now() >= deadline) return false;
        std::this_thread::sleep_for(10ms);
    }
    return true;
}

void expect_present(WindowStreamer& streamer, RootlessCompositor& compositor, uint64_t total_frames,
                    uint64_t swapchain_frames, int width, int height, int64_t bytes) {
    const bool presented = wait_for([&] {
        const auto metrics = streamer.desktop_metrics_json();
        return streamer.vnc_live() && streamer.frames_presented() == total_frames &&
               has_desktop(compositor, "WSM Desktop", swapchain_frames) &&
               dimensions_and_bytes(metrics, width, height, bytes) &&
               number_field(metrics, "rfb_to_present_ms") >= 0;
    });
    require(presented, "Expected hardware presentation for frame " + std::to_string(total_frames) +
        "; streamer submitted " + std::to_string(streamer.frames_presented()) +
        ", metrics: " + streamer.desktop_metrics_json());
}

} // namespace

int main() {
    try {
        RootlessCompositor compositor;
        std::string error;
        if (!compositor.start({}, error)) {
            if (error == "D3D11CreateDevice failed") {
                std::cout << "SKIP: D3D11 hardware device unavailable\n";
                return 77;
            }
            throw std::runtime_error("Could not start DirectComposition: " + error);
        }
        require(!compositor.gpu_adapter_name().empty(), "The hardware compositor did not report a DXGI adapter");

        Winsock winsock;
        Socket listener(WSASocketW(AF_INET, SOCK_STREAM, IPPROTO_TCP, nullptr, 0,
                                  WSA_FLAG_OVERLAPPED | WSA_FLAG_NO_HANDLE_INHERIT));
        sockaddr_in address{};
        address.sin_family = AF_INET;
        address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
        require(bind(listener.get(), reinterpret_cast<const sockaddr*>(&address), sizeof(address)) == 0 &&
                listen(listener.get(), 1) == 0, "Could not listen on an ephemeral loopback port");
        int address_size = sizeof(address);
        require(getsockname(listener.get(), reinterpret_cast<sockaddr*>(&address), &address_size) == 0 &&
                address.sin_port != 0, "Could not obtain the mock RFB port");

        // Without a ready marker in this empty root, WindowStreamer never starts guest SSH.
        ScratchRoot scratch;
        WindowStreamer streamer(compositor, scratch.path.string(), true, false, ntohs(address.sin_port));
        streamer.start();
        require(streamer.open_desktop(), "Could not open the desktop viewer");
        require(wait_for([&] { return has_desktop(compositor, "WSM Desktop - Waiting for macOS", 0); }),
                "Viewer did not show its initial waiting window");

        constexpr uint16_t width = 96, height = 64;
        auto client = accept_client(listener.get(), width, height);
        send_rect(client.get(), 0, 0, width, height, 0, {20, 140, 230, 0});
        expect_request(client.get(), true, width, height);
        int64_t bytes = width * height * 4;
        expect_present(streamer, compositor, 1, 1, width, height, bytes);

        constexpr uint16_t patch_width = 16, patch_height = 8;
        send_rect(client.get(), 3, 4, patch_width, patch_height, 0, {180, 70, 45, 0});
        expect_request(client.get(), true, width, height);
        bytes += patch_width * patch_height * 4;
        expect_present(streamer, compositor, 2, 2, width, height, bytes);

        send_alpha_cursor(client.get(), 1, 2, 4, 4, {255, 255, 255, 255});
        send_alpha_cursor(client.get(), 0, 0, 0, 0);
        require(wait_for([&] {
            return number_field(streamer.desktop_metrics_json(), "cursor_updates") == 2;
        }), "Expected two AlphaCursor updates to be applied without stalling");
        require(streamer.frames_presented() == 2, "AlphaCursor updates should not trigger pixel frame counts");

        constexpr uint16_t resized_width = 128, resized_height = 80;
        send_rect(client.get(), 0, 0, resized_width, resized_height, kDesktopSize);
        expect_request(client.get(), false, resized_width, resized_height);
        require(dimensions_and_bytes(streamer.desktop_metrics_json(), resized_width, resized_height, bytes) &&
                streamer.frames_presented() == 2, "DesktopSize presented or counted an update without pixels");
        send_rect(client.get(), 0, 0, resized_width, resized_height, 0, {76, 190, 35, 0});
        expect_request(client.get(), true, resized_width, resized_height);
        bytes += resized_width * resized_height * 4;
        expect_present(streamer, compositor, 3, 1, resized_width, resized_height, bytes);

        client.close();
        require(wait_for([&] {
            return !streamer.vnc_live() && has_desktop(compositor, "WSM Desktop - Waiting for macOS", 0) &&
                   dimensions_and_bytes(streamer.desktop_metrics_json(), 0, 0, bytes);
        }), "Viewer did not clear presentation and report disconnection");

        constexpr uint16_t reconnect_width = 64, reconnect_height = 48;
        const auto reconnected = accept_client(listener.get(), reconnect_width, reconnect_height);
        send_rect(reconnected.get(), 0, 0, reconnect_width, reconnect_height, 0, {200, 120, 40, 0});
        expect_request(reconnected.get(), true, reconnect_width, reconnect_height);
        bytes += reconnect_width * reconnect_height * 4;
        expect_present(streamer, compositor, 4, 1, reconnect_width, reconnect_height, bytes);
        require(number_field(streamer.desktop_metrics_json(), "full_frame_handoffs") == 3,
                "Expected direct buffer handoff for each of the three full-frame updates");

        std::cout << "PASS: four hardware presentations on " << compositor.gpu_adapter_name()
                  << ", including a dirty rectangle, DesktopSize, disconnect and reconnect; "
                  << bytes << " raw RFB bytes\n";
        return 0;
    } catch (const std::exception& error) {
        std::cerr << "Desktop RFB integration test failed: " << error.what() << '\n';
        return 1;
    }
}
