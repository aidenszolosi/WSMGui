# Building the WSMGui prototype

Use Windows x64, Visual Studio 2022 with the C++ desktop workload, CMake 3.25 or later, PowerShell, and Git for Windows. Manager uses the WebView2 runtime and the pinned WebView2 SDK from upstream CI.

From the repository root, obtain the SDK and build the Release configuration.

```powershell
$version = '1.0.4370.26'
New-Item -ItemType Directory -Force third_party | Out-Null
$uri = "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$version/microsoft.web.webview2.$version.nupkg"
Invoke-WebRequest -Uri $uri -OutFile third_party/webview2.zip
Expand-Archive -LiteralPath third_party/webview2.zip -DestinationPath third_party/webview2 -Force
cmake -S . -B build/native -G 'Visual Studio 17 2022' -A x64
cmake --build build/native --config Release --parallel
ctest --test-dir build/native -C Release --output-on-failure
```

To include the existing shell-based tests, configure with `-DWSM_TEST_BASH="C:/Program Files/Git/bin/bash.exe"` or the absolute path to Git Bash. Build using `--config Debug` for a debug build. Build products are under `build/native/bin/<configuration>` for this generator.

For runtime testing, stage the host build and guest profile into an offline test copy of a completed WSM v0.2.6 installation. Verify that the copied Reims registration and its disk resolve inside the test root. Stop upstream WSM before starting the test daemon because both use the same loopback control and framebuffer ports. Point `WSM_ROOT` at the absolute test installation directory and use the test copy's WSM Manager. See [upstream dependencies and notices](UPSTREAM.md) and [known issues](KNOWN_ISSUES.md).
