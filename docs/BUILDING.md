# Build WSMGui from source

## Configure and build

Install Visual Studio with **Desktop development with C++** and the x64 build tools, Windows SDK 10.0.22621 or newer, CMake 3.25 or newer, and Git for Windows. Manager needs the WebView2 Runtime. From the repository root in PowerShell, run the same SDK bootstrap used by CI.

~~~powershell
./scripts/get-webview2-sdk.ps1
cmake -S . -B build/native -G 'Visual Studio 17 2022' -A x64
cmake --build build/native --config Release --parallel
ctest --test-dir build/native -C Release -L headless --output-on-failure
~~~

For Visual Studio 2026, use CMake 4.2 or newer and generator `Visual Studio 18 2026`. On Windows 11 Arm, keep `-A x64` to build the same programs used by the preview. CI checks those programs under emulation. Use Debug in both build and CTest commands for a debug build.

CMake discovers Git Bash at the common Git for Windows path. For a custom Git install, pass `-DWSM_DESKTOP_TEST_BASH=C:/path/to/Git/bin/bash.exe` as one quoted argument. The storage test skips on volumes below the product's 59.7 GB free-space requirement. To exercise it, configure `WSM_STORAGE_TEST_WORKDIR` to an existing scratch directory on a volume with enough space.

Build outputs are under build/native/bin/Release. For the existing upstream installer pipeline, see [the packaging script](../packaging/build-release.ps1) and [pinned sources and notices](UPSTREAM.md). Build this source against a test copy of a completed WSM v0.2.7 runtime. Its patched runtime binaries provide the headless resolution and Radeon fixes. Published 0.2.6 preview archives use the separate [preview instructions](PREVIEW.md).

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

6. Apply the host files **to the test copy**. From the source root, point `WSM_ROOT` at the offline test copy and run the commands below. Keep the copy's remaining runtime files in place.

~~~powershell
$env:WSM_ROOT = 'E:\WsmDesktopTest'
$release = 'build/native/bin/Release'
$agent = Join-Path $env:WSM_ROOT 'src/wsm-guest/agent'
$ui = Join-Path $env:WSM_ROOT 'ui'
New-Item -ItemType Directory -Path $agent,$ui -Force | Out-Null
foreach ($exe in 'wsmd.exe','wsmlaunch.exe','WsmManager.exe') {
    Copy-Item -LiteralPath (Join-Path $release $exe) -Destination (Join-Path $env:WSM_ROOT 'bin') -Force
}
Copy-Item -Path 'src/wsm-manager/*' -Destination $ui -Recurse -Force
Copy-Item -LiteralPath 'src/wsm-guest/agent/wsm-desktop-profile.sh','src/wsm-guest/agent/wsm-ctrl-as-command.sh' -Destination $agent -Force
Copy-Item -LiteralPath 'src/wsm-guest/macos27' -Destination (Split-Path -Parent $agent) -Recurse -Force
& "$env:WSM_ROOT\bin\WsmManager.exe"
~~~

Click **Open Desktop**. Native Reims uses its SDL window and follows the guest cursor. If WSM switches to compatible graphics, WSMGui uses the RFB viewer. In RFB, **F11** toggles fullscreen, **Ctrl+Alt+Esc** releases input and exits fullscreen, and the window menu offers native pixel scaling. Closing the native Reims window can prompt for VM power-off. Use Manager for a normal guest shutdown.

Set the optional file `runtime/config/display-mode` to `seamless` for individual app windows, or `runtime/config/desktop-renderer` to `rfb` to use RFB in Desktop mode. The `runtime/config/desktop-keyboard` value `mac-native` changes the RFB modifier policy. Write these settings as ASCII or UTF-8 without a BOM and restart the test daemon and guest to switch modes.

With Manager open, run the source launcher from PowerShell. It checks the local daemon belongs to the selected test root. On a cold start it requests 8 vCPUs, 8 GiB, and 2560×1440 and uses a smaller CPU or memory default when the host limit is lower. Save guest work before using `Restart` or `Stop`.

~~~powershell
./scripts/wsmctl.ps1 Start -Root $env:WSM_ROOT
./scripts/wsmctl.ps1 Restart -Root $env:WSM_ROOT -Vcpus 8 -MemoryGiB 8
~~~

In Native Reims, macOS handles modifier keys. To use Ctrl as Command, transfer `src/wsm-guest/agent/wsm-ctrl-as-command.sh` to the guest and run `sh wsm-ctrl-as-command.sh enable` as the active macOS user. The helper applies to the QEMU USB Keyboard at login. Run it with `disable` to remove its mapping.

## Rollback

Shut down the copied guest and quit the fork daemon. Launch upstream WSM from the original installation with its original registry and settings. The offline source disk is the backup of record. Run this command as the guest user to roll back the preference changes.

~~~sh
/bin/sh ~/Library/Caches/WSM/wsm-desktop-profile.sh rollback
~~~

The profile records rollback so reconnects preserve that choice.
