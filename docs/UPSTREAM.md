# Upstream references

| Component | Reference |
| --- | --- |
| WSM | [v0.2.7](https://github.com/mxhm11cr/WSM/releases/tag/v0.2.7), commit 06f0a5f. Published 0.2.6 previews used upstream v0.2.6 at 92e4b99. |
| Reims vGPU and reims-ctl | [3731afd9b13416a24f74ec27a90b3913aef2dcc0](https://github.com/steelbrain/reims-vgpu/tree/3731afd9b13416a24f74ec27a90b3913aef2dcc0) |
| QEMU fork | [4571bc5fecb039e8cfd6837e077810fbe074e11b](https://github.com/steelbrain/qemu-reims-vgpu/tree/4571bc5fecb039e8cfd6837e077810fbe074e11b) and the upstream WSM patch set in [QEMU-SOURCES.txt](../packaging/patches/QEMU-SOURCES.txt) |
| Metal-to-Vulkan | [0b0ac58eb0f69ed3b37007fbdf3b135a46f90699](https://github.com/steelbrain/metal2vulkan/tree/0b0ac58eb0f69ed3b37007fbdf3b135a46f90699) and the upstream WSM Vulkan device enumeration and buffer offset patches in [QEMU-SOURCES.txt](../packaging/patches/QEMU-SOURCES.txt) |
| WebView2 SDK | Microsoft.Web.WebView2 1.0.4370.26, pinned by WSMGui CI |

WSM is Apache-2.0. Review [NOTICE](../NOTICE), [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md), and the individual licenses before packaging. The experimental host overlay contains the Windows programs, manager UI, guest profile script, and notices. Provisioning dependencies and macOS come from the existing installation.
