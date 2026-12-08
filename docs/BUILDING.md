# Build and try WSM Desktop

## Configure and build

Use x64 Windows, Visual Studio 2022 with Desktop development with C++, Windows SDK 10.0.22621 or newer, CMake 3.25 or newer, and the WebView2 Runtime. From the source root in PowerShell, acquire the SDK pinned by CI and build with MSVC.

~~~powershell
$wv = '1.0.4370.26'
$package = Join-Path $PWD 'build/webview2.zip'
New-Item -ItemType Directory -Force build | Out-Null
Invoke-WebRequest "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$wv/microsoft.web.webview2.$wv.nupkg" -OutFile $package
Expand-Archive -LiteralPath $package -DestinationPath third_party/webview2 -Force
cmake -S . -B build/native -G 'Visual Studio 17 2022' -A x64
cmake --build build/native --config Release --parallel
ctest --test-dir build/native -C Release --output-on-failure
~~~

Use Debug in both build and CTest commands for a debug build. For the storage test, configure WSM_STORAGE_TEST_WORKDIR to an existing scratch directory on a volume with at least 59.7 GB available. The test checks the production storage selector's free-space requirement.

Build outputs are under build/native/bin/Release. For the existing upstream installer pipeline, see [the packaging script](../packaging/build-release.ps1) and [pinned sources and notices](UPSTREAM.md). The experimental build is supplied as a host overlay for a completed v0.2.6 runtime.

## Prepare an isolated runtime copy

1. Save guest work. Use upstream WSM to shut down macOS. Quit the upstream Manager and tray daemon, and verify that the original QEMU and daemon processes are gone.
2. Back up the stopped installation in a private NTFS folder on a volume with enough space for the complete disk. Use a separate writable copy for testing. For installs that use junctions or a custom storage folder, copy the real target data into the test copy and inspect the paths before launching. Keep the original disk and UEFI variable file together.
3. Verify the copied disk sizes and UEFI files. Whole-file SHA-256 comparison is available for byte-for-byte verification while both disks are offline. Inspect the copied disk with the installation's qemu-img info and check its backing chain. Every writable image must live under the test directory.
4. Retain runtime/config, the completed runtime-ready.json marker, its guest credentials, apps, caches containing the installed tools, and the existing guest data. Exclude qemu.pid, stale PID files, sockets, and host WebView2 caches.
5. In the test root create runtime/config/reims-ctl/vms.toml and register the copied directory in the following format. Use the actual absolute test path. An existing global upstream registration can continue to point to the original installation.

~~~toml
[[vm]]
name = "wsm-default"
dir = 'E:\WsmDesktopTest\runtime\reims-ctl\vms\wsm-default'
~~~

   Check the cloned vm.toml for absolute QEMU argument paths. WSM v0.2.6 can persist the original wsm-in.sock and wsm-cap.sock paths in extra_args. Point both unix: entries into the cloned VM directory before startup.

6. Apply the host overlay **to the test copy**. It provides bin, ui, and the new script under src/wsm-guest/agent. Keep the copy's remaining upstream binaries and scripts in place. A source checkout with src/wsm-manager takes its UI from that folder.

~~~powershell
$env:WSM_ROOT = 'E:\WsmDesktopTest'
& "$env:WSM_ROOT\bin\WsmManager.exe"
~~~

Click **Open Desktop**. F11 toggles fullscreen. Ctrl+Alt+Esc exits fullscreen and releases held input. The title bar's system menu selects native pixel scaling. Closing the desktop window keeps the guest running. Use the Manager power controls to suspend or shut down.

The optional file runtime/config/display-mode accepts seamless. Desktop is the default. The optional file runtime/config/desktop-keyboard accepts mac-native. Windows-friendly Ctrl-to-Command mapping is the default. Use ASCII or UTF-8 without a BOM and restart the test daemon after editing.

Support for migrating releases before v0.2.6, incomplete setup, or third-party runtime packages remains unverified.

## Rollback

Shut down the copied guest and quit the fork daemon. Launch upstream WSM from the original installation with its original registry and settings. The offline source disk is the backup of record. Run this command as the guest user to roll back the preference changes.

~~~sh
/bin/sh ~/Library/Caches/WSM/wsm-desktop-profile.sh rollback
~~~

The profile records rollback so reconnects preserve that choice.
