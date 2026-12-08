#include "wsm/runtime_idle.hpp"
#include "wsm/loopback_http.hpp"
#include "wsm/window_viewport.hpp"

#include <iostream>

int main() {
    using namespace wsm::compositor;
    using namespace wsm::runtime;
    const auto fit = desktop_viewport(1200, 900, 2560, 1440, false);
    if (fit.x != 0 || fit.y != 112.5f || fit.width != 1200 || fit.height != 675) {
        std::cerr << "Non-matching aspect ratios must produce a centered image\n";
        return 1;
    }
    int x = 600, y = 450;
    if (!viewport_point(fit, 2560, 1440, x, y) || x != 1280 || y != 720) return 2;
    x = 1199; y = 880;
    if (viewport_point(fit, 2560, 1440, x, y) || y != 1439) return 3;
    const auto native = desktop_viewport(1200, 900, 2560, 1440, true);
    if (native.x != -680 || native.y != -270 || native.width != 2560 || native.height != 1440) return 4;
    if (desktop_viewport(0, 900, 2560, 1440, false).width != 0) return 5;
    if (desktop_absolute_axis(0, 1920) != 0 || desktop_absolute_axis(2559, 2560) != 32767 ||
        desktop_absolute_axis(1919, 3840) != 16379 || desktop_absolute_axis(99, 1) != 0 ||
        desktop_absolute_axis(-10, 1920) != 0) return 6;
    if (runtime_idle_ready(true, true, 0, false, 999999, true) ||
        !runtime_idle_ready(true, true, 0, false, 999999, false)) return 7;
    const auto native_odd = desktop_viewport(121, 111, 100, 120, true);
    if (native_odd.x != 10 || native_odd.y != -4 || native_odd.width != 100 || native_odd.height != 120) {
        std::cerr << "Native pixels must align to the client pixel grid when an axis has odd padding or crop\n";
        return 8;
    }
    x = 10; y = 0;
    if (!viewport_point(native_odd, 100, 120, x, y) || x != 0 || y != 4) return 9;
    const auto bounded = initial_desktop_window_bounds(1056, 680, {-1600, 45, 900, 600});
    if (bounded.x != -1600 || bounded.y != 45 || bounded.width != 900 || bounded.height != 600) return 10;
    const auto centered = initial_desktop_window_bounds(1056, 680, {1920, 30, 1400, 860});
    if (centered.x != 2092 || centered.y != 120 || centered.width != 1056 || centered.height != 680) return 11;
    if (!allows_loopback_request("GET / HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n") ||
        !allows_loopback_request("POST /local HTTP/1.1\r\nHost: 127.0.0.1:17421\r\n"
                                 "Origin: http://127.0.0.1:17421\r\nSec-Fetch-Site: same-origin\r\n\r\n") ||
        !allows_loopback_request("GET / HTTP/1.1\r\nhOSt: LOCALHOST:17421\r\nSec-Fetch-Site: none\r\n\r\n")) {
        std::cerr << "Expected the native launcher and Manager requests to be accepted\n";
        return 12;
    }
    if (allows_loopback_request("GET / HTTP/1.1\r\nHost: example.invalid:17421\r\n\r\n") ||
        allows_loopback_request("POST /local HTTP/1.1\r\nHost: 127.0.0.1:17421\r\nOrigin: null\r\n\r\n") ||
        allows_loopback_request("GET / HTTP/1.1\r\nHost: 127.0.0.1:17421\r\nSec-Fetch-Site: cross-site\r\n\r\n") ||
        allows_loopback_request("GET / HTTP/1.1\r\nHost: 127.0.0.1:17421\r\nHost: 127.0.0.1:17421\r\n\r\n")) {
        std::cerr << "Expected foreign browser origins, hosts and duplicate authority to be rejected\n";
        return 13;
    }
    return 0;
}
