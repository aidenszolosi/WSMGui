# WSM Desktop development

The experimental branch starts at WSM v0.2.6. Keep upstream startup, provisioning and integrations usable in Seamless mode.

- Use an offline copy of a completed installation for VM experiments. Keep installation disks, keys, logs and guest binaries out of source and releases.
- Build with Windows MSVC and the pinned WebView2 SDK. Run CTest and report which checks used a live macOS guest.
- Keep guest changes on the Data volume, version guest migrations, and document rollback before changing profile behavior.
- Use the existing QEMU and Reims stack. Record display and input measurements with the workload and hardware.
