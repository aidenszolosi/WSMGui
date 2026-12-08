# Known issues

- Guest resolution remains under guest control. The viewer responds to RFB size changes and preserves the aspect ratio. Native pixels crop the display if the window cannot contain it.
- Mode and keyboard profile changes take effect on daemon restart. The fork retains the original seamless trim and backdrop when Seamless is selected. Preserve a backup before switching an existing guest whose desktop preferences you need.
- The Windows shell owns some Win and Alt chords. The Mac-native profile maps keys Windows delivers to the guest. F11 and Ctrl+Alt+Esc are host controls.
- The profile focuses on Dock and Finder. Desktop.3 can migrate the generated WSM wallpaper on the active main-screen Space. Spotlight and other desktop services may retain upstream restrictions.
- Display mode uses Desktop by default, with background operation even after closing the viewer. Suspend or shut down explicitly in Manager to free runtime resources.
- The existing QEMU integration uses fixed loopback ports. Leave upstream WSM stopped throughout a fork test. A staged copy needs a separate Reims registration.
- The full copy on USB storage reached SSH before the framebuffer showed a usable desktop and still showed black during the observation. An SSD-backed copy-on-write retry successfully showed the macOS desktop and responded to input.
- The host binaries are experimental, unsigned, x64, and use the existing WebView2 runtime. The upstream updater is disabled for the fork.
