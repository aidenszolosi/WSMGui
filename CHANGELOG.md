# Changelog

## 0.2.7-desktop.1 (source)

- Merge upstream WSM v0.2.7, including compatible graphics, persistent display settings, USB reconnect, and the experimental macOS 27 workflow.
- Use the native Reims window for accelerated Desktop sessions and fall back to RFB for compatible graphics. Keep RFB AlphaCursor support and the versioned Desktop profile.
- Provide a launcher preset for 8 vCPUs, 8 GiB, and 2560×1440 and an optional Ctrl-to-Command helper for the native guest keyboard.

## 0.2.6-desktop.4

- Restrict browser requests to the local Manager origin and preserve the native loopback clients.
- Add a developer preview package, setup guide, and compatibility and support information.

## 0.2.6-desktop.3

- Apply desktop wallpaper changes through the active macOS user session and retry earlier skipped migrations when the Desktop session reconnects.
- Use native Windows caption actions, keep new windows inside the monitor's work area, and restore normal or maximized placement from fullscreen.
- Align native pixel scaling to whole client pixels and publish complete RFB updates. Reuse full-frame receive buffers without an extra CPU copy.
- Verify initial frames, dirty updates, resolution changes, disconnection, and reconnection with a hardware compositor test.

## 0.2.6-desktop.2

- Keep the host pointer visible inside the desktop viewport.
- Replace WSM's generated flat desktop backdrop with the available macOS default image. Journal the migration and honor later user choices.
- Reduce desktop capture wakeups on idle and input-only activity. Copy full-width RFB updates in one contiguous operation.
- Add a performance collector and Desktop stream counters for RFB payload, presentation retries and timing.

## 0.2.6-desktop.1

- Forked WSM v0.2.6 and added a native Desktop viewer with full QEMU scanout, fit and native pixel scaling, fullscreen, and reconnect handling.
- Reused the QMP input queue and focus-loss release logic. Added a Windows-friendly default and an optional Mac-native modifier profile.
- Added a versioned Dock and Finder profile, a Seamless startup option, and an Open Desktop action in Manager.
- Kept the desktop session running after viewer close, disabled desktop idle power actions, reserved the control port before runtime startup, and disabled upstream binary updates.
- Added viewport, input normalization, idle policy, and guest profile tests.
