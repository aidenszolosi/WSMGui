# Validation

## Automated checks

Run Release CTest on Windows. The desktop tests exercise fit and 1:1 scaling, pointer normalization, and the desktop idle policy. The shell profile test exercises application, reconnect, rollback, preservation of preferences changed later, and a non-WSM Dock profile. It runs with Git Bash when available. Desktop.3 adds a real D3D11 compositor test with a simulated RFB server on an ephemeral loopback port. It exercises full and dirty-rectangle uploads, resolution changes, disconnect and reconnect. The test also checks the direct receive-buffer handoff for complete frames.

The Desktop.3 x64 Release build succeeded with Visual Studio Build Tools 17.12 and Windows SDK 10.0.22621. Eleven of twelve tests ran and passed. The existing storage test, passed on an earlier build, requires 59.7 GB free on a single drive. The retained VM copy left less free space on the test drives. Earlier smoke tests covered Desktop and Seamless startup settings, refusal to open an unprovisioned desktop, duplicate-daemon rejection and rejection of the upstream installer request.

## Live test procedure

1. Boot a private clone from the Manager's Open Desktop action. Check that one native desktop window appears and the guest reaches the Finder and the Dock. Exercise a menu, a mouse click, and keyboard input using an ordinary macOS application.
2. Exercise fullscreen, restore, minimize, resizing, letterboxing, DPI changes, and native pixel scaling. Test the center and four edges of the visible viewport. Capture an actual guest mode change before declaring dynamic resolution functional.
3. Hold an editing modifier or a mouse button, move focus away, and check in the guest that it was released. Repeat around fullscreen exit and suspension.
4. Close the viewer and reopen it without losing the running apps. Leave the guest idle beyond the upstream idle threshold. Test explicit suspend/resume, guest-originated logout, and Apple-menu shutdown or restart.
5. Test bidirectional text clipboard, file access, drag and drop, audio, and USB where supported. Verify that a Seamless startup preserves application windows and existing integrations.
6. Apply and roll back the guest profile on the copy. Verify the original disk and Windows installation after the clone is shut down.

## Baseline

The Windows 11 test host reported build 26320, RTX 3060, about 16 GB of RAM, and a 2560×1440 display at 179 Hz. The installed upstream daemon reported v0.2.6. During one 10.6-second uncontrolled sample of the live guest, QEMU used 20.30% of total logical CPU capacity and had a 2973 MiB working set. The daemon used 0.68% CPU and had a 34 MiB working set. The VM allocation was 8 vCPUs and 8192 MiB. These values describe that sample rather than a repeatable idle benchmark.

Upstream publishes approximately 60 FPS for its tested application-streaming workload, 31 ms median key-to-pixels, 29 ms click-to-pixels, and 57 ms for full-screen content change. See [the upstream v0.2.6 measurements](https://github.com/mxhm11cr/WSM/releases/tag/v0.2.6).

The read-only desktop probe connected to the same live guest through shared RFB and submitted a frame in 119 ms with 50 ms polling granularity. It confirmed one native HWND on the RTX 3060 and fullscreen, window restoration, close and reopen. No guest commands or input were connected to the probe.

## Private clone on USB storage

The offline copy passed disk-size validation, SHA-256 verification of sixteen evenly spaced disk samples and the full UEFI variable file, and a qcow2 backing-chain check. The copied VM's two persisted input and capture socket paths were moved into its separate Reims registration.

The clone reached its macOS 26.7.3 user session at about 433 seconds. The viewer presented the macOS boot screen, and the daemon reported one native Desktop window and zero seamless windows. The raw RFB source reported 1920×1080 and produced black pixels after login during that USB-backed test. A separate RFB client confirmed the same source behavior.

Close, reopen, suspend and resume kept the same VM PID. Resume returned ready in 316 ms in one trial. The Dock and Finder preference migration applied, rolled back, and reapplied in the cloned macOS session. The live check found that Finder could remain stopped after a plain kill. The profile now restarts Finder through its launch agent, and both the updated shell test and the live rollback and reapply check passed.

## SSD-backed retry

The copy-on-write retry used the offline original disk as a read-only backing image while QEMU wrote to a separate test overlay. The guest reached its user session in 114.8 seconds. After the boot overlay cleared, the full 1920×1080 scanout contained the Dock, menu bar, notifications, and ordinary macOS windows. The host still had one Desktop viewer and zero seamless windows.

With the viewer in the foreground, a Windows right-click opened the macOS desktop context menu. Escape closed the menu, and the observed menu region returned to its prior pixels. The test saw 12,570 sampled pixel changes while the menu was open. Earlier tests that posted synthetic Win32 click messages did not demonstrate a visual response.

The retry exercised the real display and the mouse and keyboard path. Sustained typing, custom modifier mappings, guest-originated restart, and native Reims performance were outside the verified live checks.

For a performance comparison, use the same copied image, VM allocation and workloads for each path. Record cold start, resume, input-to-visible-pixel time, mean FPS and frame p95/p99, host process CPU and working set, per-engine GPU utilization, and guest memory. Retain at least one active scrolling and one full-screen animation sample.

## Desktop.3 GUI follow-up

The live Desktop.3 copy reached the macOS session with a 1920×1080 RFB source and zero seamless windows. AppKit reported the macOS default desktop image after automatic migration. A separate apply and rollback check restored the flat WSM image on the same copy. A synthetic Win32 window exercised standard caption maximize, minimize, close, fullscreen and restoration to both normal and maximized placement. Existing Seamless fullscreen tests also passed.

The earlier SSD-backed test confirmed a physical right-click and Escape through the Desktop viewer. The Desktop.3 live input fixture could not confirm the physical target HWND. It left the real pointer and keyboard test inconclusive for that build. The RFB resize case passed against the simulated server. Real guest display-mode changes, multi-monitor transitions, Windows Snap Layouts and a live native-Reims comparison remain open. [Desktop graphics and memory diagnostics](DESKTOP_DIAGNOSTICS.md)
