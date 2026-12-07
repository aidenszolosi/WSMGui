# Changelog

## 0.2.6-desktop.1

- Forked WSM v0.2.6 and added a native Desktop viewer with full QEMU scanout, fit and native pixel scaling, fullscreen, and reconnect handling.
- Reused the QMP input queue and focus-loss release logic. Added a Windows-friendly default and an optional Mac-native modifier profile.
- Added a versioned Dock and Finder profile, a Seamless startup option, and an Open Desktop action in Manager.
- Kept the desktop session running after viewer close, disabled desktop idle power actions, reserved the control port before runtime startup, and disabled upstream binary updates.
- Added viewport, input normalization, idle policy, and guest profile tests.
