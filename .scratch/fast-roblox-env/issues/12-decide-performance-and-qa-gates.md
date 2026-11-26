# Decide the Performance Budgets, Offline Audits, and Automated QA Gates

Type: grilling
Status: resolved
Blocked by: 01, 06

## Question

**High-priority decision**: Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research Roblox performance profiling, automated benchmarking, and visual QA pipelines](./06-performance-profiling-and-automated-qa.md), what exact **Performance & Automated QA** gates should ship in the Starter Kit and Devkit Plugin?

Specifically decide:
1. **Offline Lune `.rbxl` Static World Audit**: Which world/part/light/MeshPart/triangle/UI checks run locally in milliseconds before touching Studio.
2. **Studio Runtime Benchmark & Budgets**: Exact pass/fail thresholds (FPS, frame time, draw calls, triangles, memory per tag, light/shadow overlap, particle/UI budgets) across Desktop and Mobile/Low-end tiers, building on `roblox-game`'s `PerfMonitor` and `audit_world.luau`.
3. **Autonomous Playtest & Visual QA Loop**: Canonical workflow for `character_navigation`, input simulation, console-log auditing, and reliable visual screenshots/video verification (solving the Play-mode dark viewport issue).

## Answer

### 1. Four-Tier QA Split & Shared Dual-Runtime World Audit (`WorldAuditCore.luau`)
- **Tier 1 — Offline Instant Gate (`verify.ps1`, `~20 ms` in Lune)**:
  - Runs automatically at the end of `verify.ps1` (after `blink` → `rojo sourcemap` → `selene` → `stylua` → `luau-lsp` → `frktest`).
  - Executes **`scripts/perf/audit_hotloops.luau`** (recursive Lune scanner covering `src/client`, `src/server`, and `src/shared`, replacing flat `check_hotloops.ps1`), checks Git **Layout Specs**, and runs **`scripts/perf/audit_rbxl.luau`** automatically whenever a checkpoint `.rbxl` or `.rbxm` snapshot exists on disk.
  - Works cleanly around Lune `0.11.1` reflection traps (`part.CFrame.Position`, recursive `Attachment` world position math, `MeshContent` before `pcall` `MeshId`, `pcall`-guarded `CollisionFidelity`, explicit `dm:Destroy()`) and notes that raw mesh triangle counts cannot be evaluated offline (checked live at runtime via `Stats.SceneTriangleCount` + `ShadowsTriangleCount`).
- **Tier 2 — Live Studio Edit Gate (`~5 s` via MCP `execute_luau` + `screen_capture`)**:
  - Runs **`scripts/perf/audit_world_studio.luau`** on every 3D map, lighting, or asset change inside Studio — sharing the exact same **`WorldAuditCore.luau`** rulebook as Tier 1 so offline and live rules never drift, while serving as the authoritative check for live cloud-persisted places and `MeshPart.CollisionFidelity`.
  - Pairs with Edit-mode **`screen_capture`** before/after checks at every tagged **Benchmark Station** (`PerfBenchmarkStation`) across both lowest and highest `EditQualityLevel`.
- **Upgraded 6-Check Static Rulebook (`FAIL` vs. `WARN` Split)**:
  - **Hard `FAIL` gates**: Zero legacy CSG `UnionOperation`s; zero duplicate `MaterialVariant`s; nested `CanvasGroup`s or non-`Sibling` ancestor `ZIndexBehavior`; unbounded `SurfaceGui`s (`MaxDistance == 0` or `> 60`, `PixelsPerStud > 30`); Unified Lighting misconfiguration (`LightingStyle` / `PrioritizeLightingQuality`); Studio-only test rooms (`TestLab`, `VisualPrototype`, `__Dev*`) present in release `.rbxl` artifacts; and unannotated hot-loop violations (`:GetDescendants()`, `Instance.new()`, `RaycastParams.new()`, `OverlapParams.new()`, `CollectionService:GetTagged()`, unthrottled remote fires, high `:SetAttribute()` counts, or unmonitored `while true do task.wait()` loops — with `-- perf-ignore: <reason>` as the explicit escape hatch).
  - **`WARN` gates (escalate to `FAIL` only when extreme)**: Multi-elevation light overlap probing (auto-sampling floor/station Y heights instead of hardcoded `Y = 5`), `MeshPart.DoubleSided` count, duplicate-asset `MeshContent` instancing splits, `ParticleEmitter` peak overdraw (`Rate * Lifetime.Max`), `Texture`/`Decal` stacking, and `BillboardGui.MaxDistance`.

