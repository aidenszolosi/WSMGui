# WSMGui

[![Windows CI](https://github.com/aidenszolosi/WSMGui/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/aidenszolosi/WSMGui/actions/workflows/ci.yml)

WSMGui displays a running macOS guest in one resizable Windows window. It uses WSM's existing QEMU and Reims vGPU runtime, so you can use Finder, the Dock, the menu bar, and macOS apps together on the same desktop. Seamless mode remains available for individual Mac app windows.

## Try the developer preview

The x64 preview is an unsigned host overlay for a completed **WSM v0.2.6** runtime. Apply it to an offline copy of your test installation. In Manager, choose **Open Desktop**. Use **F11** for fullscreen and the window's system menu for native pixel scaling.

[Releases](https://github.com/aidenszolosi/WSMGui/releases) · [Preview setup and rollback](docs/PREVIEW.md) · [Build from source](docs/BUILDING.md)

| Host | Verified coverage |
| --- | --- |
| Windows 11 x64 with Intel and NVIDIA RTX 3060 | Live macOS desktop at 1920×1080. See the test record for input, wallpaper, window controls and frame measurements. |
| Windows x64 | GitHub Actions builds the host programs and runs the headless suite. Live coverage across other CPUs, GPUs and Windows versions remains limited. |
| Windows 11 on Arm | The x64 host build passes headless checks under emulation. Guest boot, live graphics and runtime performance on Arm remain unverified. |

The preview uses the Windows pointer over the guest display. Native Reims presentation, physical cursor behavior across more Windows configurations, and sustained 2560×1440 pacing are areas of active development. [Test results](docs/TESTING.md) · [Known issues](docs/KNOWN_ISSUES.md) · [Roadmap](docs/ROADMAP.md)

## Report a problem or contribute

[Open an issue](https://github.com/aidenszolosi/WSMGui/issues/new/choose) · [Collect diagnostics](SUPPORT.md) · [Contribute](CONTRIBUTING.md) · [Report a vulnerability](SECURITY.md)

## Current source

The source includes native Reims desktop presentation, an RFB fallback with hardware cursor support, and the Desktop guest profile for macOS animations, tiling, widgets, and notifications. It incorporates [WSM v0.2.7](https://github.com/mxhm11cr/WSM/releases/tag/v0.2.7), including its installer reuse, USB reconnect, and graphics compatibility changes. Use a completed v0.2.7 runtime for source testing. The preview download above still targets v0.2.6.

## Upstream and licensing

WSMGui is an independent fork of [WSM](https://github.com/mxhm11cr/WSM). The preview archive contains Windows host programs, UI files, a guest preferences script and notices. Users provide their own runtime and are responsible for complying with its license. Apple's standard macOS Tahoe license limits its virtualization grant to eligible Apple-branded systems. [Source license](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md) · [Apple macOS Tahoe license, §2](https://www.apple.com/legal/sla/docs/macOSTahoe.pdf#page=2)
