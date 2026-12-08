# WSM Desktop architecture

## Upstream

The full upstream clone resolved release v0.2.6 and the default development branch to commit 92e4b99. The only other fetched branch was a Dependabot branch. The branch comparison returned no changes. The attachment and local Downloads search yielded the specification and older upstream installers. A Desktop Preview package was unavailable.

The upstream installer stages the manager WebView2 UI, daemon, launchers, guest scripts, and the QEMU and Reims tooling. Provisioning acquires the macOS installer separately and writes a ready marker after installation. The runtime uses reims-ctl to own one QEMU process and QMP channels, with a loopback SSH port for guest utilities and a loopback RFB server for scanout. QEMU retains the upstream WHPX, storage, scanout pacing and USB keyboard patches. See [upstream source and build pins](UPSTREAM.md).

- **Runtime and guest.** wsm-runtime owns provisioning, QMP input, connection and power state, application registration, and clipboard and file services. The wsm-guest scripts run via the existing SSH connection. The upstream window reporter sets a solid backdrop and enumerates windows using CoreGraphics. The seamless capture loop crops those windows and masks overlapping content, then wsm-compositor presents each window.
- **Host rendering.** wsm-compositor already owns a D3D11 device, a DirectComposition target for each HWND, and DXGI flip-model presentation. Desktop mode uses one opaque swap chain for the QEMU BGRX display. RFB damage updates flow to its corresponding texture region. A resize creates a full upload before incremental updates resume.
- **Input.** A single aspect-preserving viewport drives both the visual transform and pointer conversion. It maps physical Win32 client pixels straight to the QEMU tablet's 0–32767 coordinate space, independent of macOS logical points. The shared QMP queue delivers keyboard and mouse reports. Desktop mode omits guest focus manipulation and the seamless close heuristics.
- **Session.** Desktop mode omits the seamless crop, dump, menu, fullscreen enforcement and Setup Assistant workers. The guest SSH watcher keeps clipboard and shared-drive integration. The RFB connection can present the boot or login screen before SSH is ready. Closing the viewer hides it and leaves macOS running. A startup setting selects Seamless mode.

~~~mermaid
flowchart LR
    Mac[macOS desktop] --> Reims[Reims graphics and QEMU scanout]
    Reims --> RFB[Loopback RFB]
    RFB --> FB[Host BGRX framebuffer]
    FB --> Desktop[DirectComposition desktop window]
    Desktop --> Input[Win32 input and viewport mapping]
    Input --> QMP[QMP tablet and keyboard]
    QMP --> Mac
~~~

## Presentation choices

| Path | Pacing and overhead | Input, scaling, and lifecycle | Maintenance |
| --- | --- | --- | --- |
| Reims native SDL3 window | The pinned Windows backend creates a Vulkan surface. Reims reports 59.94 Hz FIFO in a separate Intel host probe. Its hardware and workload differ from WSM's test host. | SDL has keyboard capture, a host release chord, fullscreen, and DPI handling. The window belongs to the QEMU process. The boot-time setting selects the presenter. | A candidate for lower scanning and upload cost. Test close and reopen, window ownership, integrations and package parity with WSM's patched QEMU before adoption. |
| QEMU RFB plus DirectComposition | Reuses the existing patched VNC readback, one CPU BGRX framebuffer and one D3D11 upload per damaged region. A 2560×1440 full frame is 14.1 MiB. Full-screen animation stresses readback and memory bandwidth. | Native fit and native pixels, window resize, fullscreen and close/reopen with the same runtime. QMP tablet coordinates follow the display, and Windows owns a subset of system chords. | Selected for the experimental build. Reuses WSM's Win32 host, QMP path and pinned graphics stack. |
| Cross-process GPU texture sharing | A shared texture could remove the CPU readback and upload if the Reims image format and synchronization can be exported to D3D11. | Would need explicit texture replacement on guest mode change, cursor composition, and device-loss recovery. | The pinned sources inspected expose a Vulkan window path. An out-of-process Windows scanout handle and fence contract remain unverified. Requires a new Reims/QEMU interface. |

In the read-only live probe, the patched desktop receiver took 119 ms to submit the first frame from an already running upstream guest, with 50 ms polling granularity. The compositor selected an RTX 3060 and created one HWND. The probe exercised fullscreen restoration and closing and reopening the HWND. See [test evidence](TESTING.md).

Reims source references include its [display controls](https://github.com/steelbrain/reims-vgpu/blob/3731afd9b13416a24f74ec27a90b3913aef2dcc0/README.md) and [Windows SDL3 implementation](https://github.com/steelbrain/reims-vgpu/blob/3731afd9b13416a24f74ec27a90b3913aef2dcc0/crates/reims-vgpu-window/src/native/windows.rs). The compositor follows the [DXGI dirty rectangle contract](https://learn.microsoft.com/en-us/windows/win32/direct3ddxgi/dxgi-1-2-presentation-improvements).

## Guest profile v1

The desktop profile removes recognized legacy Dock suppression values and Finder's WSM desktop suppression. It journals each changed key in the guest user's Library. Rollback restores missing values from that journal and preserves explicit values set since application. Desktop.2 also replaces the generated WSM backdrop with a readable built-in default and journals the replacement. Later user wallpaper choices survive reconnects and rollback.

The profile keeps existing launchd overrides. Spotlight, WindowManager settings, widgets, dynamic wallpaper services, and similar changes need individual validation on a test guest. WSM Desktop touches the existing user preference domains and its own state directory on the Data volume.
