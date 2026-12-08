# Roadmap

The developer preview starts with a full macOS desktop in a Windows window. The next work focuses on the experience inside that window.

- Verify the guest cursor and physical input across focus changes, mixed DPI and multiple monitors.
- Measure scrolling, dragging and fullscreen motion at 2560×1440. Compare frame pacing and input latency with Reims' native Vulkan window on the same VM and host.
- Restore more desktop behavior where the guest supports it, including window animations, transparency, Mission Control and native tiling.
- Expand live compatibility coverage across Windows builds, GPU vendors, and Windows on Arm.

See [current test coverage](TESTING.md) and [graphics architecture](ARCHITECTURE.md).