### 2. Multi-Tier Runtime Budgets & Decoupled Starter Kit Performance Core
- **Two-Tier "Balanced Polish" Budgets (`PerfBudget.luau`, `PASS` / `WARN` / `FAIL`)**:
  - **High PC**: Frame time `p50 ≤ 16.67 ms` / `p95 ≤ 20.0 ms` (`FAIL > 22 / 33.3 ms`); Scene+Shadow drawcalls `≤ 450` (`FAIL > 800`); Scene+Shadow triangles `≤ 400k` (`FAIL > 800k`); UI2D/3D drawcalls `≤ 60` (`FAIL > 120`); Live client memory `≤ 1,200 MB` (`FAIL > 1,800 MB`); Overlapping lights `≤ 6` all / `≤ 2` shadow (`FAIL > 10 / > 3`); Physics `≥ 58 Hz` (`FAIL < 50 Hz`); Worst script CPU `p95 ≤ 1.0 ms` (`FAIL > 2.5 ms`).
  - **Low PC & Mobile**: Frame time `p50 ≤ 22.0 ms` / `p95 ≤ 28.0 ms` (`FAIL > 33.3 / 45.0 ms`); Scene+Shadow drawcalls `≤ 300` (`FAIL > 600`); Scene+Shadow triangles `≤ 200k` (`FAIL > 500k`); UI2D/3D drawcalls `≤ 40` (`FAIL > 80`); Live client memory `≤ 600 MB` (`FAIL > 900 MB`, `GraphicsTexture ≤ 200 MB`); Overlapping lights `≤ 6` all / `≤ 1` shadow (`FAIL > 10 / > 2`); Physics `≥ 55 Hz` (`FAIL < 45 Hz`); Worst script CPU `p95 ≤ 1.0 ms` (`FAIL > 2.5 ms`).
  - **Universal Hard Gates**: `0` console errors, `0` unannotated hot-loop violations, `≤ 5%` (`FAIL > 15%`) decor (`CanCollide = false`) `CastShadow`/`CanQuery`/`CanTouch` leaks.
  - **Smart `StreamingEnabled` Policy**: Default `StreamingEnabled = false` for compact indoor/arena 1-Week MVPs (`≤ ~2,500` parts, relying on Real-Time Occlusion Culling + `LightingCullController`) to prevent nil-instance replication races; enable `StreamingEnabled = true` (`StreamingMinRadius = 64`, `StreamingTargetRadius = 256–512`, `Atomic` interactive models, zero `Persistent`-inside-`Atomic` nesting) for large/open-world MVPs.
- **Decoupled, Bug-Fixed Starter Kit Performance Core**:
  - Fix both `roblox-game` bugs: multiply `Stats.HeartbeatTime` and `Stats.PhysicsStepTime` by `1000` in `PerfService.luau`, and guard all `Stats:GetMemoryUsageMbForTag()` calls with `if Stats.MemoryTrackingEnabled`.
  - Add missing runtime metrics: `Workspace:GetRealPhysicsFPS()`, `Stats.UI2DDrawcallCount`/`UI2DTriangleCount`/`UI3DDrawcallCount`, `PhysicsSendKbps`/`PhysicsReceiveKbps`, modern memory tags (`BaseParts`, `GraphicsMeshParts`, `GraphicsParts`, `Script`, `Signals`), and `debug.setmemorycategory(scopeName)` inside `PerfMonitor` / controller `Init()`.
  - Remove all *Don't Make a Sound* coupling: generalize `PerfBudget` (configurable remote name + `PerfBenchmarkStation` auto-discovery), expose clean registration hooks (`PerfController.registerProbeProvider(name, fn)`, `LightingCullController.registerExemptPredicate(fn)` + `LightingCullExempt` attribute), and rename `FacilityBuildUtil` → `WorldBuildUtil`.
  - **Darklua Release Stripping**: Keep player-facing optimizations (`LightingCullController`, `WorldBuildUtil`) in production builds, while Darklua (`__STUDIO_DEV__ = false`) strips all dev-only QA harnesses (`StudioBridge`, `PerfController` `F4` HUD & benchmark runner, `PerfService` teleport RPCs, `WorldAuditCore`) and collapses `PerfMonitor` to a zero-cost no-op. Real-device live sanity checks use Roblox's native Performance Stats overlay and `/console`.

