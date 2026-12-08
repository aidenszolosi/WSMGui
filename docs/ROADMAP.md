# WSM Desktop roadmap

| Milestone | Status and next evidence |
| --- | --- |
| 0. Architecture | WSM and pinned Reims investigated, upstream baseline sampled, and loopback frames presented via DirectComposition. A separate native Reims comparison needs the same test workloads and hardware. |
| 1. Experimental desktop | The SSD-backed test displayed the macOS desktop and exercised mouse and keyboard menu input. The isolated clone verified close/reopen and suspend/resume. See TESTING.md for the USB-backed startup issue and remaining checks. |
| 2. Desktop polish | Evaluate system menu accessibility, guest resolution requests, mixed DPI, keyboard ownership, and guest desktop services. Add Manager controls for validated options. |
| 3. Performance | Benchmark representative idle, scrolling, full-screen animation, and application workloads. Compare the native Reims presenter using the same guest. |
| 4. Integration | Validate two-way clipboard and file transfers, USB/audio, and switching while the guest runs. Resolve focus ownership before investigating hybrid mode. |
| 5. Distribution | Add stable installation and migration tooling, versioned installer releases, and rollback validation. |
