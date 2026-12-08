# WSMGui development log

## Desktop.3 and GitHub setup

The existing test installation matches the Desktop.3 binaries. This revision restores the recognized macOS wallpaper in the graphical session, keeps the Windows pointer available, uses native Windows title-bar controls, and removes an extra CPU copy for complete framebuffer updates. The private GitHub repository now has the tested implementation on its setup branch. Windows CI covers x64 binaries on x64 and Arm hosts. [Changelog](../CHANGELOG.md) · [Live verification](TESTING.md)

## 2026-12-07 · Architecture and prototype

The objective is a native Windows window that can boot and interact with the full macOS desktop from an existing WSM installation. Windows integration for individual Mac apps remains available in Seamless mode.

1. Cloned upstream WSM with history and compared `v0.2.6` to the fetched `main`. Both resolved to `92e4b99a743180aa0626fb4958c50ef61bf4d278`. Reviewed runtime orchestration, display capture, QMP input, guest provisioning, the Reims Windows presenter, build, CI, and packaging. The supplied material contained the specification. A Desktop Preview package was unavailable.
2. Chose a single HWND with an opaque DirectComposition swap chain fed by QEMU's existing loopback framebuffer. This path preserves the existing virtual GPU and reuse of QMP input. The [architecture record](ARCHITECTURE.md) includes the native Reims window and cross-process GPU texture sharing as alternatives, with their verification needs.
3. Added a Desktop startup mode and an Open Desktop action in Manager. The prototype includes fit and native pixel scaling, fullscreen, mapped mouse and keyboard input, focus-loss handling, and connection recovery. A versioned profile journals recognized Dock and Finder overrides before restoring desktop behavior. Desktop mode omits seamless window projection and idle-triggered power actions.
4. Built Windows x64 Release targets with MSVC. In a live, read-only probe on an RTX 3060, the viewer presented the already-running guest in one HWND. The probe exercised fullscreen, window restoration, close, and reopen. [Testing](TESTING.md) records the boundary between the probe and interactive VM validation.
5. Reserved the control port before daemon initialization, required an explicit test installation root, and disabled the upstream updater for the experimental build. An offline copy workflow was initiated in the main development chat for further testing. The copied guest and its installation data stay local.
6. Established the private WSMGui repository with the upstream commit history and a point-in-time copy of the development work. The original development checkout remains independent. Record subsequent measurements and changes as new dated entries and commits.

## What to record for each milestone

- The guest and host configuration, the exact commit and build configuration, and the workload or test command.
- Observed outcomes, failure traces with private data removed, and known coverage gaps.
- The motivation for each architectural decision and the conditions under which it should be revisited.

## WSLg influence

Use WSLg as a product reference for how a guest GUI can feel integrated with Windows. Keep app launch and Windows-facing behavior straightforward, while making the full guest desktop easy to open and close. WSMGui's prototype carries the macOS display through WSM's existing QEMU and Reims runtime. [Microsoft WSLg](https://github.com/microsoft/wslg).
