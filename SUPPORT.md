# Support

For a WSMGui problem, [check existing issues](https://github.com/aidenszolosi/WSMGui/issues) and use the form that matches what you saw. Include the WSMGui version or commit, Windows version, CPU and GPU, guest resolution, display scaling, and whether the VM disk is on an SSD or hard drive. A short sequence of steps with the expected and observed results helps reproduce the issue.

## Desktop or performance issue

Keep the viewer open and reproduce the issue while running this command from the preview directory.

~~~powershell
.\scripts\collect-desktop-performance.ps1 -Seconds 15
~~~

Attach the resulting JSON or paste the relevant counters. For a cursor or input problem, say whether the pointer disappears over the macOS image, in the surrounding Windows window, or after focus changes. [What the counters measure](docs/DESKTOP_DIAGNOSTICS.md)

## Startup issue

Report the last visible stage and elapsed time. Include the relevant lines from the copied installation's `logs/runtime.log` or `logs/window-stream.log`. For initial macOS setup with the upstream installer, use [upstream WSM support](https://github.com/mxhm11cr/WSM/blob/main/SUPPORT.md).

Review diagnostics and screen captures before sharing. Remove account information, passwords, tokens, SSH keys and other personal data. Use the [security policy](SECURITY.md) for vulnerabilities.
