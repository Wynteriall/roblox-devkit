# 01 — Roblox Studio MCP, Built-In AI Generators, and Open Cloud Asset Pipelines

**Date**: 2026-11-26  
**Scope**: Primary-source audit of the installed `Roblox_Studio` Connector (`StudioMCP.exe`), Roblox Studio's built-in AI generators, Play-mode visual capture quirks, and \$0 automated asset upload/sync pipelines (Roblox Open Cloud APIs, Asphalt, Tarmac, and `rbxcloud`).  
**Constraints**: Roblox-only, strictly \$0, agent-first / human-sign-off, 1-Week MVP on Windows 11.

---

## Executive Verdict

1. **`Roblox_Studio` and `roblox-dev_studio` are exact duplicates** (40/40 files, 0 SHA-256 diffs), both launching `%LOCALAPPDATA%\Roblox\mcp.bat` → `StudioMCP.exe`. Keep one global `Roblox_Studio` Connector in `C:/Users/Ivan/.gemini/config/mcp_config.json` and omit duplicate MCP entries from the Devkit Plugin.
2. **All 9 built-in Studio AI generator MCP tools are \$0** (`generate_scene`, `generate_mesh`, `generate_procedural_model`, `generate_material`, `generate_texture`, `generate_animation`, `generate_avatar`, `auto_setup_avatar`, `segment_mesh`), governed by rolling quotas (e.g., 50 procedural models / 24h) and automated moderation.
3. **Play-mode `screen_capture` produced dark 3D viewports because `screen_capture` is an Edit-time tool** (no `datamodel_type` parameter; schema explicitly states *"Capture current edit-time screen"*), compounded by Windows 11 unfocused-window throttling (`15 FPS`). Fix: use `screen_capture` in **Edit mode** with camera bookmarks, use **`video_capture(datamodel_type: "Client")`** (plus FFmpeg keyframe extraction or direct video reads) in **Play mode**, and keep `execute_luau` math assertions mandatory.
4. **Best \$0 automated asset pipeline is hybrid**: use **Asphalt v2.0.2** (`rokit add jacktabscode/asphalt`) with a free Open Cloud API key for 2D UI/SVGs, PBR texture maps (with `bleed = false` for non-color maps), and audio — using `asphalt sync studio` for zero-upload local iteration and `asphalt sync cloud` for lockfile-tracked publishing — paired with **`open_cloud_invoke` + `rbx-import-asset`** for Blender `.glb`/`.fbx` meshes (zero API key required, but requires a **published** private dev experience + approved Studio Upload Folder).
5. **Hard \$0 trap**: Roblox video uploads (`.mp4`/`.mov`) cost **2,000 Robux each** and must be banned in Devkit Plugin rules. **Bonus discovery**: Studio ships **13 built-in `rbx-*` skills** (including `rbx-device-simulator-lua`, `rbx-perf-profiling`, `rbx-scene-analysis`, `rbx-network-simulator`, and `rbx-import-asset`) that Antigravity should invoke via `get_roblox_skill` instead of re-implementing.

---

## 1. Duplicate MCP Server Audit (`Roblox_Studio` vs `roblox-dev_studio`)

