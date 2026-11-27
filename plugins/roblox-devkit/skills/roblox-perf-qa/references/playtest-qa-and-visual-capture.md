# Visual Capture, Unfocused Throttle & Profiling Recipes

## 1. Dual-Quality Edit `screen_capture` (Zero FRM Drift)

Studio's automatic FrameRate Manager (`EnableFRM = true`) scales shadows unpredictably across checks. Pin quality deterministically in `Edit` `execute_luau` before `screen_capture` at each `PerfBenchmarkStation`:
```luau
local rendering = settings().Rendering
local prevFrm = rendering.EnableFRM
local prevQual = rendering.EditQualityLevel
rendering.EnableFRM = false
rendering.EditQualityLevel = Enum.QualityLevel.Level16 -- or Level04
-- run screen_capture(camera_position, look_at_position)
rendering.EnableFRM = prevFrm
rendering.EditQualityLevel = prevQual
```

## 2. Unfocused Windows 11 Studio (`~15–17 FPS`) Handling

- **Focus event API**: `UserInputService.WindowFocused` and `WindowFocusReleased` are **RBXScriptSignal events**, not boolean properties. Pair listeners on those events with `Stats.FrameTime` (`p50` in `[63, 70] ms` while `RenderCPUFrameTime < 15 ms`) inside `PerfController`.
- **Automated grading**: During unfocused MCP runs (`backgroundThrottleDetected = true`), gate strictly on hardware-invariant metrics (drawcalls, triangles, light overlaps, culler active/culled counts, script CPU p95, `Workspace:GetRealPhysicsFPS()`, GC delta, `0` console errors), then request a focused-Studio `F4` + real-device mobile check before ship.
- **`Stats` unit & memory guards**: `Stats.HeartbeatTime` and `Stats.PhysicsStepTime` are in **seconds** (multiply by `1000` for ms). Guard every `Stats:GetMemoryUsageMbForTag(...)` call with `if Stats.MemoryTrackingEnabled then`.

## 3. Selective Client `video_capture`, `qa_tour.luau` & `ScriptProfilerService`

- **Client `video_capture`**: `start_stop_play(true)` -> `video_capture(is_start: true, datamodel_type: "Client")` -> run `qa_tour.luau` (`character_navigation`, `user_keyboard_input`, `user_mouse_input`) -> `video_capture(is_start: false, datamodel_type: "Client")`. Extract keyframe PNGs with `ffmpeg -ss <sec> -i <video.mp4> -frames:v 1 <out.png>` and inspect via `read_file`.
- **Studio Device Emulator**: Validates layout, safe areas, and touch ergonomics only — never treat it as a mobile CPU/GPU/RAM benchmark.
- **`ScriptProfilerService` (`PluginSecurity`)**: When any `PerfMonitor` scope exceeds `1.0 ms` p95, call `ScriptProfilerService:ServerStart(1000)` (or `ClientStart`), run workload, `ServerStop()`, `ServerRequestData()`, connect `OnNewData`, and `DeserializeJSON` to isolate exact hot functions.
- **Open Cloud Luau Execution (Tier 4)**: Headless **server-only** soak tests (`POST /cloud/v2/universes/{u}/places/{p}/luau-execution-session-tasks`, max `5` min/task, max `10` concurrent tasks/place). No client scripts, GPU stats, or visual captures.
