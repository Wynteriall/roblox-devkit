# Research 06: Performance Profiling, Automated Benchmarking & Visual QA Pipelines

**Scope**: Upgrading `roblox-game`'s Performance v1 foundation into a reusable, studio-grade **Performance & Automated QA** pillar for the `roblox-devkit` **Starter Kit** and **Devkit Plugin**, maintaining desktop + mobile 60 FPS without stripping visual polish, strictly at \$0 on Windows 11.

**Primary Sources Audited**:
- Existing `roblox-game` implementation & specs: `scripts/perf/audit_world.luau`, `scripts/perf/check_hotloops.ps1`, `scripts/verify.ps1`, `scripts/setup-types.ps1`, `docs/specs/performance-v1.md`, `docs/perf/baseline.md`, `docs/adr/0004-tiered-dynamic-lighting-and-client-culling.md`, `src/shared/{PerfBudget,PerfMonitor,PerfUtil,LightingCullMath,FacilityBuildUtil,StudioBridge}.luau`, `src/client/{PerfController,LightingCullController}.luau`, `src/server/{PerfService,init.server}.luau`, and `.tools/globalTypes.d.luau` (`globalTypes.None.d.luau`).
- Local empirical runtime verification: **Lune `0.11.1`** (`@lune/roblox` reflection database + binary/XML `.rbxl` roundtrip & 2,000-part benchmark on Windows 11).
- Local **Connector** schemas: `C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/*.json`.
- Official Roblox Creator Documentation (`https://create.roblox.com/docs/...`) and Lune Documentation (`https://lune-org.github.io/docs/...`, `https://github.com/lune-org/lune`).

---

## 1. Baseline Audit of `roblox-game`

