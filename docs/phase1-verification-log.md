# Phase 1 Verification Log — Workstation Toolchain & Live Windows 11 / Studio Spikes

- **Date**: 2026-11-27
- **Environment**: Windows 11 · PowerShell `5.1.26100.9818` · Roblox Studio (`version-8d7a1009c17e4ff8`, Private Experience `universeId: 10776313947` / `placeId: 107212663331272`) · Account `userId: 4313371825` (ID-verified: `2,000` audio uploads/month)
- **Spec Reference**: [environment-spec.md](./architecture/environment-spec.md) (§3 & §7 Phase 1) — *Note: all §4 adjustments below have been folded into `environment-spec.md` and ADRs 0005–0007, and `scripts/setup-human-wizard.sh` was migrated to native PowerShell 5.1 (`scripts/setup-human-wizard.ps1`); treat `environment-spec.md` as the sole live spec and this file as historical Phase 1 evidence.*
- **Overall Result**: **6 / 6 Verification Spikes PASSED** · `scripts/setup-workstation.ps1` verified idempotent (`6.8s` re-run, `exit 0`)

---

## 1. Workstation Toolchain & Human Setup Verification (§3)

### 1.1 Automated Toolchain Script (`scripts/setup-workstation.ps1`)
- **Pass 1 (Fresh Install)**: `exit 0`
- **Pass 2 (Idempotency Re-Run)**: `exit 0` in **`6.8s`**
- **PATH Hygiene**:
  - Unshadowed `C:\Users\Ivan\.local\bin\rojo.exe` and `C:\Users\Ivan\.local\bin\lune.exe` (moved to `C:\Users\Ivan\.local\shadowed-backup\`).
  - Reordered User `Path` so `C:\Users\Ivan\.rokit\bin` precedes `C:\Users\Ivan\.local\bin`.
  - Verified all 10 Rokit shims resolve strictly to `C:\Users\Ivan\.rokit\bin\`.
- **Pinned Rokit Tools Installed Globally (`~/.rokit/rokit.toml`)**:
  - `rojo-rbx/rojo@7.7.1`, `lune-org/lune@0.11.1`, `Kampfkarren/selene@0.32.0`, `JohnnyMorganz/StyLua@2.6.0`, `JohnnyMorganz/luau-lsp@1.70.1`, `UpliftGames/wally@0.3.2`, `JohnnyMorganz/wally-package-types@1.7.0`, `1Axen/blink@0.18.9` (`Blink 0.18.9`), `seaofvoices/darklua@0.19.0`, `jackTabsCode/asphalt@2.0.2`.
- **3D / PBR / Audio Desktop & CLI Tools**:
  - **Blender**: `Blender 4.5.10 LTS` (`BlenderFoundation.Blender.LTS.4.5` via `winget`), added to User `Path`.
  - **Blender Addons Enabled** (confirmed `Roblox/roblox-blender-plugin` NOT installed):
    - `rokoko_studio_live_blender` (`v1-4-4`, repacked with underscore top-level module name to avoid Python hyphen-import failure)
    - `bl_ext.user_default.roblox_animations_importer_exporter` (RBXMonkey `rbx_anims_v3.1.3.zip` via Blender 4.5 Extensions API)
    - `blender_mcp_addon` (`ahujasid/blender-mcp/main/addon.py`)
  - **Material Maker**: `1.8` portable (`%LOCALAPPDATA%\roblox-devkit-tools\material-maker\material_maker_1_8_windows\material_maker.exe`), added to User `Path`.
  - **`rfxgen`**: `5.0` portable (`%LOCALAPPDATA%\roblox-devkit-tools\rfxgen\rfxgen_v5.0_win_x64\rfxgen.exe`), added to User `Path`.
  - **Verified Pre-Installed Prerequisites**: `node` (`v26.7.0`), `uv`, `uvx`, `ffmpeg`, `git`, `python` (`3.11`).
  - **PyPI Note for Phase 2**: `blender-mcp` v2.0.0 on PyPI reports `"Renamed to mcp-for-blender. Installing this package installs it for you."` — prefer `uvx mcp-for-blender` (or keep `uvx blender-mcp` alias) in `plugins/roblox-devkit/mcp_config.json`.

### 1.2 Human-Only Setup Wizard (`scripts/setup-human-wizard.sh`)
- Syntax validated via Git Bash (`bash -n` exit `0`, LF line endings); `.env`, `.env.*`, and `.scratch/phase1-smoke/` added to `.gitignore`.
- **Verified Outcomes**:
  - Studio plugins installed: **UI Labs** (`14293316215`) and **RBXMonkey** (`16708835782`) under `AppData\Local\Roblox\4313371825\InstalledPlugins`.
  - `ASPHALT_API_KEY` set in Windows User env vars and verified live against `GET /cloud/v2/users/4313371825/asset-quotas?resourceType=RateLimitUpload&assetType=Audio` → **`200 OK`: `capacity: "2000"`, `period: "MONTH"`** (ID-verified tier).
  - Global Antigravity plugins: `mobbin` (`enabled: false`), `gemini-api` (`enabled: false`), `context7` (enabled), `swarm` (`enabled: true`).
  - Global `Roblox_Studio` kept active in `~/.gemini/config/mcp_config.json` during Phase 1 (deferred cutover until Phase 2 authors `plugins/roblox-devkit/mcp_config.json`).

---

## 2. Locked Empirical Decisions Matrix (Phases 2–3 Input)

| Decision Area | Locked Choice / Finding | Empirical Evidence |
| --- | --- | --- |
| **Typed Buffer Networking** | **`1Axen/blink@0.18.9`** (no Zap fallback needed) | Extracted cleanly via Rokit on Windows 11 (`Blink 0.18.9`), generated `Client.luau`/`Server.luau`/`Types.luau` with zero errors. |
| **`luau-lsp 1.70.1` Solver Flag** | **Pin `--flag:LuauSolverV2=false`** | On nested `Vide 0.4.1` (`create("UIScale")`, `spring`, `show`, `indexes`) + `vide-charm 0.4.1`: `default` = `exit 0`, `--flag:LuauSolverV2=false` = `exit 0`, **`--flag:LuauSolverV2=true` = `exit 1`** (`Property '"UIScale"' does not exist on type 'Instances'`). |
| **`darklua.release.json` Rules** | **Drop `remove_if_expression`**; keep `inject_global_value` (`__STUDIO_DEV__ = false`) + `remove_unused_if_branch` + `remove_assertions` + `compute_expression` | Stripped both client & server `__STUDIO_DEV__` blocks cleanly in `26.8 ms`, but `remove_if_expression` rewrote native Luau `if/then/else` expressions into table-allocating `(cond and {a} or {b})[1]`. |
| **Blender `.glb` Scale & Import** | **`Unit System = None` (1 unit = 1 stud), `export_yup = True`** + mandatory post-import **Asset Sanitizer** | `4×4×4` Blender crate imported at exact `[4, 4, 4]` studs (`bboxSize: [4, 3.999, 3.999]`), bottom-center pivot preserved, embedded albedo preserved (`rbxassetid://83091978628458`). Arrived with `Anchored = false`, `PackageLink = 1`, `CollisionFidelity = Default` — confirming Asset Sanitizer is mandatory. |
| **Blender `.fbx` Export Polarity** | **`axis_forward='-Z'`, `axis_up='Y'`, `global_scale=0.01`, `apply_unit_scale=True`, `apply_scale_options='FBX_SCALE_ALL'`, `bake_space_transform=False`** | Both `axis_forward='-Z'` (`81277368622017`) and `axis_forward='Z'` (`109354235650243`) imported at exact `[2, 4, 4]` studs with Blender Front (`-Y`) nose cone aligned to Roblox Forward (`-Z`, `noseDeltaFromPivot = [0, 2, -1]`) because Open Cloud reads FBX `GlobalSettings` axis headers when `bake_space_transform=False`. Standardize on `axis_forward='-Z'` (matches Roblox official docs). |
| **Material Maker 1.8 Headless CLI** | **Must pass forward-slash paths (`C:/...`) on Windows 11**; `--target Blender` outputs **true OpenGL `+Y`** normals + `.exr` Roughness/Metalness | Windows backslash `-o` path crashed with `0xC0000005` on Vulkan/OpenGL3/D3D12. Forward-slash `-o` exited `0` on Vulkan. Visual + pixel verification confirmed `bricks_normal.png` is OpenGL `+Y` (top brick edges green/cyan `G ≈ 223.6`, bottom magenta `G ≈ 32.5`) with correct 3D relief in Studio. Note: `.exr` maps must be converted to 8-bit grayscale PNG (`512²`/`1024²`) by `normalize_pbr.py` before Asphalt sync. |
| **Lune `.rbxm` Animation Upload** | **`@lune/roblox` `serializeModel({ KeyframeSequence })` → Asphalt `[inputs.animations]` works directly** | `lune_wave.rbxm` (`694` bytes) uploaded via `asphalt sync cloud` → `rbxassetid://87702275713215`, loaded and played natively on R15 `Animator` (`length = 1.0s`, `isPlaying = true`, `Action` priority) with zero Studio re-save needed. |
| **`generate_animation` Output Shape** | Returns JSON `{publishedAssetId, status, rigPath, clipPath, tag}` + writes `KeyframeSequence` under `ServerStorage.RBX_ASSISTANT_ANIMGEN.<name>` | Live test (`textPrompt = "wave hello"`, `duration = 2`) returned `publishedAssetId: "rbxassetid://115480582572686"`, `rigPath: "Workspace.Rig"`, `clipPath: "ServerStorage.RBX_ASSISTANT_ANIMGEN.waveHello"` (`KeyframeSequence`, `61` `Keyframe` children, `1.966s`). |
| **Studio `PluginSecurity` APIs** | **All 3 verified writable/callable in `execute_luau`** (`EnableFRM`, `EditQualityLevel`, `ScriptProfilerService`) | `EnableFRM = false` + `EditQualityLevel` (`Level04` ↔ `Level16`) toggled cleanly; `ScriptProfilerService` `ServerStart`/`ServerStop`/`ServerRequestData`/`OnNewData`/`DeserializeJSON` returned `version: 2`, `657` bytes, `5` nodes. |
| **Play-Mode Visual QA (Unfocused Win11)** | **Both `video_capture(Client)` and `subagent("screen_capture")` render full 3D + HUD cleanly when unfocused** | `video_capture(Client)` produced `1904×848` H.264 MP4 + `manifest.json` + `pts.json` (`~17.0 fps` due to unfocused ~15–17 FPS throttle, `frameTimeMs = 65.6 ms`); extracted PNG keyframes & `subagent("screen_capture")` both verified crisp 3D + lighting + VFX + top-left HUD (not blank/black). |
| **Antigravity Hooks (`hooks.json`)** | Exact Windows 11 `toolCall.name` values: `write_file`, `edit_file`, `read_file`, `run_command`, `call_mcp_tool`, `invoke_subagent`, `send_message`, `update_focus`. **CRITICAL**: `PreToolUse` returning `{}` **denies** the tool call! | Live logged to `.scratch/phase1-smoke/hook-payloads-v2.jsonl`. Pass-through `PreToolUse` hooks MUST emit `{"decision": "ask"}` (preserves permission cache) or `{"decision": "allow"}`, never `{}`. Node `v26.7.0` in-script time is `4.7–11.4 ms`, while `cmd /c node` wall-clock averages **`110.8 ms`** (vs. `86.6 ms` Python, `395.0 ms` PowerShell). |
| **Antigravity Subagents (`agents/*.md`)** | **CRITICAL**: Omitting `tools:` yields a **read-only** subagent even with `commandExecutionPolicy: auto`. Explicit `tools: [read_file, write_file, edit_file, run_command]` works with **zero hangs**. | `phase1-probe-cmd` (no `tools:`) got 8 read-only tools (no `write_file`/`edit_file`/`run_command`). `phase1-probe-tools` (explicit `tools:` + `inheritMcp: false`) got exact write/shell tools, zero MCP tools, and completed cleanly without hanging. |

---

## 3. Raw Evidence Log by Spike

### Spike 1 — Map / 3D / PBR (`PASS`)
- **Blender 4.5.10 `.glb` export**: `smoke_crate.glb` (`60` tris, `4×4×4` studs, bottom-center pivot, packed 64×64 wooden crate albedo).
  - Note: `rokoko_studio_live_blender` prints harmless startup stderr (`Error: LZ4 module didn't load`, `ModuleNotFoundError: No module named 'boto3'`) on headless Blender 4.5 invocations; Blender exits `0` cleanly.
- **Studio MCP `open_cloud_invoke` + `insert_asset`**:
  - `POST /assets/v1/assets` → `operationId: 5405b8de-c4ee-4e91-847a-438dae12050e` → `moderationState: "Approved"` → `assetId: 112942295379432`.
  - Pre-sanitizer state: `bboxSize: [4, 3.999, 3.999]`, `meshParts[0].size: [4, 4, 4]`, `textureId: "rbxassetid://83091978628458"`, `anchored: false`, `packageLinks: 1`, `collisionFidelity: Default`.
  - Post-sanitizer state: `strippedPackageLinks: 1`, `strippedScripts: 0`, `anchored: true`, `collisionFidelity: Box`, `CanCollide = false` + invisible `CollisionProxy` `Part`.
- **Material Maker 1.8 + Asphalt `[inputs.pbr]` (`bleed = false`)**:
  - `examples/bricks.ptex` exported cleanly with forward-slash `-o` → `bricks_albedo.png`, `bricks_normal.png` (`OpenGL +Y` verified visually and numerically: `g_top_edge ≈ 223.6`, `g_bot_edge ≈ 32.5`), plus `.exr` roughness/metal/occlusion/displace.
  - Resized to `512×512` PNGs and uploaded via `asphalt sync cloud`: `bricks_albedo_512 = rbxassetid://115297301251263`, `bricks_normal_512 = rbxassetid://139836356126910`. Rendered on `MaterialVariant` in Studio with crisp lit normal relief.

### Spike 2 — Lighting / VFX / Audio (`PASS`)
- **VFX generation & Asphalt `[inputs.vfx]` (`bleed = true`)**:
  - `uv run gen_flipbook_smoke.py` → `512×512` 4×4 RGBA flipbook (`45,256` bytes) → `asphalt sync studio` (`rbxasset://.asphalt-asphalt-test/...`) + `asphalt sync cloud` (`rbxassetid://75739206282294`).
  - `blender --background -E CYCLES` → `256×256` RGBA volumetric smoke puff (`74,111` bytes, 16 samples + OpenImageDenoise + transparent film) → `asphalt sync cloud` (`rbxassetid://92058902376007`).
  - Note: Luau enum names for flipbooks are `Enum.ParticleFlipbookLayout.Grid4x4` and `Enum.ParticleFlipbookMode.OneShot` (not `Enum.FlipbookLayout`).
- **Dual `EditQualityLevel` `screen_capture`**:
  - `Level16` (`EnableFRM = false`): crisp `Realistic` PointLight shadows, neon bloom halo, normal-map specular relief, alpha-bled flipbook rings + Cycles smoke.
  - `Level04`: shadows dropped, bloom disabled, normal specular flattened — confirmed clean deterministic dual-tier visual QA.
- **Audio (`rfxgen` + FFmpeg + Asphalt `[inputs.audio]` + Modular Audio API)**:
  - `rfxgen.exe --generate coin` + `hit` (`48000,16,1`) → FFmpeg concat (`0.25s` silence gap) + `loudnorm` (`I=-16:TP=-1.5:LRA=11`) → `smoke_sprite.ogg` (`vorbis`, `48000 Hz`, mono, `0.6746s`, `8,588` bytes).
  - Uploaded via `asphalt sync cloud` (`rbxassetid://116889595306405`) and synced locally via `asphalt sync studio`.
  - Play-mode Client chain (`AudioPlayer` with `PlaybackRegion = NumberRange.new(0, 0.35)` → `Wire` → `AudioAnalyzer` → `Wire` → `AudioLimiter` → `Wire` → `AudioDeviceOutput`):
    - Cloud asset: `isReady: true`, `timeLength: 0.674`, **`maxRmsLevel: 0.3094 > 0`**, `maxPeakLevel: 0.7904`.
    - Studio local asset: `isReady: true`, `timeLength: 0.674`, **`maxRmsLevel: 0.3174 > 0`**, `maxPeakLevel: 0.7673`.

### Spike 3 — Animation (`PASS`)
- **`generate_animation`**:
  - Output: `{"publishedAssetId":"rbxassetid://115480582572686","status":"Animation generated successfully","rigPath":"Workspace.Rig","clipPath":"ServerStorage.RBX_ASSISTANT_ANIMGEN.waveHello","tag":"Assistant-AnimationGenLink-7beb919e-5067-455b-bb1d-546c823f927e"}`.
  - `clipClass: "KeyframeSequence"`, `61` `Keyframe` children; played cleanly on `Workspace.Rig` `Animator` (`length = 1.966s`).
- **Lune `@lune/roblox` `serializeModel` `.rbxm` via Asphalt `[inputs.animations]`**:
  - `lune_wave.rbxm` (`694` bytes, 3 keyframes, R15 `Pose` hierarchy) uploaded cleanly via `asphalt sync cloud` → `rbxassetid://87702275713215`.
  - Note: `asphalt sync studio` logs `[WARN] Models and Animations cannot be synced to Studio without having been uploaded first` (matches ADR 0004: use `AnimationClipProvider:RegisterAnimationClip` for zero-upload dev preview, Asphalt cloud for persistent `AnimationId`s).
  - Live Client playback on `Workspace.Rig` `Animator`: `ok: true`, `length: 1`, `isPlaying: true`, `priority: Enum.AnimationPriority.Action`.
- **Blender `.fbx` Facing Polarity (`-Z` vs `+Z`)**:
  - Exported asymmetric arrow-nose meshes facing Blender Front (`-Y`) with `global_scale=0.01`, `apply_unit_scale=True`, `apply_scale_options='FBX_SCALE_ALL'`, `axis_up='Y'`, `bake_space_transform=False`.
  - Uploaded via `open_cloud_invoke`: `facing_negZ.fbx` (`81277368622017`) and `facing_posZ.fbx` (`109354235650243`).
  - Inserted at identity `PivotTo` orientation: both measured `size: [2, 4, 4]` and `noseDeltaFromPivot: [0, 2, -1]` (pointing squarely at the `-Z` Roblox Forward reference bar, visually confirmed in `screen_capture`).

### Spike 4 — Coding & UI (`PASS`)
- **`Blink 0.18.9`**: Compiled `blink.blink` → `Client.luau`, `Server.luau`, `Types.luau` natively on Windows 11.
- **`sync-packages` sequence**: `wally install` (`Vide@0.4.1`, `Charm@0.11.1`, `VideCharm@0.4.1`, `Trove@1.8.0`, `ProfileStore@1.0.3`) → `rojo sourcemap --include-non-scripts` → `wally-package-types` on `Packages/` and `ServerPackages/` succeeded (`exit 0`).
- **`luau-lsp 1.70.1` solver flag matrix** (tested on `SmokeUi.luau` + `SmokeUiStress.luau` using `Vide.spring`/`show`/`indexes`/`create("UIScale")` + `vide-charm` + `Blink` + `ProfileStore`):
  - Default: `exit 0` (0 errors)
  - `--flag:LuauSolverV2=false`: `exit 0` (0 errors) — **LOCKED**
  - `--flag:LuauSolverV2=true`: `exit 1` (`Property '"UIScale"' does not exist on type 'Instances'`)
- **Lune `frktest@0.0.4`**: GitHub tag is `0.0.4` (no `v` prefix); ran unit suite with `exit 0` (`191 ms` including cold Lune startup on Windows 11).
  - PowerShell 5.1 pitfall noted: `Set-Content -Encoding UTF8` writes a UTF-8 BOM (`U+FEFF`) that breaks Lune and `luau-lsp`; always write UTF-8 without BOM in PowerShell scripts (`[System.Text.UTF8Encoding]::new($false)`).
- **`Darklua 0.19.0`**: `darklua process --config darklua.release.json src dist` processed 6 files in `26.8 ms` (`exit 0`); both client & server `if __STUDIO_DEV__ then ... end` markers completely stripped (`False` / `False`).
- **`UiStoryMounter` + `screen_capture`**: Mounted `ScreenGui` (`ScreenInsets = CoreUISafeInsets`) into `StarterGui`; captured crisply in Edit-mode `screen_capture` (`Level16` and `Level04`) and Play-mode `video_capture`.

### Spike 5 — Performance & QA (`PASS`)
- **`PluginSecurity` checks in `execute_luau`**:
  - `settings().Rendering.EnableFRM` (`false`) and `EditQualityLevel` (`Level04` / `Level16`): `ok: true`.
  - `ScriptProfilerService` live Server capture (`ServerStart(1000)` → math load → `ServerStop()` → `ServerRequestData()` → `OnNewData` → `DeserializeJSON`): `ok: true`, `version: 2`, `rawJsonBytes: 657`, `nodeCount: 5`, `funcCount: 4`.
- **`WorldAuditCore` dual execution**:
  - Offline Lune (`501` parts, `3` lights, `2` shadow lights, `1` unbounded/high-PPS `SurfaceGui`, `1` `MeshPart`): `deser = 10.08 ms`, `audit = 5.40 ms`, **total = `15.48 ms`** (`cfChecked = 0` as expected in Lune).
  - Live Studio Edit (`9` parts, `1` `MeshPart`): **`0.07 ms`**, `cfChecked = 1`, `sampleCF = "Enum.CollisionFidelity.Box"`, `lightingStyle = "Enum.LightingStyle.Realistic"`.
- **Unfocused Windows 11 Play-Mode Visual & Perf Behavior**:
  - `Stats.FrameTime = 65.6 ms` (~15.2 FPS background throttle confirmed).
  - Note: `UserInputService.WindowFocused` is an **Event (`RBXScriptSignal`)**, not a boolean property — `PerfController` must track focus via `WindowFocused`/`WindowFocusReleased` event listeners paired with the `FrameTime` heuristic.
  - `video_capture(datamodel_type: "Client")`: `status: "completed"`, `warnings: []`, `1904×848` H.264 MP4 (`audio: true`, `510` frames / `30.031s` ≈ `17.0 fps`, `observed_capture_drops: 27`), plus `manifest.json` and `pts.json` (`1/90000` timebase). Extracted FFmpeg keyframes (`1s`, `25s`) rendered full 3D + lighting + VFX + HUD crisply.
  - `subagent("screen_capture")` during unfocused Play mode: accurately described 3D brick wall, orange rings, shadows, skybox, and top-left HUD (`Score 420 (x3)`).
  - `get_console_output`: `0` errors/warnings from any Phase 1 test.

### Spike 6 — Antigravity Hooks & Subagents (`PASS`)
- **Live `PreToolUse` / `PostToolUse` Payloads**:
  - Captured exact `toolCall.name` values: `write_file` (`["Content","Overwrite","Path"]`), `edit_file` (`["Path","Replacement","Target"]`), `read_file` (`["Path"]`), `run_command` (`["CommandLine","WaitMsBeforeAsync","toolSummary"]`), `call_mcp_tool` (`["Arguments","ServerName","ToolName"]`), `invoke_subagent`, `send_message`, `update_focus`.
  - Confirmed `process.cwd()` inside hook process equals the directory containing `hooks.json` (`.agents/`), while `payload.cwd` equals the workspace root.
  - Confirmed `PreToolUse` returning `{}` **hard-denies** the tool call (`tool call denied by pre-tool hook`).
- **Windows 11 Hook Process-Spawn Latency Benchmarks (6 runs each)**:
  - `cmd /c python -c`: avg **`86.6 ms`** (min `75.2 ms`)
  - `direct node .mjs`: avg **`100.0 ms`** (min `87.6 ms`)
  - `cmd /c node .mjs`: avg **`110.8 ms`** (min `99.9 ms`, in-script execution `4.7–11.4 ms`)
  - `cmd /c node .cjs`: avg **`142.1 ms`** (min `109.7 ms`)
  - `cmd /c powershell`: avg **`395.0 ms`** (min `365.8 ms`)
- **Declarative Subagents (`agents/*.md`)**:
  - `phase1-probe-cmd` (`tools:` omitted, `commandExecutionPolicy: auto`, `inheritMcp: false`): received only 8 read-only tools (`read_file`, `search_web`, `generate_image`, `list_resources`, `read_resource`, `schedule`, `manage_task`, `send_message`) — NO `write_file`/`edit_file`/`run_command`.
  - `phase1-probe-tools` (`tools: [read_file, write_file, edit_file, run_command]`, `commandExecutionPolicy: auto`, `inheritMcp: false`): received exact write/shell tools + zero MCP tools, completed with zero hangs.

---

## 4. Required Spec Adjustments for Phases 2 & 3

1. **Phase 2 `plugins/roblox-devkit/agents/*.md`**: Do **NOT** omit `tools:` on write-capable subagents (`luau-implementer.md`, `perf-auditor.md`, `playtest-qa.md`, `blender-artist.md`). Explicitly list verified Antigravity 2.0 tool names (`read_file`, `write_file`, `edit_file`, `run_command`, plus `call_mcp_tool` when `inheritMcp: true`). Keep `tools:` omitted only for strictly read-only inspectors if desired.
2. **Phase 2 `plugins/roblox-devkit/scripts/hooks/safety-gate.mjs` (`PreToolUse`)**: Always emit `{"decision": "ask"}` on non-blocked pass-through calls (never `{}`), and target exact Antigravity 2.0 tool names (`write_file|edit_file|run_command|call_mcp_tool` alongside legacy aliases). Keep `PreToolUse` matchers narrow (never `"*"`) because each `cmd /c node` hook invocation costs `~110 ms` wall-clock on Windows 11.
3. **Phase 2 `plugins/roblox-devkit/mcp_config.json`**: Use `uvx mcp-for-blender` (renamed from `blender-mcp` v2.0.0) with `DISABLE_TELEMETRY=true`. After Phase 2 creates `plugins/roblox-devkit/mcp_config.json`, run Stage 5 of `scripts/setup-human-wizard.sh` (`y`) to remove global `Roblox_Studio` from `~/.gemini/config/mcp_config.json`.
4. **Phase 2 `roblox-world-build` & `roblox-lighting-vfx` Skills**: Document (a) Material Maker 1.8 Windows 11 forward-slash CLI path requirement and `.exr`→PNG conversion via `normalize_pbr.py`, (b) `Enum.ParticleFlipbookLayout` / `Enum.ParticleFlipbookMode` exact enum names, and (c) `scripts/setup-workstation.ps1` Rokoko Blender 4.5 harmless `LZ4`/`boto3` stderr notice.
5. **Phase 3 `starter-kit/`**:
   - Pin `--flag:LuauSolverV2=false` in `scripts/verify.ps1` `luau-lsp analyze`.
   - Exclude `remove_if_expression` from `darklua.release.json` to preserve zero-allocation native Luau `if/then/else` expressions.
   - Track Studio window focus in `PerfController.luau` via `UserInputService.WindowFocused` / `WindowFocusReleased` events (not as a boolean property) + `Stats.FrameTime` heuristic.
   - Use UTF-8 without BOM (`[System.Text.UTF8Encoding]::new($false)`) in any PowerShell script that writes `.luau` / `.d.luau` files.
   - Fetch `itsfrank/frktest` from tag `0.0.4` (no `v` prefix).
