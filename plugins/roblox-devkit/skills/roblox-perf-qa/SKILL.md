---
name: roblox-perf-qa
description: 4-tier Roblox performance auditing and visual QA workflow. Use when running World Audits (WorldAuditCore), hot-loop scans, Benchmark Station dual-quality screen_capture diffs, PerfController sweeps, ScriptProfilerService profiling, or pre-ship Client video_capture and mobile budget checks.
---

# Roblox Perf & QA

Verify frame budgets, drawcall/lighting hygiene, and visual polish across all 4 QA tiers without sacrificing 60 FPS on desktop or mobile.

## 1. Tier 1 — Offline CLI Gate (`verify.ps1`, < 200 ms)

1. Run `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1`.
2. Verify `scripts/perf/audit_hotloops.luau` reports `0` uninstrumented hot loops across `src/{client,server,shared}` (every `RunService`/polling loop uses `PerfMonitor.wrapDt`/`scope` or `-- perf-ignore: <reason>`).
3. When `.rbxl`/`.rbxm` checkpoint snapshots exist, confirm `scripts/perf/audit_rbxl.luau` passes `WorldAuditCore` checks.

## 2. Tier 2 — Studio Edit World Audit & Dual-Quality Visual Diff

1. Stop any running playtest (`start_stop_play` with `is_start: false`).
2. Run `scripts/perf/audit_world_studio.luau` via `Edit` `execute_luau` to inspect live cloud-persisted places and authoritative `MeshPart.CollisionFidelity` (see [perf-budgets-and-world-audit.md](./references/perf-budgets-and-world-audit.md)).
3. At each **Benchmark Station** (`PerfBenchmarkStation`), capture matching `screen_capture` diffs with `settings().Rendering.EnableFRM = false` at `Enum.QualityLevel.Level16` (High PC) and `Enum.QualityLevel.Level04` (Low PC), then restore `EnableFRM = true`.

## 3. Tier 3 — Studio Playtest Sweep & Selective Motion Capture

1. Start Play mode (`start_stop_play` with `is_start: true`).
2. Trigger `PerfController.runBenchmark()` via `StudioBridge`, execute the game's `scripts/perf/qa_tour.luau` (`character_navigation`, `user_keyboard_input`, `user_mouse_input`), and run `ScriptProfilerService` if any `PerfMonitor` scope exceeds `1.0 ms` p95.
3. Reserve `video_capture` (`datamodel_type: "Client"`) for animation, VFX, or light-cull transition checks; extract keyframes with `ffmpeg` and inspect via `read_file` (see [playtest-qa-and-visual-capture.md](./references/playtest-qa-and-visual-capture.md)).
4. Confirm `get_console_output` has `0` errors and stop Play mode (`start_stop_play` with `is_start: false`).

## 4. Tier 4 — Pre-Ship Sign-Off

1. Run optional Open Cloud Luau Execution server soak tests (`open_cloud_invoke`, user-approved, server-only).
2. Flag `backgroundThrottleDetected = true` runs (unfocused Windows 11 Studio throttles to ~15–17 FPS) for a quick focused-Studio `F4 -> Run Bench` and real low-end mobile device check before ship.

## Studio `rbx-*` Skill Delegation

Load Studio-native procedures via `get_roblox_skill`:
- `rbx-perf-profiling` (MicroProfiler & Studio memory/CPU tooling)
- `rbx-network-simulator` (Studio replication lag & packet loss simulation)
- `rbx-device-simulator-lua` (Studio Device Emulator layout & touch target checks)