### 3. Autonomous Playtest, Visual QA Loop & Optional Cloud Soak
- **Tier 3 — Layered Studio Playtest & Visual QA Loop**:
  - **Zero-Hardcoding Per-Game Wiring**: Drop invisible marker parts tagged `PerfBenchmarkStation` (**Benchmark Stations**) in every map for automatic Edit screenshots and Play performance sweeps, plus a lightweight per-game `qa_tour.luau` manifest listing 2–5 core traversal/interaction/UI smoke steps.
  - **Milestone Playtest Flow**: `get_studio_state` → `start_stop_play(true)` → live `StudioBridge` `PerfController` station sweep + `character_navigation` / `user_keyboard_input` / `user_mouse_input` executing `qa_tour.luau` → `get_console_output` strict `0`-error gate → `start_stop_play(false)`.
  - **Unfocused-Window Throttle Handling**: Retain `PerfController.detectBackgroundThrottle()`. When Studio lacks Windows focus (`~15 FPS` cap), grade automatically on hardware-independent metrics (drawcalls, triangles, light overlap, culler active/culled counts, script CPU p95, `GetRealPhysicsFPS()`, GC delta, console errors) and flag `backgroundThrottleDetected = true`.
  - **Selective Motion Video**: Reserve `video_capture(datamodel_type: "Client")` strictly for motion/polish checks (animations, VFX timing, camera feel, dynamic light fade transitions) or human review clips — never on routine logic tweaks, and never use `screen_capture` in Play mode.
- **Tier 4 — Optional Pre-Ship Cloud Soak & Human Sign-Off**:
  - Wire **Open Cloud Luau Execution** (`open_cloud_invoke`, `$0`, up to 5 min/task) as an **optional** Tier 4 server soak / procedural generation stress test when a game has heavy server logic (not a mandatory daily gate).
  - Final human pre-ship sign-off: focused-Studio `F4 -> Run Bench` for true GPU/FPS clearance, Studio Device Emulator pass for mobile UI/touch ergonomics, and one quick real-device mobile sanity check using Roblox's native Performance Stats + `/console`.

### 4. Phase-1 Verification Smoke Tests & Domain Artifacts
- **Phase-1 Setup Plan smoke tests (no mid-map spike)**:
  1. Live Studio MCP `execute_luau` test of `PluginSecurity` write access to `settings().Rendering.EnableFRM = false` / `EditQualityLevel` (to eliminate `Automatic` FRM shadow drift during benchmarks) and `ScriptProfilerService` JSON callgraph capture — with automatic fallback to `detectBackgroundThrottle()` + focused human `F4` bench if restricted.
  2. Live Studio test of `video_capture(datamodel_type: "Client")` + `subagent("screen_capture")` behavior (including unfocused Windows 11 rendering) and `WorldAuditCore.luau` dual execution in Lune (`~20 ms`) + Studio Edit mode.
- **Domain artifacts recorded**: Added **Benchmark Station** and **World Audit** to [GLOSSARY.md](../../../GLOSSARY.md); created [ADR 0006](../../../docs/adr/0006-four-tier-performance-and-automated-qa-gates.md).
