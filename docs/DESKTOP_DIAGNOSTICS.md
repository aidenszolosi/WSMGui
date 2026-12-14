# WSM Desktop cursor, wallpaper and performance

The viewer keeps the Windows cursor visible over the macOS viewport. The guest's cursor artwork and shape changes remain outside this renderer's current support.

Desktop.3 applies recognized wallpaper changes in the active macOS graphical session. It replaces only the original WSM flat backdrop with the system image, records the migration for rollback, and preserves later user choices. Desktop.2 had marked its check complete while the same live session still reported the legacy backdrop. On the test copy, running the revised script changed the reported selection to the macOS default, and rollback restored the legacy image. [Apple AppKit wallpaper API](https://developer.apple.com/documentation/appkit/nsworkspace/desktopimageurl%28for%3A%29)

The viewer uses Windows minimize, maximize and close controls. F11 switches to fullscreen and restores the preceding size, position and maximized state. The window opens inside the active monitor's work area, and native pixel mode places unscaled pixels on the client pixel grid.

## Capture a slow Desktop session

Keep the Desktop viewer active and reproduce the lag by scrolling or moving a window during the sample. Run this command from the extracted build or source root.

~~~powershell
.\scripts\collect-desktop-performance.ps1 -Seconds 15
~~~

The report includes CPU and working set by process, GPU engine activity, Windows memory and paging counters, the host adapter, raw RFB throughput, full-frame buffer handoffs, DXGI retries and compositor submissions per second. Negative timing values mean the event has yet to be observed. RFB-to-present is the most recent interval from reception of a complete update to an accepted DXGI submission. QMP input acknowledgement to next present can include an unrelated guest update. Both counters describe stages of the path, and physical input-to-visible-pixel latency requires a separate measurement. The sample contains counters and process metadata.

## Live findings on this PC

The host had 15.7 GiB of usable RAM and the guest was configured for 8 GiB and eight vCPUs. During the slow Desktop session, Windows had as little as 208 MiB available, used about 97% of its memory commit limit and peaked at about 14,463 pages read from disk per second in a three-sample check. This coincided with large swings in the VM's working set and in the rate at which the test application could generate updates. If this machine becomes slow again, test 6 GiB for the copied VM in Manager under **Settings → Resources** and repeat the same workload. Measure guest paging as well before settling on the new allocation.

Both Desktop builds ran a synthetic 1280×720 AppKit animation inside a 1920×1080 guest on the same SSD-backed overlay and RTX 3060. The builds ran at different times and guest activity differed. The results describe observed operating points.

| Sample | Submissions per second | Raw RFB | Guest animation updates per second | QEMU GPU engine peak | Viewer 3D engine peak |
| --- | ---: | ---: | ---: | ---: | ---: |
| Desktop.2 | 42.7 | 133.3 MiB/s | 42.5 | 27.2% | 7.6% |
| Desktop.3 fixed-interval repeat | 33.5 | 106.9 MiB/s | 37.2 | unavailable in this sample | unavailable in this sample |

Both samples recorded zero DXGI retries and a final RFB-to-DXGI value between 1 and 2 ms. A separate Desktop.3 sample measured 29.4% QEMU graphics engine peak and 5.3% viewer 3D peak, with a slower guest workload. The results establish active GPU acceleration for both processes. Performance gains from the framebuffer change, guest-to-screen latency and the native Reims frame rate require a controlled comparison.

## What the framebuffer path costs

Both the guest's QEMU process and the Windows D3D11 compositor use the RTX 3060 on this PC. The path between those processes still copies raw pixels through loopback. At 60 full updates per second, 1080p BGRX requires about 475 MiB/s and 4K requires about 1.85 GiB/s. Actual traffic depends on the damaged area. Desktop.3 reuses the receive allocation for complete scanouts, removing one CPU copy for those rectangles. The viewer continues uploading only the changed area for partial updates.

Fit-to-window only changes Windows presentation size. Set the guest display to 1920×1080 or below to decrease framebuffer traffic. The same Mac image reached its desktop much faster in the SSD-backed test. The full copy on the USB hard drive took about 433 seconds to reach the guest session and continued to produce black pixels during the early display check. The first SSD-backed attempt reached the guest session in 115 seconds and then displayed the Dock and desktop.

The native Reims display is a separate Vulkan path. At the pinned version, it follows the monitor refresh rate, exposes the guest cursor and uses its own window lifecycle. Its close button prompts for VM power-off. The pinned interface creates the SDL window with the graphics device. WSMGui can reopen a hidden native window through Manager. The Reims window retains its own power-off prompt. [Pinned Reims window features](https://github.com/steelbrain/reims-vgpu/blob/3731afd9b13416a24f74ec27a90b3913aef2dcc0/crates/reims-vgpu-window/features.md#L731-L762)

In two separate 12-second samples on the same test VM, mean virtual-disk reads were 75.75 ms on HDD and 3.38 ms on NVMe. Mean writes were 54.85 ms and 1.20 ms. The SSD sample had no flushes. The workloads differed, so these are observations of the two sessions.
