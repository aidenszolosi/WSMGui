# WSMGui

WSMGui runs the full macOS desktop in a native Windows window. It builds on WSM v0.2.6 and its QEMU and Reims vGPU runtime. Desktop mode shows the guest's Dock, menu bar, wallpaper and apps together. Seamless mode keeps individual Mac app windows available on the Windows desktop.

## Start here

- [Build from a clean checkout and launch a Desktop test copy](docs/BUILDING.md)
- [Desktop changes and live verification](CHANGELOG.md) · [Testing](docs/TESTING.md)
- [Graphics architecture](docs/ARCHITECTURE.md) · [Performance diagnostics](docs/DESKTOP_DIAGNOSTICS.md)
- [Known issues](docs/KNOWN_ISSUES.md) · [Support](SUPPORT.md) · [Contributing](CONTRIBUTING.md)

## Windows compatibility

| Host | Current coverage |
| --- | --- |
| Windows x64, Intel or AMD | x64 build and headless checks in GitHub Actions. The live macOS desktop has been tested on Windows 11 with an Intel CPU and NVIDIA RTX 3060. GPU drivers and Windows Hypervisor Platform affect runtime support. |
| Windows 11 on Arm | The same x64 programs run under Windows emulation in CI. Live macOS, graphics performance and installer support on Arm require real hardware validation. |
| macOS and Linux | Git and documentation are accessible on these systems. The WSMGui host application uses Windows APIs and requires Windows. |

The current development build uses a completed WSM v0.2.6 runtime. Follow the build guide to stage it in a separate test install. At runtime, use **Open Desktop** in Manager and **F11** to toggle fullscreen.

## Upstream

WSMGui is based on [WSM v0.2.6](https://github.com/mxhm11cr/WSM/releases/tag/v0.2.6). See the [upstream repository](https://github.com/mxhm11cr/WSM) for upstream installers, demos and support, and [upstream pins and notices](docs/UPSTREAM.md) for the dependencies used here.
