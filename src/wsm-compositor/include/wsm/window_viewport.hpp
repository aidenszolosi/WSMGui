#pragma once
#include <algorithm>
#include <cmath>

namespace wsm::compositor {
struct WindowViewport { float x = 0, y = 0, width = 0, height = 0; };
struct DesktopWindowBounds { int x, y, width, height; };
inline DesktopWindowBounds initial_desktop_window_bounds(int preferred_w, int preferred_h, DesktopWindowBounds work) {
    const int width = std::min(preferred_w, work.width);
    const int height = std::min(preferred_h, work.height);
    return {work.x + (work.width - width) / 2, work.y + (work.height - height) / 2, width, height};
}
inline WindowViewport window_viewport(int client_w, int client_h, int source_w, int source_h, bool fullscreen) {
    if (client_w <= 0 || client_h <= 0 || source_w <= 0 || source_h <= 0) return {};
    if (!fullscreen) return {0, 0, static_cast<float>(client_w), static_cast<float>(client_h)};
    const float scale = std::min(static_cast<float>(client_w) / source_w, static_cast<float>(client_h) / source_h);
    const float w = source_w * scale, h = source_h * scale;
    return {(client_w - w) / 2, (client_h - h) / 2, w, h};
}
inline WindowViewport desktop_viewport(int client_w, int client_h, int source_w, int source_h, bool native_pixels) {
    if (!native_pixels || client_w <= 0 || client_h <= 0 || source_w <= 0 || source_h <= 0)
        return window_viewport(client_w, client_h, source_w, source_h, true);
    return {static_cast<float>((client_w - source_w) / 2), static_cast<float>((client_h - source_h) / 2),
            static_cast<float>(source_w), static_cast<float>(source_h)};
}
inline int desktop_absolute_axis(int pixel, int span) {
    if (span <= 1) return 0;
    return static_cast<int>(std::clamp(pixel, 0, span - 1) * 32767LL / (span - 1));
}
inline bool viewport_point(WindowViewport view, int source_w, int source_h, int& x, int& y) {
    if (view.width <= 0 || view.height <= 0 || source_w <= 0 || source_h <= 0) return false;
    const bool inside = x >= view.x && y >= view.y && x < view.x + view.width && y < view.y + view.height;
    x = std::clamp(static_cast<int>(std::floor((x - view.x) * source_w / view.width)), 0, source_w - 1);
    y = std::clamp(static_cast<int>(std::floor((y - view.y) * source_h / view.height)), 0, source_h - 1);
    return inside;
}
}
