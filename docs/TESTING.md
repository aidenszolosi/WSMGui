# WSMGui testing

## Observed by the first snapshot

| Check | Result |
| --- | --- |
| Windows x64 Release | MSVC build succeeded. |
| Deterministic desktop tests | Viewport fit, native pixel scaling, normalized tablet coordinates, and idle policy passed. |
| Guest profile regression tests | Shell tests passed with a preference-command fixture. |
| Live viewer smoke test | The RTX 3060-backed DirectComposition viewer submitted its first live guest frame after 119 ms, with 50 ms polling granularity. The probe saw one native desktop window and verified fullscreen, restored placement, close, and reopen. The guest was already running and viewer input was disabled. |
| Initial full CTest pass | Nine of eleven checks passed. The upstream core test hit a hardcoded unavailable `F:` drive. The storage test required roughly 60 GB free. A portable core fixture change is included in the snapshot. Consult CI and later log entries for rerun results. |

## Interactive acceptance for an offline test copy

- Cold boot with Open Desktop in Manager. Confirm the full display and absence of extra projected windows.
- Verify Dock visibility, Finder desktop interaction, the Apple menu, mouse and keyboard input, scrolling, and focus-loss releases. Repeat in windowed and fullscreen modes.
- Confirm that viewer close and reopen preserve the guest session. Exercise explicit suspend, resume, guest restart, and a reconnect.
- Test text clipboard, shared drives, and a guest preference edit followed by reconnect or profile rollback. Start a separate run in Seamless mode and verify projected apps and normal input.
- Measure first frame, sustained and peak FPS, frame pacing, input latency, CPU/GPU usage, and memory on a matched workload for both display paths. The read-only probe measures first presentation. Comparative FPS and interactive latency remain open.
