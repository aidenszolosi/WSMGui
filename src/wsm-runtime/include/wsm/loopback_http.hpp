#pragma once

#include <string>
#include <string_view>

namespace wsm::runtime {

// Allow the Manager served by wsmd and native loopback clients. Browsers supply
// Origin and Fetch Metadata for cross-origin requests. Host also binds the
// request to one of the local authorities used by the built-in clients.
inline bool allows_loopback_request(std::string_view request) {
    const auto headers_end = request.find("\r\n\r\n");
    const auto line_end = request.find("\r\n");
    if (headers_end == request.npos || line_end == request.npos) return false;

    std::string host;
    std::string_view origin, fetch_site;
    bool host_seen = false, origin_seen = false, fetch_site_seen = false;
    if (line_end == headers_end) return false;
    auto headers = request.substr(line_end + 2, headers_end - line_end - 2);
    while (!headers.empty()) {
        const auto end = headers.find("\r\n");
        const auto line = headers.substr(0, end);
        const auto colon = line.find(':');
        if (colon == line.npos || colon == 0 || line.front() == ' ' || line.front() == '\t') return false;
        std::string name(line.substr(0, colon));
        if (name.find_first_of(" \t") != name.npos) return false;
        for (auto& c : name) if (c >= 'A' && c <= 'Z') c = static_cast<char>(c - 'A' + 'a');
        auto value = line.substr(colon + 1);
        const auto start = value.find_first_not_of(" \t");
        value = start == value.npos ? std::string_view{} : value.substr(start, value.find_last_not_of(" \t") - start + 1);
        if (name == "host") {
            if (host_seen) return false;
            host_seen = true;
            host = value;
            for (auto& c : host) if (c >= 'A' && c <= 'Z') c = static_cast<char>(c - 'A' + 'a');
        } else if (name == "origin") {
            if (origin_seen) return false;
            origin_seen = true;
            origin = value;
        } else if (name == "sec-fetch-site") {
            if (fetch_site_seen) return false;
            fetch_site_seen = true;
            fetch_site = value;
        }
        if (end == headers.npos) break;
        headers.remove_prefix(end + 2);
    }

    if (!host_seen) return false;
    if (host == "127.0.0.1" || host == "localhost") {
        // The native Manager and app launcher omit the port in Host.
        if (origin_seen || fetch_site_seen) return false;
    } else if (host != "127.0.0.1:17421" && host != "localhost:17421") {
        return false;
    }
    if (origin_seen && origin != "http://" + host) return false;
    return !fetch_site_seen || fetch_site == "same-origin" || fetch_site == "none";
}

} // namespace wsm::runtime