`roblox-game` (*Don't Make a Sound*) already implements a sophisticated **Performance v1** stack that reduced dynamic lights by 50.3% (`167 -> 83`), shadow-casting lights by 73.7% (`95 -> 25`), decor shadow casters from `63.5%` to `0.0%`, and hot-loop client scripts (`RechargeClient`) from `0.97 ms` spikes to `<= 0.21 ms p95` while keeping all 5 visual polish invariants intact (`roblox-game/docs/perf/baseline.md#L58-L147`).

### 1.1 Directly Reusable vs. Game-Coupled Inventory

| File (`C:/Users/Ivan/Projects/roblox-game/...`) | Reusability | What Works Out of the Box | Hardcoded to *Don't Make a Sound* (Must Decouple) |
| --- | --- | --- | --- |
| `src/shared/PerfMonitor.luau` | **Drop-in reusable** | Ring-buffered (`600` sample) scope profiler, `wrapDt`/`wrapNoArg`/`beginScope`/`endScope`, automatic `debug.profilebegin`/`profileend`, Studio-only recording guard (`isStudioOrHeadless`). | None. |
| `src/shared/PerfUtil.luau` | **Drop-in reusable** | `setAttributeIfChanged` (NaN/epsilon diff-guard), `createExcludeRaycastParams`, `discoverDescendants`. | None. |
| `src/shared/StudioBridge.luau` | **Drop-in reusable** | Exposes live client/server modules via `BindableFunction`s under `ReplicatedStorage.__StudioClientBridge` / `__StudioServerBridge` so MCP `execute_luau` calls live runtime state instead of isolated VM copies. | None. |
| `src/shared/LightingCullMath.luau` | **95% reusable** | Pure, zero-Roblox-dependency expanded-frustum (`+18°`), close-bubble (`35` studs), fade-stepping, nearest-Hero shadow hysteresis (`1.0` stud), and adaptive `HighPC`/`LowPC`/`Mobile` tier math (Lune unit-tested). | Imports `FacilityBuildUtil.DEFAULTS.AccentMaxRange` (`L5`, `L172`); trivial to pass via config. |
| `src/shared/PerfBudget.luau` | **85% reusable** | Pure stats (`p50`/`p95`/`p99`/stddev/1% low), two-tier `PASS`/`WARN`/`FAIL` evaluator (`evaluateStationBudgets`, `evaluateWorldAuditBudgets`, `evaluateModuleAuditBudgets`, `evaluateGlobalWorldBudgets`), duplicate `MaterialVariant` detector (`*1/*2/*3`), before/after `compareMetric`. | `PERF_REMOTE_NAME = "ThreatsPerfRemote"` (`L180`), hardcoded 5 `BenchmarkStations` for `VisualPrototype`/`TestLab` (`L183-L220`). |
| `src/server/PerfService.luau` | **90% reusable** | Studio-only server `Heartbeat`/`Stats`/GC/scope sampling + `TeleportStation` RPC, auto-discovers `PerfBenchmarkStation` marker parts (`L99-L124`). | Writes game-specific attribute `IV_ResetCameraBaseline` (`L141`). |
| `src/client/PerfController.luau` | **75% reusable** | Automated multi-station camera sweep benchmark, live Studio Perf HUD (`F4`), Markdown + text report builder, **Studio background 15 FPS throttle detector** (`L230-L245`). | Direct requires of `FlashlightController` (`L16`, `L756`, `L916`) and `ImmersiveCameraController` (`L17`, `L560`, `L722`); hardcoded `HUD_GUI_NAME = "ThreatsPerfHudGui"` (`L90`) and `IV_ResetCameraBaseline` (`L524`). |
| `src/client/LightingCullController.luau` | **80% reusable** | Event-driven `CollectionService` tracking, swap-remove arrays, diff-guarded property writes, `SavedQualityLevel` + `TouchEnabled` polling + Studio tier override. | Direct require of `FlashlightController` (`L20`, `L236`), hardcoded `LEGACY_WORLD_ZONES` (`L75-L81`), `EXTERNAL_FLICKER_LIGHT_NAME = "BrokenFlickerLight"` (`L93`), `FacilityBuildUtil.TAGS`. |
| `src/shared/FacilityBuildUtil.luau` | **Pattern reusable** | Pure role-based Part flag resolver (`Structural`/`Decor`/`Interactable`), single-light-per-fixture guard, bounded `SurfaceGui`, `MeshPart` defaults, `stripStudioOnlyZones`. | Game-specific tags (`FacilityDoor`, `FacilitySpareBattery`, `FacilityBandage`, etc.) and zone list (`L157-L193`). Rename to generic `WorldBuildUtil` in Starter Kit. |
| `scripts/perf/audit_world.luau` | **65% reusable** | Global + per-zone + per-module Edit-mode audit, player-height `10`-stud XZ light overlap grid, cross-zone light bleed detection, top-10 shadow light offender list. | `INTERACTABLE_ATTRS` (`L63-L71`), hardcoded zone order (`L376`), `IsFacilityModule` (`L254`), hardcoded 8 canonical probe points (`L567-L576`). Runs **only** inside Studio Edit mode. |
| `scripts/perf/check_hotloops.ps1` | **Concept reusable** | Enforces 100% `PerfMonitor` coverage on hot-loop scripts and strict `-- perf-ignore: <reason>` annotations; wired into `scripts/verify.ps1#L45-L47`. | Flat `src\client`, `src\server` scan only (not recursive), narrow regex set, PowerShell-only. |

### 1.2 Confirmed Bugs & Blind Spots in `roblox-game`'s Current System

1. **Seconds-vs-Milliseconds Unit Bug in `PerfService.luau`**: `Stats.HeartbeatTime` and `Stats.PhysicsStepTime` return **seconds** (per Roblox API reference), yet `PerfService.luau#L172-L184` stores raw seconds directly into `statsHeartbeatMsAvg` and `statsPhysicsMsAvg` without multiplying by `1000` (whereas `PerfController.luau#L216-L221` properly calls `secondsToMillis()`).
2. **Unchecked `Stats.MemoryTrackingEnabled`**: Both `PerfController.luau#L693-L705` and `PerfService.luau#L228-L233` call `Stats:GetMemoryUsageMbForTag()` without checking `Stats.MemoryTrackingEnabled`, which official Roblox docs note returns `0` and emits a console warning when disabled.
3. **Zero Offline `.rbxl` World Gate in `verify.ps1`**: `scripts/verify.ps1` runs Rojo sourcemap, Selene, StyLua, `luau-lsp`, Lune unit tests, `check_hotloops.ps1`, and a `50 MB` file size warning (`L49-L56`), but never inspects `.rbxl`/`.rbxm` contents. World regressions are invisible until someone manually runs `audit_world.luau` inside Studio.
4. **Static World Audit Blind Spots (`audit_world.luau`)**:
   - Never checks `SurfaceGui.PixelsPerStud` even though `PerfBudget.THRESHOLDS.SurfaceGuiMaxPixelsPerStud = 30` is already defined (`PerfBudget.luau#L163`).
   - Does not inspect `MeshPart.CollisionFidelity`, `MeshPart.RenderFidelity`, `MeshPart.DoubleSided`, or duplicate `MeshContent`/`MeshId` instancing breaks.
   - Does not audit `Texture`/`Decal` stacking, `BillboardGui.MaxDistance`, `CanvasGroup` usage/nesting, `ParticleEmitter` overdraw (`Rate * Lifetime.Max`), `Workspace.StreamingEnabled`/`ModelStreamingMode`, or `Lighting.LightingStyle` (still reads deprecated `Lighting.Technology`, `audit_world.luau#L266`).
   - Light overlap grid only probes a single fixed altitude `Y = 5` (`audit_world.luau#L422`), missing multi-story levels or elevated catwalks.
5. **Hot-Loop Scanner Blind Spots (`check_hotloops.ps1`)**:
   - `Get-ChildItem -Path "src\client","src\server" -Filter "*.luau" -File` (`L13`) lacks `-Recurse` and omits `src\shared`, missing subfolders and shared modules invoked per frame.
   - Only checks `:GetDescendants()`, `RaycastParams.new()`, and `>= 10` `:SetAttribute()` calls. Misses `OverlapParams.new()`, `Instance.new()`, `CollectionService:GetTagged()`, `:GetChildren()`, unthrottled `RemoteEvent:FireServer/FireClient`, `Workspace:GetPartsIn*`, and `while true do task.wait() end` loops that don't mention `RunService`.
6. **Runtime Metric Blind Spots (`PerfController.luau` / `PerfService.luau`)**:
   - Does not record `Workspace:GetRealPhysicsFPS()`, `Stats.UI2DDrawcallCount`, `Stats.UI2DTriangleCount`, `Stats.PhysicsSendKbps`/`PhysicsReceiveKbps`, or memory tags `GraphicsMeshParts`, `GraphicsParts`, `Script`, `Signals`, `BaseParts`.
   - Does not tag threads with `debug.setmemorycategory(name)` inside controllers/services to separate script memory in the Developer Console (`F9`).
   - Fights Studio's `Quality = Automatic` FrameRate Manager (FRM) drift during automated MCP runs (`docs/perf/baseline.md#L98`), causing inconsistent shadow drawcalls between consecutive tiers.

---

## 2. Offline `.rbxl` Static World Audits via Lune (`@lune/roblox`)

Using `@lune/fs` + `@lune/roblox.deserializePlace(bytes)`, Lune parses binary `.rbxl` and XML `.rbxlx` files (and `.rbxm`/`.rbxmx` via `deserializeModel`) on disk without launching Roblox Studio ([Lune `@lune/roblox` Docs](https://lune-org.github.io/docs/api-reference/roblox)).

### 2.1 Empirical Benchmarks (Lune `0.11.1`, Windows 11)

Measured directly on this machine with local `lune 0.11.1`:
- **2,000-part binary `.rbxl` (`9,141` bytes)**: `deserializePlace` = **`8.51 ms`**, full `Workspace:GetDescendants()` + `BasePart` CFrame read scan = **`9.83 ms`**, total = **`18.34 ms`**.
- **`roblox-game/game.rbxl` (`109,809` bytes, `309` descendants)**: `deserializePlace` = **`4.24 ms`**.

This is fast enough to run on **every single `verify.ps1` invocation** (millisecond budget).

### 2.2 Verified Property Inspection Matrix (Lune `0.11.1` / `rbx-dom`)

Every row below was empirically tested on round-tripped binary `.rbxl` files in Lune `0.11.1` against `roblox.getReflectionDatabase()`:

| Target Audit Check | Instance / Property | Works in Lune `0.11.1`? | Exact Caveats & Workaround |
| --- | --- | --- | --- |
| Part counts, sizes, transparency, anchored, physics/shadow hygiene | `BasePart`: `CFrame`, `Size`, `Anchored`, `CanCollide`, `CanQuery`, `CanTouch`, `CastShadow`, `Transparency`, `Material`, `MaterialVariant` | **YES** | **`BasePart.Position` THROWS** (`missing default value`). Always read `part.CFrame.Position`. |
| Tags & custom attributes | `Instance:GetTags()`, `:HasTag()`, `:GetAttribute()`, `:GetAttributes()` | **YES** | Works natively on deserialized instances without `CollectionService`. |
| CSG Union leaks | `desc:IsA("UnionOperation")` | **YES** | Reliable hard `0`-count gate. |
| `MeshPart` LOD, double-sided, instancing reuse | `MeshPart`: `RenderFidelity`, `DoubleSided`, `MeshContent`, `TextureID` | **YES (with `pcall`)** | `MeshPart.MeshId` throws `missing default value` if unset; `MeshContent` safely returns `Content(None)` when unset. Read `MeshContent` first, fall back to `pcall` `MeshId`. |
| `MeshPart` / `UnionOperation` `CollisionFidelity` | `TriangleMeshPart.CollisionFidelity` | **NO (Caveat!)** | **Empirical Lune `0.11.1` bug**: Reading `CollisionFidelity` throws `Failed to get property 'CollisionFidelity' - malformed property info` unless already decoded via `rbx-dom` internal property, and writing `EnumItem` fails `serializePlace` (`Properties of type EnumItem cannot be encoded yet`). Always guard with `pcall` in Lune and treat **Studio Edit-mode `audit_world.luau`** as authoritative for `CollisionFidelity`. |
| Dynamic lights & 3D overlap / shadow culling risk | `PointLight`, `SpotLight`, `SurfaceLight`: `Range`, `Brightness`, `Shadows`, `Enabled`, `Angle`, `Face` | **YES** | **`Attachment.WorldPosition` THROWS** (`missing default value`). Compute world position manually via `(parentBasePart.CFrame * attachment.CFrame).Position` (recursively up nested attachments). |
| `SurfaceGui` / `BillboardGui` bounds & density | `SurfaceGui`: `MaxDistance`, `PixelsPerStud`, `SizingMode`, `Enabled`, `AlwaysOnTop`; `BillboardGui`: `MaxDistance`, `Enabled` | **YES** | Directly enforces `0 < MaxDistance <= 60` and `PixelsPerStud <= 30`. |
| UI `CanvasGroup` VRAM/nesting traps | `CanvasGroup` under `StarterGui`/`SurfaceGui`: nesting depth, count, ancestor `ZIndexBehavior` | **YES** | Flags nested `CanvasGroup`s, excessive `CanvasGroup` count, or `ZIndexBehavior ~= Enum.ZIndexBehavior.Sibling`. |
| Particle overdraw density | `ParticleEmitter`: `Rate`, `Enabled`, `Lifetime`, `LightEmission`, `Texture`, `Brightness` | **YES** | Estimate peak live particles via `Rate * Lifetime.Max` in addition to raw `Rate` sum. |
| `Texture` / `Decal` / `SurfaceAppearance` density | `Texture`, `Decal`, `SurfaceAppearance` (`AlphaMode`, maps) | **YES** | Flag multiple overlapping transparent decals/textures per part or `AlphaMode.Transparency` on large structural walls (breaks occlusion). |
| `MaterialVariant` deduplication | `MaterialService` descendants: `MaterialVariant.Name`, `BaseMaterial`, `StudsPerTile` | **YES** | Reuses `PerfBudget.findDuplicateMaterialVariants`. |
| Streaming settings | `Workspace.StreamingEnabled`, `StreamingMinRadius`, `StreamingTargetRadius`; `Model.ModelStreamingMode`, `LevelOfDetail` | **YES** | Verifies `ModelStreamingMode.Persistent` isn't overused or nested inside `Atomic`. |
| Unified Lighting config | `Lighting.LightingStyle`, `PrioritizeLightingQuality`, `GlobalShadows`, `ShadowSoftness` | **YES** | `Lighting.LightingStyle` is `ReadWrite` in `rbx-dom`; `Lighting.Technology` is marked `Scriptability = None` (deprecated). |
| Studio-only zone leaks | Top-level `Workspace` folders (`TestLab`, `ModuleShowcase`, `VisualPrototype`, `__Dev*`) | **YES** | Flags presence in release-build `.rbxl` artifacts or verifies server strip guard. |

### 2.3 Critical `@lune/roblox` Architecture Caveats

1. **Explicit `:Destroy()` Required to Avoid Memory Leaks**: Parsed `DataModel` trees from `deserializePlace` / `deserializeModel` are backed by `rbx-dom` and are **not** automatically freed by Luau GC when dropped; scripts inspecting multiple files must call `dm:Destroy()` ([`lune-org/lune` lifecycle docs/issues](https://github.com/lune-org/lune)).
2. **No Geometry/Triangle Evaluation Offline**: `MeshPart` and `UnionOperation` binary mesh data live in cloud assets (`rbxassetid://`) or opaque `SharedString` blobs (`MeshData2`/`SolidMeshHolder`); Lune cannot compute mesh triangle counts or collision hulls offline. Triangle counts must be audited at runtime via `Stats.SceneTriangleCount` / `Stats.ShadowsTriangleCount`.
3. **Cloud-Persisted Place Trap (Observed in `roblox-game`)**: In `roblox-game/docs/perf/baseline.md#L63`, `game.rbxl` on disk is only a `109 KB` Rojo code scaffold (`233` workspace descendants vs. `1,261` parts live in Studio) because the place is cloud-persisted (`persistedToCloud: true`).
   - **Design Mandate for `roblox-devkit`**: Factor the static audit logic into a **shared, runtime-agnostic `WorldAuditCore.luau`** module with two thin entrypoints:
     - **Offline Lune runner** (`scripts/perf/audit_rbxl.luau`) for Rojo-built `.rbxl` / `.rbxm` geometry files in CI (`~15–25 ms`).
     - **Studio Edit-mode runner** (`scripts/perf/audit_world_studio.luau` via MCP `execute_luau`) for live cloud places + `CollisionFidelity` verification.
4. **Schema Drift Resilience**: Because Roblox frequently adds engine properties faster than `rbx-dom` updates, wrap optional/newer property reads in `pcall` and keep Lune updated via Rokit (`lune >= 0.11.1`).

---

## 3. Runtime Profiling, Engine Architecture & Mobile/Desktop Budgets

### 3.1 `Stats` Service Security & API Matrix

Cross-verified against official [Roblox `Stats` API Reference](https://create.roblox.com/docs/reference/engine/classes/Stats), [`StatsItem` API Reference](https://create.roblox.com/docs/reference/engine/classes/StatsItem), [`ScriptProfilerService` Reference](https://create.roblox.com/docs/reference/engine/classes/ScriptProfilerService), [`RenderSettings` Reference](https://create.roblox.com/docs/reference/engine/classes/RenderSettings), and the official `None`-security API dump (`roblox-game/.tools/globalTypes.d.luau#L16171-L16206`, fetched from `luau-lsp.pages.dev/type-definitions/globalTypes.None.d.luau` via `scripts/setup-types.ps1#L6`):

| API / Property | Security Context | Scope & Units | Notes / Pitfalls |
| --- | --- | --- | --- |
| `Stats.FrameTime`, `RenderCPUFrameTime`, `RenderGPUFrameTime` | **`None` (Standard Script)** | Client, **seconds** (`* 1000` for ms) | Confirmed working live inside `PerfController.luau` (`LocalScript`). `1 / FrameTime` gives instantaneous FPS. |
| `Stats.SceneDrawcallCount`, `SceneTriangleCount`, `ShadowsDrawcallCount`, `ShadowsTriangleCount`, `UI2DDrawcallCount`, `UI2DTriangleCount`, `UI3DDrawcallCount`, `UI3DTriangleCount` | **`None` (Standard Script)** | Client, integer counts | Official Roblox mobile ceiling baseline: `< 1,000` drawcalls and `< 1,000,000` triangles ([Design for Performance](https://create.roblox.com/docs/performance-optimization/improving-performance)). |
| `Stats.HeartbeatTime`, `Stats.PhysicsStepTime` | **`None` (Standard Script)** | Client & Server, **seconds** | **Replaces deprecated `HeartbeatTimeMs` and `PhysicsStepTimeMs`** ([`Stats` docs](https://create.roblox.com/docs/reference/engine/classes/Stats)). Multiply by `1000` for ms! |
| `Stats.PrimitivesCount`, `MovingPrimitivesCount`, `ContactsCount`, `InstanceCount` | **`None` (Standard Script)** | Client & Server, integer counts | `ContactsCount` counts touching part pairs where >=1 part is physically simulated; `MovingPrimitivesCount` tracks awake physics bodies. |
| `Stats.DataReceiveKbps`, `DataSendKbps`, `PhysicsReceiveKbps`, `PhysicsSendKbps` | **`None` (Standard Script)** | Client & Server, KB/s | Essential for spotting replication/attribute/network churn during playtests. |
| `Stats:GetTotalMemoryUsageMb()` | **`None` (Standard Script)** | Client & Server, MB (OS-reported) | May differ from the sum of `DeveloperMemoryTag`s because it queries the OS directly. |
| `Stats:GetMemoryUsageMbForTag(tag)` | **`None` (Standard Script)** | Client & Server, MB | **Must check `Stats.MemoryTrackingEnabled` first** (returns `0` + console warning if false). Note `Enum.DeveloperMemoryTag.PhysicsParts` is superseded by `BaseParts` in newer engine builds ([`DeveloperMemoryTag` docs](https://create.roblox.com/docs/reference/engine/enums/DeveloperMemoryTag)). |
| `StatsItem:GetValue()`, `StatsItem:GetValueString()` | **`PluginSecurity`** | Studio Plugins / CommandBar / MCP `execute_luau` | Standard `LocalScript`/`Script` **cannot** read the `Stats` child `StatsItem` tree (e.g., `PerformanceStats`). |
| `ScriptProfilerService` (`ServerStart`/`ClientStart`/`*RequestData`/`OnNewData`/`DeserializeJSON`) | **`PluginSecurity`** | Studio Plugins / CommandBar / MCP `execute_luau` | Samples running Luau stacks at 1KHz–10KHz and returns structured JSON callgraphs — ideal for MCP-driven deep CPU profiling when a `PerfMonitor` scope spikes! |
| `settings().Rendering` (`RenderSettings.EnableFRM`, `EditQualityLevel`, `QualityLevel`) | **`PluginSecurity`** | Studio Plugins / CommandBar / MCP `execute_luau` | Disabling `EnableFRM` and pinning `EditQualityLevel` (`Level01`–`Level21`) eliminates Studio `Automatic` FRM drift during automated MCP benchmarks! |
| `Stats:GetMemoryCategoryNames()`, `GetHarmonyQualityLevel()`, `SetHarmonyMemoryTarget()`, `ResetHarmonyMemoryTarget()` | **`InternalTest` / Internal-only** | Roblox internal only | Not callable from developer scripts despite appearing in reflection dumps ([`Stats` docs](https://create.roblox.com/docs/reference/engine/classes/Stats)). |

### 3.2 Complementary Luau Profiling & Physics Primitives

- **`debug.profilebegin(label)` / `debug.profileend()`**: Creates named timeline bars in the **MicroProfiler** (`Ctrl+F6`, frame dump `Ctrl+Alt+F6`) ([`debug` Library Reference](https://create.roblox.com/docs/reference/engine/libraries/debug), [MicroProfiler Guide](https://create.roblox.com/docs/studio/microprofiler)). Always pair symmetrically — already wrapped safely by `PerfMonitor.luau`.
- **`debug.setmemorycategory(tag)` / `debug.resetmemorycategory()`**: Labels the current Luau thread's allocations under `PlaceScriptMemory` in the Developer Console (`F9`) ([`debug` Library Reference](https://create.roblox.com/docs/reference/engine/libraries/debug)). Adding `debug.setmemorycategory(controllerName)` at controller/service `init()` in the Starter Kit isolates script memory leaks per feature at zero runtime cost.
- **`Workspace:GetRealPhysicsFPS()`**: Returns the real physics simulation rate (nominal `60 Hz`; Write Parallel safe) ([`Workspace` API Reference](https://create.roblox.com/docs/reference/engine/classes/Workspace)). Drops below `55 Hz` expose physics throttling before render FPS collapses.

### 3.3 Rendering, Occlusion, Streaming & UI Overdraw Rules (Polish Without FPS Loss)

1. **Unified Lighting (`Lighting.Technology` is Deprecated)**:
   - Roblox deprecated `Lighting.Technology` (`Future`/`ShadowMap`/`Voxel`) in favor of **Unified Lighting**: `Lighting.LightingStyle` (`Enum.LightingStyle.Realistic` or `Soft`) + `Lighting.PrioritizeLightingQuality` (`boolean`) ([`Lighting` API Reference](https://create.roblox.com/docs/reference/engine/classes/Lighting)).
   - Setting `PrioritizeLightingQuality = true` instructs the engine to preserve nearby lighting/shadows on Low PC and Mobile and scale down view/draw distance first instead of dropping horror/mood lights.
   - Combine with Starter Kit's `LightingCullController` (single light per fixture, `Hero`/`Fill`/`Accent` tiering, close-bubble + expanded-frustum fade, nearest-Hero shadow budgeting, `Neon` + `BloomEffect` for zero-light LEDs).
2. **Real-Time Occlusion Culling Requirements**:
   - Automatic and real-time (no baking); skips drawcalls for geometry fully hidden behind opaque occluders ([Performance Optimization Docs](https://create.roblox.com/docs/performance-optimization/improving-performance); Roblox DevForum Occlusion Culling engineering announcement).
   - **Occluders MUST be fully opaque** (`Transparency == 0`, no alpha `SurfaceAppearance`). Semi-transparent parts/glass cannot occlude.
   - **Block `Part`s are optimal occluders** (~half the occlusion test cost of a box-shaped `MeshPart`). Tiny or high-polygon `MeshPart`s are automatically skipped as occluders; split complex walls/doors into a simple opaque Block occluder core + decorative `MeshPart` trim.
   - **Smooth Terrain** fully participates as both occluder and occluded (rolled out post-beta in late 2024/2025).
3. **Instancing & Drawcall Batching**:
   - Roblox automatically batches identical `MeshPart`s into **1 drawcall** only when `MeshContent` matches AND either `SurfaceAppearance`, `TextureContent`/`TextureID`, or `Material`/`MaterialVariant` match ([Improving Performance](https://create.roblox.com/docs/performance-optimization/improving-performance)).
   - **Blender/Asset Import Trap**: Bulk-importing an entire scene layout creates unique asset IDs for repeated props, breaking instancing. Import each prop once and duplicate inside Studio (or via Packages).
   - Reuse a small, canonical set of `MaterialVariant`s (`5–15` globally, `0` duplicates) rather than per-prop unique PBR textures.
4. **`MeshPart` Fidelity Best Practices**:
   - `CollisionFidelity`: Use `Box` for clutter/decor, `Hull` for convex props, `Default` for basic concave shapes, `Tunable` (`CollisionPrecision`) when fine-tuning, and avoid `PreciseConvexDecomposition` except on walkable hollow geometry ([`MeshPart` Reference](https://create.roblox.com/docs/reference/engine/classes/MeshPart)).
   - `RenderFidelity`: Use `Automatic` (LOD drops at `250` and `500` studs) or `Performance` (aggressive LOD for decorative props); reserve `Precise` for hero gameplay props.
5. **`StreamingEnabled` & `ModelStreamingMode` Decision Rule**:
   - Official docs recommend enabling `Workspace.StreamingEnabled` for large maps to prevent Out-Of-Memory (OOM) exits on `< 2 GB` RAM Android mobile devices ([Instance Streaming Docs](https://create.roblox.com/docs/workspace/streaming)).
   - **For 1-Week MVPs**:
     - *Compact indoor/arena MVPs* (`<= ~2,500` parts, shared PBR `MaterialVariant`s): Keeping `StreamingEnabled = false` avoids nil-instance client race conditions while staying well inside mobile RAM via Occlusion Culling + `LightingCullController` (proven in `roblox-game` ADR-0004).
     - *Open-world / multi-biome MVPs*: Enable `StreamingEnabled = true`, keep `StreamingMinRadius = 64`, tighten `StreamingTargetRadius` (`256–512` studs instead of default `1024`), mark interactive assemblies `Enum.ModelStreamingMode.Atomic`, minimize `Persistent` models (never nest `Persistent` inside `Atomic` — the outer model inherits `Persistent`!), and remember `Atomic` guarantees apply **only during initial replication**, not late script-added children.
6. **UI Overdraw & `CanvasGroup` Pitfalls**:
   - `CanvasGroup` rasterizes its subtree into a flattened offscreen texture limited by client quality memory caps — **if it exceeds the cap on Mobile, it silently renders completely blank** ([Improving Performance / `CanvasGroup` Docs](https://create.roblox.com/docs/performance-optimization/improving-performance)).
   - Keep `CanvasGroup` sizes **static** (resizing reallocates textures every frame), set ancestor `LayerCollector.ZIndexBehavior = Enum.ZIndexBehavior.Sibling`, never nest `CanvasGroup`s, and use them strictly when fading/tinting a composite UI group.
   - `SurfaceGui` caches its rendered image until a property or descendant mutates — avoid per-frame mutations on off-screen `SurfaceGui`s, and enforce `MaxDistance <= 60` and `PixelsPerStud <= 25–30`.
   - `ParticleEmitter` overdraw scales with `Rate * Lifetime * screen area` — scale `Rate` by `0.5x` on `LowPC`/`Mobile` and pause emitters beyond `cullDist`.

### 3.4 Recommended Starter Kit Multi-Tier Budgets (`PerfBudget.THRESHOLDS`)

Combines official Roblox baselines (`< 1,000` drawcalls, `< 1,000,000` triangles, `< 2 GB` Android OOM ceiling) with `roblox-game`'s proven two-tier `PASS` / `WARN` / `FAIL` model:

| Metric | High PC (`PASS` / `WARN` / `FAIL`) | Low PC & Mobile (`PASS` / `WARN` / `FAIL`) | Enforcement Layer |
| --- | --- | --- | --- |
| Frame Time p50 / p95 | `<= 16.67` / `<= 20.0 ms` (Fail `> 22 / 33.3 ms`) | `<= 22.0` / `<= 28.0 ms` (Fail `> 33.3 / 45.0 ms`) | Runtime `PerfController` (focused viewport) |
| Scene + Shadow Drawcalls | `<= 450` / `> 450` / `> 800` | `<= 300` / `> 300` / `> 600` (Roblox cap `< 1,000`) | Runtime `Stats.SceneDrawcallCount + ShadowsDrawcallCount` |
| Scene + Shadow Triangles | `<= 400k` / `> 400k` / `> 800k` | `<= 200k` / `> 200k` / `> 500k` (Roblox cap `< 1M`) | Runtime `Stats.SceneTriangleCount + ShadowsTriangleCount` |
| UI2D / UI3D Drawcalls | `<= 60` / `> 60` / `> 120` | `<= 40` / `> 40` / `> 80` | Runtime `Stats.UI2DDrawcallCount`, `UI3DDrawcallCount` |
| Client Memory (Live Device) | `<= 1,200 MB` / `> 1,200` / `> 1,800 MB` | `<= 600 MB` / `> 600` / `> 900 MB` (`GraphicsTexture <= 200 MB`) | `Stats:GetTotalMemoryUsageMb()` (real client / Creator Hub) |
| Overlapping World Lights (All / Shadow) | `<= 6` / `<= 2` (Fail `> 10` / `> 3`) | `<= 6` / `<= 1` (Fail `> 10` / `> 2`) | Offline Lune + Edit `WorldAudit` + Runtime |
| Decor (`CanCollide=false`) `CastShadow` / `CanQuery` / `CanTouch` | `<= 5%` / `> 5%` / `> 15%` | Same | Offline Lune + Edit `WorldAudit` |
| CSG `UnionOperation`s / Duplicate `MaterialVariant`s | `0` / — / `> 0` | Same | Offline Lune + Edit `WorldAudit` |
| Unbounded `SurfaceGui` (`MaxDistance == 0` or `> 60`) / `PixelsPerStud > 30` | `0` / `> 0` / `> 5` | Same | Offline Lune + Edit `WorldAudit` |
| Physics Rate (`Workspace:GetRealPhysicsFPS()`) | `>= 58 Hz` / `< 58` / `< 50 Hz` | `>= 55 Hz` / `< 55` / `< 45 Hz` | Runtime `PerfController` + `PerfService` |
| Worst Script CPU (p95) | `<= 1.0 ms` / `> 1.0` / `> 2.5 ms` | Same | Runtime `PerfMonitor` |
| Console Errors / Hot-Loop Violations | `0` / — / `> 0` | Same | `get_console_output` + Lune `audit_hotloops.luau` |

---

## 4. Automated Playtest, Mobile Emulation & Visual QA Pipelines

### 4.1 `Roblox_Studio` MCP Connector Capabilities (Verified from Local Schemas)

Directly inspected in `C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/*.json`:

| MCP Tool | Target DataModel | Exact Capabilities & Constraints | Best QA Role |
| --- | --- | --- | --- |
| `get_studio_state` | — | Reports current play state and available DataModels (`Edit` vs `Client` + `Server`). | Pre-flight guard before every automated test run. |
| `start_stop_play` | — | `is_start: true` enters Play mode; `false` stops and returns to Edit mode. | Automated test lifecycle orchestration. |
| `execute_luau` | `Edit`, `Client`, `Server` | Executes Luau on Studio's main thread. **Schema warning**: unyielding heavy loops freeze Studio and drop MCP — chunk work (`~1,000` items) with `task.wait()` and keep `.Parent` flushes small. | Runs Edit-mode `WorldAudit`, invokes live `PerfController`/`PerfService` via `StudioBridge`, locks `RenderSettings`, and queries `ScriptProfilerService`. |
| `character_navigation` | `Client` | Walks player character to `(x, y, z)` or `instance_path` (`game.Workspace.*`) with `speed_multiplier` (`0.1`–`10.0`). | Realistic traversal stress tests: validates collision, doorways, dynamic light culling transitions, physics `ContactsCount`, and streaming behavior. |
| `user_mouse_input` | `Client` | Sequences `moveTo`, `mouseButtonDown`/`Up`/`Click` (`left`/`right`), `scrollUp`/`Down`, `wait` (`0–10000 ms`). Targets `instance_path` (e.g., `LocalPlayer.PlayerGui.HUD.PlayBtn`) or `(x, y)`. | Automated UI flow & button click testing (HUD, menus, Dev Panel). |
| `user_keyboard_input` | `Client` | Sequences `keyDown`, `keyUp`, `keyPress`, `textInput`, `wait` across full Roblox `KeyCode` enum (WASD, Space, `F4`, gamepad buttons) with optional `instance_path`. | Gameplay core-loop input automation (sprinting, interacting, toggling tools/HUD). |
| `screen_capture` | `Edit` | Captures **edit-time** viewport with optional temporary `camera_position` + `look_at_position` (`[x, y, z]`) and `capture_id`. | Deterministic **before/after visual invariant sign-off** across all `PerfBenchmarkStation` camera angles (zero playtest overhead). |
| `video_capture` | `Client` | `is_start: true/false` records playtest video; stop returns compact JSON with `recording_id`, `status` (`"completed"` \| `"partial"`), and artifact paths (`video`, `manifest`, `frame_times`) + capture warnings. | **Reserve for motion QA**: animation smoothness, VFX timing, light-cull fade-in flicker, or human sign-off clips. The `frame_times` artifact also provides external frame-pacing verification. |
| `get_console_output` | — | Fetches Studio Output log text. | Hard automated **zero-error / zero-warning** regression gate after every playtest. |
| `open_cloud_invoke` | Cloud | Authenticated `GET/POST/PUT/PATCH/DELETE` against `https://apis.roblox.com` using Studio Assistant OAuth scopes (no manual API keys; supports multipart file uploads up to `5 × 20 MB`). | Triggers Open Cloud Luau Execution tasks without managing secrets locally. |

### 4.2 Mobile Emulation, Studio Throttle & Quality Lock Reality Checks

1. **Roblox Studio Device Simulator / Emulator Limitations**: Official Roblox documentation explicitly warns that Studio's Device Emulator accurately previews **screen resolution, DPI, aspect ratio, safe areas, on-screen keyboard, and touch controls**, but **does NOT accurately simulate mobile CPU/GPU performance, thermal throttling, or RAM limits** because Studio runs both Server and Client inside one desktop process ([Testing Modes / Device Emulator Docs](https://create.roblox.com/docs/studio/testing-modes); [Improving Performance](https://create.roblox.com/docs/performance-optimization/improving-performance)).
   - **Rule**: Use Device Emulator for **UI layout & touch ergonomics verification**; use `LightingCullController` tier overrides + drawcall/triangle/light-overlap budgets in Studio for **automated agent regression gates**; require a **human sign-off pass on a real baseline mobile device** (and Creator Hub Performance Dashboard post-publish) for final OOM/thermal clearance.
2. **Studio Unfocused 15 FPS Throttle**: Empirically observed in `roblox-game/docs/perf/baseline.md#L36-L37`: when Studio lacks Windows focus during MCP automation, Roblox throttles rendering to `~15 FPS (~66.6 ms)`.
   - **Mitigation**: Keep `PerfController`'s `detectBackgroundThrottle()` (`UserInputService.WindowFocused` + `p50 ∈ [63, 70] ms` with `RenderCPUFrameTime < 15 ms`). During unfocused MCP runs, **gate automatically on hardware-invariant metrics** (drawcalls, triangles, light overlap, culler active/culled counts, script CPU p95, `GetRealPhysicsFPS()`, GC delta, console errors) and flag `backgroundThrottleDetected = true` so the human focuses Studio (or runs `F4 -> Run Bench`) for final FPS/GPU sign-off.
3. **Eliminating `Quality = Automatic` FRM Drift**: In `roblox-game/docs/perf/baseline.md#L98`, Studio's automatic FrameRate Manager dynamically dropped shadows during `LowPC` (`0` shadow drawcalls) and upscaled them during `Mobile` (`45` shadow drawcalls). Because `settings().Rendering` (`RenderSettings.EnableFRM`, `EditQualityLevel`) is `PluginSecurity`, MCP `execute_luau` can test pinning `EnableFRM = false` and setting `EditQualityLevel = Enum.QualityLevel.Level16` (`HighPC`) vs `Level04` (`LowPC`) before starting playtests (verify `PluginSecurity` write permission in Studio MCP during Starter Kit build-out).

### 4.3 Open Cloud Luau Execution API (Unattended \$0 Headless Server QA)

Per [Roblox Open Cloud Luau Execution Guide](https://create.roblox.com/docs/cloud/guides/luau-execution) and [`LuauExecutionSessionTask` Reference](https://create.roblox.com/docs/cloud/reference/LuauExecutionSessionTask):
- **Cost & Auth**: Included free (\$0) with Roblox Creator Cloud; callable directly from CI via API key or from Studio MCP via `open_cloud_invoke` (`POST /cloud/v2/universes/{universe_id}/places/{place_id}/luau-execution-session-tasks`, scope `universe.place.luau-execution-session:*`).
- **Capabilities**: Spins up a headless Roblox **server** instance loading the target place version with full `DataModel` and engine Luau APIs, optional binary inputs (`/luau-execution-session-task-binary-inputs`, deserializable via `SerializationService`), and explicit persistence (`SavePlaceAsync`).
- **Hard Limits**: Max **5 minutes** per task (`timeout` configurable, e.g. `"120s"`), **10 concurrent incomplete tasks per place** (HTTP `429` beyond 10), ~`4 MB` script/result payload limit, ~`450 KB` retained log tail.
- **Exact Fit (and Non-Fit) for `roblox-devkit`**:
  - **Great for**: Unattended CI server integration tests, procedural world generation stress tests, server memory/physics soak tests (`Stats.HeartbeatTime`, `Stats.PhysicsStepTime`, `Workspace:GetRealPhysicsFPS()`, `Stats:GetTotalMemoryUsageMb()`), and auditing published cloud places when `game.rbxl` on disk is only a Rojo scaffold.
  - **Cannot do**: Headless server only — **no client `LocalScript`s, no GPU/rendering (`RenderGPUFrameTime`, `SceneDrawcallCount`), no screenshots/video, no input simulation**. Never treat it as a replacement for Studio MCP playtests.

---

## 5. Upgrade Blueprint for `roblox-devkit` (Starter Kit + Devkit Plugin)

Upgrading `roblox-game`'s foundation into a **4-Tier Zero-Cost Performance & Automated QA Pipeline**:

```mermaid
flowchart LR
    T1["Tier 1: Offline CLI (~20 ms)<br/>verify.ps1 + Lune<br/>audit_hotloops.luau + audit_rbxl.luau"] --> T2["Tier 2: Studio Edit (~5 s)<br/>MCP execute_luau + screen_capture<br/>WorldAuditCore + Visual Before/After"]
    T2 --> T3["Tier 3: Studio Playtest (~60 s)<br/>MCP start_stop_play + StudioBridge<br/>PerfController + Nav/Input + Console Gate"]
    T3 --> T4["Tier 4: Pre-Ship Sign-Off<br/>Open Cloud Server Soak +<br/>Focused FPS Bench + Real Mobile Device"]
```

### Concrete Starter Kit Deliverables

1. **Decouple & Harden Core Runtime Modules (`src/shared/`, `src/client/`, `src/server/`)**:
   - Move `PerfMonitor.luau`, `PerfUtil.luau`, `StudioBridge.luau`, and `LightingCullMath.luau` cleanly into the **Starter Kit**; add `debug.setmemorycategory(scopeName)` support to `PerfMonitor`.
   - Generalize `PerfBudget.luau` (configurable `PERF_REMOTE_NAME`, station discovery strictly via `PerfBenchmarkStation` markers + optional game-provided table, add `UI2DDrawcallCount`, `GetRealPhysicsFPS`, `CanvasGroup`, and `SurfaceGui.PixelsPerStud` thresholds).
   - Generalize `PerfController.luau` & `LightingCullController.luau`: remove direct requires of `FlashlightController` and `ImmersiveCameraController`; expose a clean registration hook (`PerfController.registerProbeProvider(name, fn)` and `LightingCullController.registerExemptPredicate(fn)` / `LightingCullExempt` attribute).
   - Fix `PerfService.luau` seconds-to-milliseconds conversion (`Stats.HeartbeatTime * 1000`, `Stats.PhysicsStepTime * 1000`), guard all `GetMemoryUsageMbForTag` calls with `if Stats.MemoryTrackingEnabled`, and add `Workspace:GetRealPhysicsFPS()` + `BaseParts`/`GraphicsMeshParts`/`GraphicsParts`/`Script`/`Signals` memory tags.
   - Rename `FacilityBuildUtil.luau` -> generic `WorldBuildUtil.luau` with configurable tag prefix and Studio-only zone list, enforcing `Lighting.LightingStyle` + `PrioritizeLightingQuality = true`.
2. **Replace `check_hotloops.ps1` with Recursive Lune Scanner (`scripts/perf/audit_hotloops.luau`)**:
   - Recursively scans `src/client`, `src/server`, and `src/shared` in `< 20 ms` (cross-platform, no PowerShell regex drift).
   - Flags unannotated `:GetDescendants()`, `RaycastParams.new()`, `OverlapParams.new()`, `Instance.new()`, `CollectionService:GetTagged()`, unthrottled `:FireServer()`/`:FireClient()`, high `:SetAttribute()` counts, and `while true do task.wait()` loops without `PerfMonitor` instrumentation.
3. **Create Dual-Runtime World Auditor (`WorldAuditCore.luau` + `audit_rbxl.luau` + `audit_world_studio.luau`)**:
   - Single pure evaluation module shared by Lune offline CI (`.rbxl`/`.rbxm` in `~18 ms`, using `CFrame.Position`, computed Attachment world positions, `pcall`-guarded `MeshContent`/`CollisionFidelity`, explicit `dm:Destroy()`) and Studio Edit-mode MCP `execute_luau` (covers cloud-persisted places + authoritative `CollisionFidelity`).
   - Adds missing checks: `SurfaceGui.PixelsPerStud`, `BillboardGui.MaxDistance`, `MeshPart.RenderFidelity`/`DoubleSided`/unique-`MeshContent` instancing splits, `CanvasGroup` nesting & `ZIndexBehavior`, `ParticleEmitter` `Rate * Lifetime.Max`, `Texture`/`Decal` density, multi-elevation light overlap probing (auto-sampling floor/marker Y levels instead of hardcoded `Y = 5`), `StreamingEnabled`/`ModelStreamingMode`, `Lighting.LightingStyle`, and Studio-only zone leak checks.
4. **Ship a Standard Automated Playtest & Visual QA Playbook (Devkit Plugin Skill)**:
   - **Pre-change**: `screen_capture` at every `PerfBenchmarkStation` camera angle + Edit-mode `WorldAudit`.
   - **Post-change**: `verify.ps1` (Tier 1 Lune hot-loop + `.rbxl` audit) -> Edit-mode `WorldAudit` + matching `screen_capture` diff -> `start_stop_play(true)` -> `StudioBridge` `PerfController.runBenchmark()` + `character_navigation` / `user_keyboard_input` / `user_mouse_input` smoke tour -> selective `video_capture` if verifying animation/VFX/cull smoothness -> `get_console_output` zero-error gate -> `start_stop_play(false)`.
   - **Human Sign-Off Gate**: Focused-Studio FPS/GPU benchmark (`F4 -> Run Bench`), Studio Device Emulator visual/touch layout pass, and real low-end mobile device memory/FPS sanity check.