### Findings
- **Byte-for-byte identity**: Comparing `C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/` against `C:/Users/Ivan/.gemini/antigravity/mcp/roblox-dev_studio/` confirms **40 identical files** (39 tool `.json` schemas + `instructions.md`: *"Studio MCP Proxy - bridges MCP clients with Roblox Studio"*), **0 SHA-256 differences**.
- **Root cause of duplication**:
  1. Global Antigravity config ([`C:/Users/Ivan/.gemini/config/mcp_config.json`](file:///C:/Users/Ivan/.gemini/config/mcp_config.json)) registers `"Roblox_Studio"` executing `cmd.exe /c "cd /d %LOCALAPPDATA%\Roblox && .\mcp.bat"`.
  2. Project-local plugin config ([`C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/mcp_config.json`](file:///C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/mcp_config.json)) registers `"studio"` (namespaced by Antigravity as `roblox-dev_studio`) executing `cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"`.
  3. Both invoke `C:/Users/Ivan/AppData/Local/Roblox/mcp.bat`, which executes the same native Studio proxy binary: `C:\Users\Ivan\AppData\Local\Roblox\Versions\version-8d7a1009c17e4ff8\StudioMCP.exe` (falling back to `HKCU\Software\Roblox\RobloxStudio\ContentFolder\..\StudioMCP.exe`).
- **Legacy server status**: The standalone open-source [`Roblox/studio-rust-mcp-server`](https://github.com/Roblox/studio-rust-mcp-server) repository is **archived** (`pushed_at: 2026-04-03`, README warning: *"This MCP Server is no longer being actively developed. We've shifted ongoing engineering investment to the built-in MCP Server included with Roblox Studio"*).

### Recommendation for `roblox-devkit`
- Standardize on the single global **`Roblox_Studio`** Connector in `C:/Users/Ivan/.gemini/config/mcp_config.json` (which matches Roblox Studio Quick Connect's canonical server name in [Connect to the Roblox Studio MCP server](https://create.roblox.com/docs/en-us/studio/mcp)).
- **Do not** add a second `studio` entry inside the `roblox-devkit` Devkit Plugin's `mcp_config.json` — doing so spawns a duplicate `StudioMCP.exe` proxy and doubles the 39 tool definitions in context.

---

## 2. Installed Roblox Studio MCP Tool Inventory (39 Tools)

Every tool (except `list_roblox_studios`) requires `studio_id` (obtained from `list_roblox_studios`), enabling deterministic multi-window targeting ([`list_roblox_studios.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/list_roblox_studios.json), [Studio MCP Docs](https://create.roblox.com/docs/en-us/studio/mcp)).

### 2.1 Built-In AI Generators & Helper Tools (11 Tools)

All built-in Studio AI generators are **\$0** inside Roblox Studio (no Robux or USD fees; governed by rolling platform quotas and automatic Roblox moderation) ([Assistant for Studio](https://create.roblox.com/docs/en-us/assistant/guide), [AI on Roblox](https://create.roblox.com/docs/en-us/ai/accelerated-workflows)).

| Tool | Local Schema | Required / Key Parameters | Capabilities, Limits & Verified Quirks |
| --- | --- | --- | --- |
| `generate_scene` | [`generate_scene.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_scene.json) | `studio_id`; `textPrompt` and/or `images` (`{type:"image", data, mimeType}` or URI); `boundingBoxPosition`, `boundingBoxSize` (studs), `useMeshGen` (default `true`) | Generates a multi-object scene of models/parts and **executes the generated script directly in the DataModel**. No `async` parameter. Best used inside an isolated staging folder/area so output can be audited or discarded cleanly. |
| `generate_mesh` | [`generate_mesh.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_mesh.json) | `textPrompt`, `studio_id`; `size` (`{x,y,z}`), `maxTriangles` (`12`–`20000`, default `10000` per [Assistant Guide](https://create.roblox.com/docs/en-us/assistant/guide)), `segmentation` (`auto`\|`none`\|`explicit`), `partNames` (max **8 parts**), `async` | Backed by Roblox Cube 3D. Produces textured `MeshPart`(s). **Quirk**: MCP schema accepts `textPrompt` only (no image-prompt field, unlike Studio Assistant UI `/generate_mesh`). Supports background execution via `async: true` + `wait_job_finished`. |
| `generate_procedural_model` | [`generate_procedural_model.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_procedural_model.json) | `prompt`, `studio_id`; `attachedImageUri` (`IMAGEID_<id>` from `store_image`), `segmentation`, `partNames` (max **8 parts**), `async` (schema instructs: **default `true`**) | Generates a native [`ProceduralModel`](https://create.roblox.com/docs/en-us/parts/procedural-models) (primitive parts + `Generator` `ModuleScript` implementing `OnGenerate(params, targetContainer)` + editable Attributes + `GeneratedFolder`). **Official quota**: **50 procedural models per rolling 24-hour window** ([Assistant Guide](https://create.roblox.com/docs/en-us/assistant/guide)). **Limits**: unsupported inside `Actor`, cannot convert to `Package`, dragger Joint Surfaces are not preserved across regenerations. |
| `generate_animation` | [`generate_animation.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_animation.json) | `studio_id`; `textPrompt` (new R15+ clip) OR `inputAssetId` (upscale R6 → R15); `duration`, `instance_path` (rig path; omits → selected rig or default rig) | Prompt-to-animation and R6-to-R15 Motion Rebuilder. No `async` param. **Schema-vs-doc discrepancy**: local JSON schema allows `duration` `1`–`30` seconds, while [`docs/en-us/studio/mcp.md`](https://create.roblox.com/docs/en-us/studio/mcp) states *"up to 10 seconds"*. Requires Studio Beta feature **Animation Generation in Assistant** if not yet GA on the local build. |
| `generate_texture` | [`generate_texture.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_texture.json) | `textPrompt`, `studio_id`; `instance_path` (no selection needed), `hintImage` (object; allows `textPrompt: ""`), `model` (`"Fast"` default \| `"Quality"`) | Re-textures an existing `MeshPart`/`Model` **in place**. **Fast**: 1K diffuse texture directly on `MeshPart` (<30s). **Quality**: 4K PBR via `SurfaceAppearance` (~2 min, research preview) ([Texture Generator](https://create.roblox.com/docs/en-us/studio/texture-generator)). **Warning**: do not edit the target mesh while running. Use for contextual props; use `generate_material` for tiled floors/walls. |
| `generate_material` | [`generate_material.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_material.json) | `materialPattern` (`Regular`\|`Organic`), `materialId`, `baseMaterial` (40-value enum), `materialDescription`, `studio_id`; `async` | Generates seamless tiling PBR `MaterialVariant` ([Material Generator](https://create.roblox.com/docs/en-us/studio/material-generator)). Returns `BaseMaterial` and `Name`; agent must assign both `BasePart.Material` and `BasePart.MaterialVariant` afterward. |
| `generate_avatar` | [`generate_avatar.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_avatar.json) | `textPrompt`, `studio_id`; `avatarName`, `dynamicHead`, `pipelineName` (`npc` baked clothing \| `modesty` body only), `r15Plus` (`HumanoidRigDescription`/`DigitsRigDescriptions`) | Generates rigged, animatable R15/R15+ avatar, **uploads it as a persistent asset**, and inserts it in front of the camera (takes several minutes). **Schema bug found**: description says *"prefer setting 'async' to true"*, but `async` is **missing** from `parameters.properties`. Intended for in-experience characters, not Marketplace bundles. |
| `auto_setup_avatar` | [`auto_setup_avatar.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/auto_setup_avatar.json) | `studio_id`; `instance_path`, `setup_type` (`Platform` default \| `Development`), `classifications` (`Body`\|`Layered`\|`EyeLayered`\|`Rigid`), `decal_to_dynamic_head`, `enable_additional_head_processing`, `r15_plus`, `reduce_triangles`, `align_front_angle` | Rigs, skins, cages, and partitions an existing static `Workspace` `Model` into an R15/R15+ avatar (3–5 min) ([Avatar Auto-Setup](https://create.roblox.com/docs/en-us/avatar-setup/auto-setup)). Use `setup_type: "Development"` for in-experience NPCs so Marketplace validation/mandatory triangle decimation can be skipped. Do not set `Selection` via `execute_luau`; pass `instance_path`. |
| `segment_mesh` | [`segment_mesh.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/segment_mesh.json) | `parts` (array, **max 5**), `studio_id`; `instance_path` | AI-segments an existing `MeshPart`/`Model` into up to 5 named sub-parts, inserting a new sibling `Model` (can re-run iteratively for >5 parts). Early preview; best results follow [recommended part names](https://create.roblox.com/docs/en-us/assistant/guide#recommended-part-names). |
| `wait_job_finished` | [`wait_job_finished.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/wait_job_finished.json) | `jobId`, `studio_id`; `timeout` | Polls an `async: true` job until `Completed`, `Failed`, or `Cancelled`. **Hard external MCP cap**: `timeout` defaults to 600s internally but is **capped at 45 seconds for external MCP clients**; returns `Running` when timeout elapses, requiring repeated calls. |
| `store_image` | [`store_image.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/store_image.json) | `filePath` (absolute local `.png`/`.jpg`/`.jpeg`, **max 5 MB**), `studio_id` | Converts a local image on disk into an ephemeral `IMAGEID_<id>` URI accepted by AI tools such as `generate_procedural_model.attachedImageUri`. Does **not** upload to Roblox Asset Server. |

> **Quota summary for Studio AI generators**: Only `generate_procedural_model` has a publicly documented numeric quota (**50 per rolling 24 hours**; [Assistant Guide](https://create.roblox.com/docs/en-us/assistant/guide)). Cube 3D (`generate_mesh`), Texture Generator, Material Generator, Animation Generator, and Avatar tools are free inside Studio but governed by dynamic, unpublished rolling quotas/rate limits (Cube 3D launched at 5/min). All AI inputs and outputs pass Roblox automated moderation. Note that runtime in-experience `GenerationService:GenerateModelAsync()` is separate and currently restricted to `Car5` and `Body1` fixed schemas ([Model Generation](https://create.roblox.com/docs/en-us/parts/model-generation)).

### 2.2 Playtesting, Visual Capture & Input Simulation (8 Tools)

| Tool | Local Schema | `datamodel_type` | Key Parameters & Capabilities |
| --- | --- | --- | --- |
| `get_studio_state` | [`get_studio_state.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/get_studio_state.json) | — | Returns current Studio mode (`Edit` vs `Play`) and available DataModel types. |
| `start_stop_play` | [`start_stop_play.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/start_stop_play.json) | — | `is_start: true` starts Play Solo; `false` returns to Edit mode. Works across teleports ([Studio MCP Docs](https://create.roblox.com/docs/en-us/studio/mcp)). |
| `get_console_output` | [`get_console_output.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/get_console_output.json) | — | Fetches Studio Output window logs (client + server). |
| `screen_capture` | [`screen_capture.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/screen_capture.json) | **None (Edit-time)** | `capture_id`, optional `camera_position: [x,y,z]`, `look_at_position: [x,y,z]`. Returns inline image data. Explicitly described as *"Capture current edit-time screen"*. |
| `video_capture` | [`video_capture.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/video_capture.json) | **`"Client"` (required)** | `is_start: true` / `false`. Records Play-mode gameplay to disk and returns JSON (`recording_id`, `status: "completed" \| "partial"`, file paths for `video`, `manifest`, `frame_times`, and `capture warnings`). Media is not inlined. |
| `character_navigation` | [`character_navigation.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/character_navigation.json) | **`"Client"` (required)** | Navigates character to `instance_path` (`game.*`, `LocalPlayer.*`, `Workspace.*`) OR `x, y, z`, with `speed_multiplier` (`0.1`–`10.0`, default `1.0`). |
| `user_mouse_input` | [`user_mouse_input.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/user_mouse_input.json) | **`"Client"` (required)** | Ordered `actions`: `moveTo`, `mouseButtonDown`, `mouseButtonUp`, `mouseButtonClick`, `scrollUp`, `scrollDown`, `wait` (`0`–`10000` ms); `mouse_button: "left" \| "right"`; screen `x, y` or `instance_path` (reused by subsequent steps when omitted). |
| `user_keyboard_input` | [`user_keyboard_input.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/user_keyboard_input.json) | **`"Client"` (required)** | Ordered `actions`: `keyDown`, `keyUp`, `keyPress`, `textInput`, `wait` (`0`–`10000` ms); full Roblox `KeyCode` enum (keyboard, mouse, gamepad, touch); optional `instance_path`. |

### 2.3 Assets, Open Cloud & Place Management (6 Tools)

| Tool | Local Schema | Key Parameters & Verified Limits / Guardrails |
| --- | --- | --- |
| `open_cloud_invoke` | [`open_cloud_invoke.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/open_cloud_invoke.json) | `method` (`GET`/`POST`/`PUT`/`PATCH`/`DELETE`), `endpoint` (path under `https://apis.roblox.com` starting with `/`), `body` (JSON string), `scopes` (string array), `files` (`[{name, path, contentType?}]`, multipart upload). **No API key needed** (Studio manages token via **MCP Permissions**). **File upload limits**: `bmp, fbx, flac, glb, gltf, jpeg, jpg, mov, mp3, mp4, ogg, png, rbxm, rbxmx, tga, wav`, up to **5 files × 20 MB**. **Hard prerequisites** ([MCP Open Cloud Docs](https://create.roblox.com/docs/en-us/studio/mcp-open-cloud)): (1) Place MUST belong to a **published game** (unpublished local `.rbxl` places cannot store MCP permissions); (2) Local files must reside inside a user-approved **Upload Folder** (agent cannot copy/move files into an approved folder to bypass); (3) Unavailable scopes include badges, `universe-datastores.control:*`, `universe-datastores.objects:create`, analytics alerts, and `legacy-*`. |
| `upload_image` | [`upload_image.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/upload_image.json) | `imagePaths` (array of **HTTP/HTTPS URLs**, e.g. `http://localhost/image.png`, Figma URLs). Returns `{url: "rbxassetid://..."}`. **Does not accept local filesystem paths** directly. |
| `search_asset` | [`search_asset.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/search_asset.json) | `scope` (`auto` waterfall `universe → group → user → creator_store`, or explicit), `assetType` (`Model`, `Audio`, `Mesh`, `MeshPart`, `Image`, `Decal`, `Video`, `Package` — inventory defaults to `Model` if omitted!), `query`, `maxResults` (`1`–`20`, default `5`), `priceFilter` (`free`\|`paid`\|`all` — `creator_store` only; **always pass `free` for \$0 constraint**), `verifiedCreatorsOnly`, `audioMinDuration`/`audioMaxDuration`, `facets`, `tags`. Returns `thumbnailUrl`, `creatorId`/`creatorName`, `groups`, and session `context`. Cross-owner inventory inserts require explicit user consent. |
| `insert_asset` | [`insert_asset.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/insert_asset.json) | `assetId` (numeric string), optional `assetName`, `assetType` hint (skips metadata lookup; `Image` and `Decal` both insert as `Decal`), `parentPath` (defaults to `workspace`). |
| `save_place` | [`save_place.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/save_place.json) | Optional `notes` (version history label for cloud places; ignored for local `.rbxl`/`.rbxlx`). Equivalent to `Ctrl+S`; **never publishes**. Returns `Saved`, `NotNeeded`, `NeedsUserAction` (never saved before / dialog required), `Busy` (playtest active), or `Failed`. |
| `http_get` | [`http_get.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/http_get.json) | Fetches `.md` or `llms.txt` strictly under `create.roblox.com/docs` (Engine, Cloud, Perf, Guides) or `github.com/Roblox/libmp`, with optional keyword `query` and `context_lines`. |

### 2.4 Skills, Subagents, Code & Hierarchy Tools (14 Tools)

| Category | Tools & Key Details |
| --- | --- |
| **Roblox Built-In Skills** | [`list_roblox_skills`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/list_roblox_skills.json), [`get_roblox_skill`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/get_roblox_skill.json), [`create_skill`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/create_skill.json), [`edit_skill`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/edit_skill.json). Exposes **13 Roblox-maintained `rbx-*` skills** directly to MCP clients: `rbx-import-asset`, `rbx-open-cloud-usage`, `rbx-permissions`, `rbx-device-simulator-lua`, `rbx-perf-profiling`, `rbx-scene-analysis`, `rbx-network-simulator`, `rbx-debug`, `rbx-unit-test`, `rbx-docs-search`, `rbx-configs-experimentation`, `rbx-instrument-analytics`, `rbx-create-skill` ([Skills Docs](https://create.roblox.com/docs/en-us/assistant/skills)). Custom skills are account-scoped and cannot start with `rbx-`. |
| **Studio Subagent** | [`subagent`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/subagent.json): `subagent_type` options are `explore`, `playtest`, `screen_capture`, `unit_test` (schema description documents `explore` & `playtest`; `assistant/guide.md` documents `screen_capture`). Single-shot text summary, no multi-turn dialogue, no nesting. |
| **Luau Execution** | [`execute_luau`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/execute_luau.json): `datamodel_type` (`Edit`\|`Client`\|`Server`). Runs on Studio's **main thread** — bulk world generation must chunk ~1,000 items with `task.wait()` per chunk and small `.Parent` flushes to avoid freezing Studio or dropping MCP. |
| **Hierarchy Inspection** | [`search_game_tree`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/search_game_tree.json) (`Edit`\|`Client`\|`Server`, default `max_depth: 3`, max `10`, `head_limit: 200`); [`inspect_instance`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/inspect_instance.json) (returns properties, attributes, `uniqueId`, immediate children, recursive descendant count; up to 20 matches). |
| **Script Tools** | [`script_read`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/script_read.json), [`multi_edit`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/multi_edit.json) (`Edit` only — **avoid on Rojo-managed scripts** so disk remains source of truth), [`script_search`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/script_search.json) (cap 10), [`script_grep`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/script_grep.json) (cap 50). |
| **Session & Feedback** | [`list_roblox_studios`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/list_roblox_studios.json), [`submit_feedback`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/submit_feedback.json) (max 4,000 bytes; Studio/MCP issues only). |

---

## 3. Visual Capture Fix: Why Play-Mode `screen_capture` Produced Dark 3D Viewports

### Primary-Source Root Cause Analysis
In `roblox-game` ([`SKILL.md#L66-L70`](file:///C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/skills/roblox-dev-loop/SKILL.md#L66-L70)), calling `screen_capture` during Play mode repeatedly captured 2D `ScreenGui` overlays over a **dark/unlit 3D viewport**. Cross-referencing the MCP tool schemas, engine API docs, and `roblox-game` performance logs identifies three causes:

1. **`screen_capture` is explicitly an Edit-time tool lacking DataModel selection**: Unlike every Play-mode Client tool (`video_capture`, `character_navigation`, `user_mouse_input`, `user_keyboard_input`, `execute_luau`), [`screen_capture.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/screen_capture.json) has **no `datamodel_type` parameter** and literally states: *"Capture current edit-time screen, return the image data. If camera_position and look_at_position are provided, the camera will be temporarily set to the camera_position and look at the look_at_position."* Meanwhile, Roblox's underlying [`StudioCaptureService`](https://create.roblox.com/docs/en-us/reference/engine/classes/StudioCaptureService) documents that screenshot capture is bound to the active DataModel (`CanCaptureScreenshot()` returns `false` when not on the active DataModel). Invoking an Edit-bound screenshot path while Play Solo switches active DataModels to Client/Server produces mismatched or dark 3D viewport frames.
2. **Unfocused Windows 11 Studio viewport throttling & swapchain state**: [`roblox-game/docs/perf/baseline.md`](file:///C:/Users/Ivan/Projects/roblox-game/docs/perf/baseline.md#L37) confirms that during automated MCP runs, the Roblox Studio window is unfocused on Windows 11, forcing Studio's `15 FPS` (`~66.5 ms`) background throttle and adaptive `Quality = Automatic` step-down. Roblox Developer Forum reports additionally note black/blank 3D buffers and omitted runtime `BillboardGui`/`ProximityPrompt` layers during Play-mode MCP captures, especially under unfocused viewports or Vulkan VRAM pressure.
3. **First-person / camera settle timing**: As documented in [`SKILL.md#L68`](file:///C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/skills/roblox-dev-loop/SKILL.md#L68), camera overrides require setting `player.CameraMinZoomDistance = 0.5; player.CameraMaxZoomDistance = 0.5` and yielding `task.wait(0.25)` before sampling.

### Comparison of Visual Verification Methods

| Method | Mode | Target DataModel | Output | Reliability & Role in `roblox-devkit` |
| --- | --- | --- | --- | --- |
| `screen_capture` | **Edit** | Edit (implicit) | Inline image | **Primary Edit-mode tool.** Crisp 3D framing via `camera_position` + `look_at_position` at deterministic inspection stations (maps, lighting, materials, imported meshes, props). |
| `video_capture` | **Play** | **`"Client"` (explicit)** | Local files (`video`, `manifest`, `frame_times`) + warnings | **Primary Play-mode visual tool.** Explicitly binds to `"Client"`. Record short 2–5s clips of gameplay/UI/VFX/rigs, then inspect via Antigravity `read_file` (video) or extract crisp PNG keyframes with local `ffmpeg`. *(Note: Studio was closed during this audit; smoke-test exact video codec/duration cap on first live run.)* |
| `subagent("screen_capture")` | Edit & Play | Managed by Studio Assistant | Text description only | Secondary fallback ([Assistant Guide](https://create.roblox.com/docs/en-us/assistant/guide#screen-capture-subagent) states it captures both Edit and Play modes), but returns text rather than raw pixels. |
| `execute_luau` math invariants | Play (`Client`/`Server`) | Explicit `Client` / `Server` | Structured JSON / assertions | **Mandatory companion.** Verify held-item handle grip distance, `SurfaceGui` facing/up/right dot products vs `CurrentCamera.CFrame`, `ScreenGui.AbsolutePosition`/`AbsoluteSize` clipping, lighting values, and zero console errors. |
| `StudioCaptureService` (Luau API) | Studio Plugin | Active DataModel (`PluginSecurity`) | Async `PNG` / `RGBA8` `buffer` (`UICaptureMode`) | Available in Engine API ([`StudioCaptureService`](https://create.roblox.com/docs/en-us/reference/engine/classes/StudioCaptureService), [`StudioScreenshotCapture`](https://create.roblox.com/docs/en-us/reference/engine/classes/StudioScreenshotCapture)), but requires a custom Studio plugin — unnecessary if `screen_capture` (Edit) + `video_capture` (Client Play) cover both modes. |

### Recommended Verification Protocol for `roblox-devkit`
1. **Edit mode (static 3D, lighting, assets, materials)**: Stop Play mode → run `screen_capture` across named camera bookmarks (e.g., `PerfBenchmarkStation` coordinates) with `camera_position` and `look_at_position`.
2. **Play mode (live HUD, rigs, VFX, animation, gameplay)**: Start Play mode → run batched `execute_luau` (`Server` + `Client`) assertions AND capture a short **`video_capture(datamodel_type: "Client")`** clip (extracting 2–4 keyframes with `ffmpeg` or reading the video directly). Also test `rbx-device-simulator-lua` (via `get_roblox_skill`) for mobile/tablet UI layout checks.
3. **Final sign-off**: Prompt the human user to focus Roblox Studio (clearing the 15 FPS unfocused throttle) for final aesthetic lighting/rig/GPU sign-off.

---

## 4. \$0 Automated Asset Upload & Sync Pipelines

### 4.1 Roblox Open Cloud Assets API v1 & Related Endpoints

All Open Cloud Assets API v1 and Asset Permissions endpoints have **\$0 API request cost** (free API keys at [Creator Dashboard Credentials](https://create.roblox.com/dashboard/credentials) or Studio MCP managed auth). Exact limits verified from [Cloud Features: Assets](https://create.roblox.com/docs/cloud/reference/features/assets.md), [Usage Guide for Assets](https://create.roblox.com/docs/en-us/cloud/guides/usage-assets), [Audio Assets](https://create.roblox.com/docs/en-us/audio/assets), [Video Frames](https://create.roblox.com/docs/en-us/ui/video-frames), and [Asset Permissions API](https://create.roblox.com/docs/en-us/cloud/api/asset-permissions):

| Endpoint | Scopes | Published Rate Limit | Key Purpose & Notes |
| --- | --- | --- | --- |
| `POST /assets/v1/assets` | `asset:write` | **120 / min** (`perApiKeyOwner` & `perOauth2Authorization`) | Multipart upload (`request` JSON + `fileContent`, max **20 MB**). Returns async `operationId`. |
| `GET /assets/v1/operations/{operationId}` | `asset:read` | **300 / min** | Poll until `done: true` to obtain `response.assetId` and `moderationResult.moderationState`. |
| `GET /assets/v1/assets/{assetId}` | `asset:read` | **600 / min** | Inspect asset metadata/version. |
| `PATCH /assets/v1/assets/{assetId}` | `asset:write` | **120 / min** | Update metadata (all types) or **content (currently `.fbx` only)** — creates a new version. |
| `POST /assets/v1/assets/{assetId}:archive` / `:restore` | `asset:write` | **100 / min** | Archive/restore assets via API key (`rbxcloud` supports this; MCP Open Cloud docs warn Open Cloud cannot permanently delete). |
| `PATCH /asset-permissions-api/v1/assets/permissions` | `asset-permissions:write` | **100 / min** | Batch-grant `Use` (or `Edit` on Models) to `Universe`, `User`, `Group`, or `All` (`OpenUse`), with optional `grantToDependencies: true`. |
| `GET /cloud/v2/users/{user_id}/asset-quotas` | `asset:read` | **60 / min** | Returns live `{quotaType, assetType, usage, capacity, period, usageResetTime}` — eliminates guesswork on monthly upload caps! |
| `POST /cloud/v2/universes/{universe_id}:generateSpeechAsset` | `universe:write`, `asset:read`, `asset:write` | **4 / sec** | **[BETA] Free English TTS asset generator** returning an `/assets/v1/operations/...` job for spoken audio assets (`voiceId`, `pitch`, `speed`). |

#### Supported Asset Types, Quotas, Fees & \$0 Eligibility

| Asset Type | Supported Formats | Size / Spec Limits | Cost & Monthly Quota | \$0 Devkit Verdict & Gotchas |
| --- | --- | --- | --- | --- |
| **Image** (use `Image`, **not** `Decal`) | `.png`, `.jpeg`, `.bmp`, `.tga` | `< 8000×8000` px, `≤ 20 MB` | **\$0** (rate-limited at 120/min) | **Use `assetType: "Image"`** so the returned ID works directly in `SurfaceAppearance` PBR maps, `ImageLabel.Image`, and `Decal.ColorMapContent`. Uploading as `Decal` creates a separate hidden Image ID that scripts cannot use directly ([Usage Guide for Assets](https://create.roblox.com/docs/en-us/cloud/guides/usage-assets)). Cannot update content in place. |
| **Audio** | `.mp3`, `.ogg`, `.wav`, `.flac` | `≤ 7 min`, `≤ 48 kHz`, mono/2.0/3.0/5.1, `≤ 20 MB` | **\$0** within 30-day quota *(official doc discrepancy — see below)* | **Doc discrepancy**: [`usage-assets.md`](https://create.roblox.com/docs/en-us/cloud/guides/usage-assets) says **100/mo ID-verified, 10/mo unverified**, whereas [`audio/assets.md`](https://create.roblox.com/docs/en-us/audio/assets) says **2,000/30 days ID-verified, 100/30 days unverified**. Query `GET /cloud/v2/users/{user_id}/asset-quotas` to verify live account quota. Private by default; cannot update content. |
| **Model** (3D meshes & Roblox models) | `.fbx`, `.gltf`, `.glb`, `.rbxm`, `.rbxmx` | `≤ 20 MB` | **\$0** | Imports `.fbx`/`.glb`/`.gltf` as a `Model` (Package) containing `MeshPart`(s). Raw `Mesh` (`model/x-file-mesh-data`) is restricted to Asset Delivery re-uploads only — **always upload Blender exports as `Model`**. No 3D Importer dialog flags via API; normalize scale/orientation in Blender or post-fix with `rbx-import-asset`. Only `.fbx` supports `PATCH` content updates. |
| **Animation** | `.rbxm`, `.rbxmx` | `≤ 20 MB` | **\$0** | Must contain `KeyframeSequence` or `CurveAnimation`. Roblox warns `.rbxm`/`.rbxmx` edited outside Studio may fail. |
| **Video** | `.mp4`, `.mov` | `≤ 5 min`, `≤ 4096×2160`, `≤ 3.75 GB` (multipart) | **2,000 Robux per upload** (max 20/day, 13+ ID-verified) | **BANNED under \$0 constraint** ([Video Frames](https://create.roblox.com/docs/en-us/ui/video-frames)). |

#### Asset Privacy Constraints ([Asset Privacy Docs](https://create.roblox.com/docs/en-us/projects/assets/privacy))
- Opt-in **Asset Privacy** applies **only** to newly created **Images, Decals, and Meshes** (defaulting to `Open Use` unless opted in to `Restricted` on Creator Dashboard). It does **not** affect Audio (always private by default), Models, MeshParts, Animations, or Packages.
- **Your own assets are always usable in your own published games** regardless of privacy setting.
- **Irreversible rules**: Setting an asset to `Open Use` is permanent; granting a game permission to a restricted asset is permanent.
- If an asset is uploaded under a personal account while testing in a group game (or vice versa), call `PATCH /asset-permissions-api/v1/assets/permissions` (`subjectType: "Universe"`, `action: "Use"`, `grantToDependencies: true`) to automate access grants without manual Dashboard clicks.

### 4.2 Open Cloud Luau Execution API v2 (Headless Cloud Execution)

Verified from [Cloud Features: Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md):
- **Cost**: **\$0** (free standard Open Cloud access via API key or OAuth 2.0, scope `universe.place.luau-execution-session:write` / `:read`).
- **Hard limits**:
  - **5 task creations / minute** per API key owner (`POST .../luau-execution-session-tasks` and `POST .../binary-inputs`).
  - **10 concurrent incomplete tasks per place** (11th returns HTTP `429`).
  - **5 minutes** max task timeout; **4 MB** max script size; **4 MB** max JSON-serialized return value; **450 KB** max retained logs (task + logs retained **24 hours**).
  - **Binary I/O**: `100 MiB` binary input, `256 MiB` binary output (presigned URIs valid **15 minutes**).
  - Polling limits: `GET task` **200/min**; `GET logs` **45/min**.
- **Engine restrictions**: **Physics does not run**, existing `Script`/`LocalScript` instances do **not** auto-run, DataModel changes are ephemeral unless explicitly persisted with `AssetService:SavePlaceAsync`, and `DataStoreService` hits live production data unless mocked.
- **Verdict for `roblox-devkit`**: Not a replacement for local Lune unit tests or Studio MCP Play mode during a 1-Week MVP, because it requires a published place version and lacks physics/client rendering. Useful optionally for headless CI/CD smoke tests or batch place mutations.

### 4.3 CLI Asset-Sync & Upload Tool Comparison

All primary source repositories were inspected directly (`README.md` + Rust source code):

| Tool | Repo & Maintenance Status | Auth | Supported Types | Image Upload Type | Local Studio Preview (Zero-Upload) | Codegen & Lockfile | Verdict for `roblox-devkit` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Asphalt** | [`jackTabsCode/asphalt`](https://github.com/jackTabsCode/asphalt) — **v2.0.2** (`2026-07-07`, MIT, active, `rokit add jacktabscode/asphalt`) | Open Cloud API Key (`ASPHALT_API_KEY`, `asset:read`+`write`) | Images (`.png`, `.jpg`, `.bmp`, `.tga`, **`.svg`→PNG**), Audio (`.mp3`, `.ogg`, `.wav`, `.flac`), Models (`.fbx`, `.glb`, `.gltf`, `.rbxm`, `.rbxmx`), Animations (`.rbxm`/`.rbxmx`), Video | **`Image`** (`src/asset.rs#L133` — direct texture ID!) | **Yes!** `asphalt sync studio` writes `rbxasset://.asphalt-<project>/...` into Studio `content` folder (Images & Audio; skips un-uploaded Models/Animations) | **Yes** — `asphalt.lock.toml` hash dedup + Luau/TS codegen (`flat`/`nested`, optional `Content` type) + `x-ratelimit-reset` 429 retry | **PRIMARY CHOICE** for UI, SVGs, PBR textures, and Audio. Configure separate `[inputs.pbr]` with `bleed = false` so Normal/Roughness/Metalness maps aren't alpha-bled or re-encoded ([`src/asset.rs#L104-L111`](https://github.com/jackTabsCode/asphalt/blob/main/src/asset.rs)). |
| **Studio MCP `open_cloud_invoke`** | Built into `StudioMCP.exe` ([MCP Open Cloud Docs](https://create.roblox.com/docs/en-us/studio/mcp-open-cloud)) | **Managed by Studio** (zero API keys; requires published game + approved Upload Folder) | Any Assets API v1 type (`.fbx`, `.glb`, `.gltf`, images, audio, `.rbxm`/`.rbxmx`), up to 5 × 20 MB | Caller-specified (`Image`, `Model`, `Audio`, etc.) | No | No lockfile/codegen; pairs natively with `rbx-import-asset` skill (triangle check → upload → moderation poll → insert → auto-fix scale/orientation/grounding) | **PRIMARY CHOICE for 3D `.glb`/`.fbx` meshes** from Blender and ad-hoc Open Cloud calls (e.g. `asset-permissions`, `asset-quotas`, `generateSpeechAsset`). |
| **Tarmac** | [`Roblox/tarmac`](https://github.com/Roblox/tarmac) — **v0.8.2** (`2025-01-31`, MIT, minimal maintenance; only 1 release since 2020) | Legacy `.ROBLOSECURITY` cookie (default) OR Open Cloud API Key (`src/roblox_web_api.rs`) | **Images only** (PNG/TGA + `packos` spritesheet packing) | `Image` | No (removed `content-folder` target in v0.5.0) | Lua codegen + `tarmac-manifest.toml` | **Do not adopt.** Superseded by Asphalt (no audio, no SVG, no 3D models, no `studio` local-sync mode). Only niche advantage is automatic spritesheet packing. |
| **`rbxcloud`** | [`Sleitnick/rbxcloud`](https://github.com/Sleitnick/rbxcloud) — **v0.17.0** (`2025-03-23`, MIT, `aftman`/`rokit` or release binary) | Open Cloud API Key (`RBXCLOUD_API_KEY`) | Audio (`.mp3`/`.ogg`/`.flac`/`.wav`), **Decals** (`.png`/`.jpg`/`.bmp`/`.tga`), **`.fbx` only** (`src/rbx/v1/assets.rs#L162-L202`) | **`Decal`** (NOT `Image` — broken for direct script texture IDs!) | No | None (single-file CLI only); supports `assets archive`/`restore`/`update` and `luau execute` | **Optional secondary CLI only** (for CI/CD place publishing, asset archiving, or Luau Execution v2). Do **not** use for image/PBR/glTF asset sync. |
| **Studio MCP `upload_image`** | Built into `StudioMCP.exe` ([`upload_image.json`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/upload_image.json)) | Studio session | Images via **HTTP/HTTPS URLs only** | Image (`rbxassetid://`) | No | None | **Skip** for local disk pipelines (requires spinning up an HTTP server; inferior to Asphalt and `open_cloud_invoke`). |

### 4.4 Recommended Hybrid \$0 Asset Pipeline for `roblox-devkit`

1. **Day-0 Experience Setup (30 seconds, \$0)**: Save and publish the Starter Kit once as a **Private** Roblox Experience so Studio MCP **MCP Permissions** unlock (`asset:read`, `asset:write`, `asset-permissions:write`) and approve the repo's `assets/exports/` directory as an Upload Folder. Also create one free creator-scoped Open Cloud API key (`ASPHALT_API_KEY`, scopes `asset:read`, `asset:write`) stored in Windows user env vars (never committed).
2. **2D UI, SVGs, PBR Texture Maps & Audio → Asphalt**:
   - Rapid local iteration: `asphalt sync studio` (instant `rbxasset://` preview inside Studio; **0 uploads, 0 moderation wait, 0 audio quota spent**).
   - Shared/Playable milestone: `asphalt sync cloud` (uploads only changed hashes, updates `asphalt.lock.toml`, regenerates typed Luau asset map synced by Rojo).
   - Split `asphalt.toml` inputs into `[inputs.ui]` (`bleed = true`), `[inputs.pbr]` (`bleed = false` to preserve linear Normal/Roughness/Metalness channels), and `[inputs.audio]`.
3. **3D Meshes (Blender `.glb`/`.fbx`) → `open_cloud_invoke` + `rbx-import-asset`**:
   - Export clean `.glb`/`.fbx` (`≤ 20 MB`, ≤ triangle budget, 1 stud = 0.28 m or normalized scale) into approved `assets/exports/`.
   - Load Studio's `rbx-import-asset` skill (`get_roblox_skill`), upload via `open_cloud_invoke(POST /assets/v1/assets)`, poll operation, `insert_asset`, and auto-verify scale/orientation/materials/anchoring.
4. **Rapid \$0 Hero/Graybox Props, Materials & Rigs → Studio Built-In AI Generators**:
   - `generate_material` for seamless tiling surfaces (`MaterialVariant`), `generate_mesh` (`maxTriangles` tuned to mobile budget) + `generate_texture(model: "Quality")` for 4K PBR props, `generate_procedural_model` for parametric kitbashing (50/24h quota), `generate_avatar` / `auto_setup_avatar(setup_type: "Development")` + `generate_animation` for NPCs.

---

## 5. Newly Surfaced Fog & Risks for Downstream Tickets

- **Live smoke-test required for `video_capture` & `subagent("screen_capture")`**: Roblox Studio was closed during this research pass (`list_roblox_studios` returned `[]`). On the first live Studio verification pass, confirm `video_capture(datamodel_type: "Client")` output format (MP4/WebM), duration limit, and whether Windows 11 unfocused Studio windows still render 3D geometry properly inside `video_capture`.
- **Roblox built-in `rbx-*` skills overlap with Devkit Plugin skills**: Studio already provides `rbx-device-simulator-lua`, `rbx-perf-profiling`, `rbx-scene-analysis`, `rbx-network-simulator`, `rbx-debug`, and `rbx-import-asset`. The Devkit Plugin architecture (Tickets 02/04) should invoke these live skills via `get_roblox_skill` rather than duplicating stale copies.
- **Roblox Script Sync beta vs Rojo**: Official Roblox docs ([Build with a coding harness](https://create.roblox.com/docs/en-us/ai/coding-harness)) now promote Studio's built-in **Script Sync** beta, though note it only syncs selected script services and explicitly cannot reach `StarterGui` or `StarterPack` (where MCP or Rojo is still needed) — worth factoring into Ticket 02's Toolchain comparison.
- **Account ID-verification check**: Unverified accounts face tight monthly audio upload caps (10–100/month depending on which official doc applies). Checking `GET /cloud/v2/users/{user_id}/asset-quotas` during Day-0 onboarding prevents mid-week audio pipeline blocks.

---

## Primary Sources Cited

- **Local MCP Tool Schemas & Configs**:
  - [`C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/) (all 39 `.json` schemas + `instructions.md`)
  - [`C:/Users/Ivan/.gemini/antigravity/mcp/roblox-dev_studio/`](file:///C:/Users/Ivan/.gemini/antigravity/mcp/roblox-dev_studio/) (SHA-256 verified duplicate)
  - [`C:/Users/Ivan/.gemini/config/mcp_config.json`](file:///C:/Users/Ivan/.gemini/config/mcp_config.json)
  - [`C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/mcp_config.json`](file:///C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/mcp_config.json)
  - [`C:/Users/Ivan/AppData/Local/Roblox/mcp.bat`](file:///C:/Users/Ivan/AppData/Local/Roblox/mcp.bat)
  - [`C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/skills/roblox-dev-loop/SKILL.md`](file:///C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/skills/roblox-dev-loop/SKILL.md#L66-L71)
  - [`C:/Users/Ivan/Projects/roblox-game/docs/perf/baseline.md`](file:///C:/Users/Ivan/Projects/roblox-game/docs/perf/baseline.md#L37)
- **Official Roblox Creator Documentation (verified 2026-11-26, docs `last_updated: 2026-11-24`)**:
  - [Connect to the Roblox Studio MCP server](https://create.roblox.com/docs/en-us/studio/mcp)
  - [Use Open Cloud with the Studio MCP server](https://create.roblox.com/docs/en-us/studio/mcp-open-cloud)
  - [Assistant for Studio](https://create.roblox.com/docs/en-us/assistant/guide)
  - [Assistant Skills](https://create.roblox.com/docs/en-us/assistant/skills)
  - [AI on Roblox](https://create.roblox.com/docs/en-us/ai/accelerated-workflows)
  - [Build with a coding harness](https://create.roblox.com/docs/en-us/ai/coding-harness)
  - [Procedural models](https://create.roblox.com/docs/en-us/parts/procedural-models)
  - [Model generation](https://create.roblox.com/docs/en-us/parts/model-generation)
  - [Material Generator](https://create.roblox.com/docs/en-us/studio/material-generator)
  - [Texture Generator](https://create.roblox.com/docs/en-us/studio/texture-generator)
  - [Avatar Auto-Setup](https://create.roblox.com/docs/en-us/avatar-setup/auto-setup)
  - [StudioCaptureService](https://create.roblox.com/docs/en-us/reference/engine/classes/StudioCaptureService) & [StudioScreenshotCapture](https://create.roblox.com/docs/en-us/reference/engine/classes/StudioScreenshotCapture)
  - [Usage guide for assets](https://create.roblox.com/docs/en-us/cloud/guides/usage-assets)
  - [Open Cloud Features: Assets](https://create.roblox.com/docs/cloud/reference/features/assets.md)
  - [Open Cloud Features: Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
  - [Asset permissions API](https://create.roblox.com/docs/en-us/cloud/api/asset-permissions)
  - [Open Cloud Rate limits](https://create.roblox.com/docs/en-us/cloud/reference/rate-limits)
  - [Asset privacy](https://create.roblox.com/docs/en-us/projects/assets/privacy)
  - [Audio assets](https://create.roblox.com/docs/en-us/audio/assets)
  - [Video frames](https://create.roblox.com/docs/en-us/ui/video-frames)
- **First-Party Open-Source Tool Repositories**:
  - [`jackTabsCode/asphalt`](https://github.com/jackTabsCode/asphalt) (`v2.0.2`, `README.md`, `src/asset.rs`, `src/web_api.rs`, `src/sync/backend/cloud.rs`, `src/sync/backend/studio.rs`)
  - [`Roblox/tarmac`](https://github.com/Roblox/tarmac) (`v0.8.2`, `README.md`, `CHANGELOG.md`, `src/roblox_web_api.rs`, `src/commands/sync.rs`)
  - [`Sleitnick/rbxcloud`](https://github.com/Sleitnick/rbxcloud) (`v0.17.0`, `README.md`, `docs/cli/cli-assets.md`, `docs/cli/cli-luau-execution.md`, `src/rbx/v1/assets.rs`)
  - [`Roblox/studio-rust-mcp-server`](https://github.com/Roblox/studio-rust-mcp-server) (archived 2026-04-03)
