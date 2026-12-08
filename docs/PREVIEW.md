# Try the WSMGui developer preview

WSMGui's x64 preview is a host overlay for a **completed WSM v0.2.6** installation. Prepare a separate test copy on an NTFS drive with enough space for the VM. An SSD helps with startup and early desktop performance. The Windows host needs the WebView2 Runtime and the graphics and virtualization support used by the existing installation.

## Set up a test copy

1. Save guest work, shut down macOS, and exit the upstream WSM tray daemon and Manager. The two installations use the same local control and framebuffer ports.
2. Make a separate writable copy of the stopped installation, including its VM disk, UEFI variable file, installed runtime tools and runtime configuration. If your installation uses junctions or custom storage, copy the underlying files to the test location. Follow the [runtime copy checks](BUILDING.md#prepare-an-isolated-runtime-copy) to register the copied VM and point its QEMU sockets into the copy.
3. Download the preview ZIP and its SHA-256 file from [Releases](https://github.com/aidenszolosi/WSMGui/releases). Compare the listed hash with `Get-FileHash -Algorithm SHA256 .\WSMGui-0.2.6-desktop.4-win-x64.zip`. Extract to a temporary folder. Copy the archive's `bin`, `ui`, `src` and `scripts` contents into the corresponding folders inside the **test copy**. Keep the copy's other runtime files.
4. From PowerShell, set the root to the absolute path of the copied installation and start its Manager.

~~~powershell
$env:WSM_ROOT = 'E:\WsmGuiTest'
& "$env:WSM_ROOT\bin\WsmManager.exe"
~~~

Choose **Open Desktop**. Press **F11** for fullscreen or to restore the previous window placement. Use the Windows system menu for native pixel scaling. Closing the viewer leaves macOS running. Use Manager's power controls to stop the VM.

## Return to the original installation

Shut down macOS from the test copy, then exit its Manager and daemon. Start original WSM using its normal shortcut. The original and the test copy use separate disks and configuration. To undo the preview's Dock, Finder and wallpaper changes inside the copied guest, see the [guest rollback command](BUILDING.md#rollback).

The archive contains host-side software and a guest preferences script. Obtain and use the existing macOS runtime under the applicable license. [Apple macOS Tahoe license, §2](https://www.apple.com/legal/sla/docs/macOSTahoe.pdf#page=2)
