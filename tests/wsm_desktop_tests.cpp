#include "wsm/runtime_idle.hpp"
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
    return 0;
}
