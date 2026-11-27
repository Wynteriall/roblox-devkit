# Roblox Devkit — Environment Architecture Spec & Setup Plan

> **Status**: Finalized (**Lean Core First** scope; all Phase 1 empirical findings folded in from [phase1-verification-log.md](../phase1-verification-log.md)).  
> **Vocabulary**: All bolded domain terms follow [GLOSSARY.md](../../GLOSSARY.md).  
> **Standing Constraints**: Roblox only · Strictly **\$0** budget · Agent-first, human-sign-off · Windows 11 (PowerShell 5.1) · Optimized to ship a polished **1-Week MVP** · Strictly scoped to Roblox tools, **Connectors**, skills, rules, hooks, subagents, and the **Starter Kit** (decoupled from external planning frameworks).

---

## 0. Lean Kit & Graduation Rule (Mandatory Scope Discipline)

Apply the **Roblox Reuse Ladder** to `roblox-devkit` itself: **only install or build kits, tools, skills, subagents, hooks, packages, and `Devkit/` modules once a real 1-Week MVP actually needs them.**

- **Build now (Phases 2–3 — Lean Core)**: Minimal **Devkit Plugin** (`mcp_config.json`, always-on `rules/AGENTS.md`, `safety-gate` hook, 3 core skills, 1 disk-only subagent, `validate-plugin.mjs`) + minimal **Starter Kit** (core configs, `verify.ps1`, `sync-packages.ps1`, `build-release.ps1`, `new-mvp.ps1`, `StudioBridge`, `PerfMonitor`/`PerfBudget`/`PerfUtil`/`WorldAuditCore`, `PerfService`/`PerfController`, `DataService`, `Theme`, `UiStoryMounter`, `CODING_STANDARDS.md`, and `init.server`/`init.client`).
- **Graduate later (from shipped games)**: Lighting, VFX, Audio, Animation, and World-Helper modules/skills/subagents/Python utilities live in the **Graduation Backlog (§6)** and are pulled into `roblox-devkit` *only after* a real game uses and validates them.
- **Workstation installer enforcement**: `scripts/setup-workstation.ps1` installs **Core Toolchain** by default (Rokit tools + Blender LTS + pinned `blender-mcp` addon) and gates extra pillar kits behind explicit opt-in switches (`-WithPbrTools`, `-WithAudioTools`, `-WithAnimAddons`, `-All`).

---

## 1. Repository & 4-Layer Architecture

`C:/Users/Ivan/Projects/roblox-devkit` is the single-source monorepo organizing all four architectural layers:

```text
C:/Users/Ivan/Projects/roblox-devkit/
├── .gitattributes                        # LF default; CRLF for *.ps1
├── GLOSSARY.md                           # Canonical domain vocabulary
├── AGENTS.md                             # Repo-level authoring constraints & spec pointers
├── docs/
│   ├── architecture/
│   │   └── environment-spec.md           # This specification (sole source of truth)
│   ├── phase1-verification-log.md        # Historical Phase 1 empirical evidence log
│   ├── adr/                              # ADRs 0001–0007
│   └── research/                         # Primary-source reports 01–07
├── plugins/
│   └── roblox-devkit/                    # Layer 3: Lean Core Devkit Plugin (sole owner of Roblox Connectors)
├── starter-kit/                          # Layer 4: Lean Core Day-0 Starter Kit cloned for every new 1-Week MVP
└── scripts/
    ├── check-repo.ps1                    # Automated repo guardrail (BOM, JSON, PS1 AST, __STUDIO_DEV__, pinning)
    ├── setup-workstation.ps1             # Layer 2: Idempotent $0 Windows 11 Core installer (+ opt-in pillar kits)
    ├── setup-human-wizard.ps1            # PowerShell 5.1 guided wizard for human-only credentials & Studio steps
    ├── new-mvp.ps1                       # Clones starter-kit/, links .agents/plugins.json, injects creator ID, verifies
    └── validate-plugin.mjs               # Offline schema/frontmatter validator for plugins/roblox-devkit
```

**Distribution & Cutover Rules**:
- **Single-source linking**: Every new **1-Week MVP** created via `scripts/new-mvp.ps1` links `plugins/roblox-devkit` through `.agents/plugins.json` using an explicit absolute path (`C:/Users/Ivan/Projects/roblox-devkit/plugins` with `"include_only": ["roblox-devkit"]`), because Antigravity does not expand `~` in manifests.
- **Legacy repo untouched**: `C:/Users/Ivan/Projects/roblox-game` stays untouched on its own `.agents/plugins/roblox-dev` plugin (`roblox-dev_studio`), requiring zero migration churn.

---

## 2. Layer 1 — Connectors Manifest

See [ADR 0007](../adr/0007-plugin-owned-connectors-and-decoupled-devkit-plugin.md) and [Research 01](../research/01-roblox-studio-mcp-and-open-cloud-capabilities.md) / [Research 07](../research/07-antigravity-customizations-and-ecosystem-plugins.md).

### 2.1 Plugin-Owned Connectors (`plugins/roblox-devkit/mcp_config.json`)

After Phase 2 authors `plugins/roblox-devkit/mcp_config.json`, run Stage 5 of `scripts/setup-human-wizard.ps1` to remove global `Roblox_Studio` from `C:/Users/Ivan/.gemini/config/mcp_config.json` so the **Devkit Plugin** is the sole version-controlled owner of Roblox-specific **Connectors**:

| Runtime Name | Server Key | Launch Command | Tuning & Guardrails |
| --- | --- | --- | --- |
| `roblox-devkit_studio` | `studio` | `cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"` | `"tools": { "<name>": { "eager": true } }` **only** on `execute_luau`, `get_studio_state`, `start_stop_play`, `get_console_output`; all remaining tools lazy-loaded; `"disabledTools": ["submit_feedback"]`; `"timeoutSeconds": 600`. |
| `roblox-devkit_blender` | `blender` | `uvx mcp-for-blender==2.3.3` (`env: { "DISABLE_TELEMETRY": "true" }`) | Connects to `ahujasid/blender-mcp` addon (pinned commit `7f31a4623caf`) on `localhost:9876` for interactive hero-prop look-dev, live viewport checks, and Poly Haven browsing. Paid third-party AI generators inside Blender MCP (Hyper3D, Meshy, Sketchfab paid, etc.) are banned. `"timeoutSeconds": 600`. |

### 2.2 Global Ecosystem Plugins & Open Cloud Bridges

| Connector / Plugin | Scope | Status | Purpose & \$0 Guardrail |
| --- | --- | --- | --- |
| **`context7`** | Global plugin | **Keep Enabled** | \$0 free tier (1,000 calls/mo, hard 429 block). Verified live coverage for `Vide`, `Charm`, `Blink`, `ProfileStore`, `Lune`, `Rojo`, `luau-lsp`, `Jecs`. Pin exact library IDs inside Devkit Plugin `references/`. |
| **`swarm`** | Built-in | **Keep Enabled** | \$0 on all plans; usable for parallel disk-only tracks while serializing live Studio access. |
| **`mobbin` / `gemini-api`** | Global plugins | **Disabled** | Verified disabled in `config.json` (`mobbin`: paid-only; `gemini-api`: paid media models + billing hazard). |
| **`canva` / `chrome-devtools-plugin` / Google Workspace / `firebase`** | Global plugins | **Keep Disabled** | Paid transparent PNGs or irrelevant to native Roblox Studio development. |
| **Roblox Open Cloud APIs** | Studio MCP `open_cloud_invoke` + `Asphalt` CLI | **Active (\$0)** | `open_cloud_invoke` (Studio-managed auth; requires Day-0 published Private Experience + approved `assets/exports/` Upload Folder) for `.glb`/`.fbx` meshes, `asset-permissions`, `asset-quotas`, `generateSpeechAsset`, and optional Luau Execution soak tests. `Asphalt` (`ASPHALT_API_KEY` Windows User env var) for images, PBR, VFX, audio, and `.rbxm`/`.rbxmx` animations. **Hard ban** on `.mp4`/`.mov` Video uploads (2,000 Robux each). |

---

## 3. Layer 2 — Toolchain Install Manifest (Windows 11)

### 3.1 Workstation Audit & PATH Hygiene (Verified in Phase 1)

- **Verified installed**: `node` (`v26.7.0`), `python` (`3.11`), `uv`/`uvx`, `ffmpeg`, `git`, `winget`, Blender `4.5.10 LTS`, and all 10 pinned Rokit tools under `C:\Users\Ivan\.rokit\bin\`.
- **PATH hygiene**: Stale `C:\Users\Ivan\.local\bin\{rojo,lune}.exe` unshadowed; User PATH puts `~/.rokit/bin` ahead of `~/.local/bin`; session refresh preserves Windows Machine-before-User order (`$machinePath;$newUserPath`).

### 3.2 Pinned Rokit CLI Manifest (`rokit.toml`)

```toml
[tools]
rojo = "rojo-rbx/rojo@7.7.1"
lune = "lune-org/lune@0.11.1"
selene = "Kampfkarren/selene@0.32.0"
stylua = "JohnnyMorganz/StyLua@2.6.0"
luau-lsp = "JohnnyMorganz/luau-lsp@1.70.1"
wally = "UpliftGames/wally@0.3.2"
wally-package-types = "JohnnyMorganz/wally-package-types@1.7.0"
blink = "1Axen/blink@0.18.9"
darklua = "seaofvoices/darklua@0.19.0"
asphalt = "jackTabsCode/asphalt@2.0.2"
```

### 3.3 Automated Desktop/CLI Installs (`scripts/setup-workstation.ps1`)

Downloads use atomic `.tmp` staging + **SHA-256 verification**. Core installs run by default; optional pillar kits install only when requested via switches (enforcing the Lean Kit Rule):

| Tool | Scope / Switch | License / Cost | Role | Pinned Source |
| --- | --- | --- | --- | --- |
| **Pinned Rokit CLIs (10)** | **Core (default)** | MIT / MPL-2.0 / \$0 | Build, lint, format, typecheck, network IDL, release strip, asset sync | `~/.rokit/rokit.toml` (§3.2) |
| **Blender LTS 4.5** | **Core (default)** | GPL-3.0 / \$0 | Headless `bpy` **Modular Kits**, `.glb`/`.fbx` export, Cycles VFX, live look-dev | `winget` (`BlenderFoundation.Blender.LTS.4.5`) |
| **`ahujasid/blender-mcp` Addon** | **Core (default)** | MIT / \$0 | Live Blender↔Antigravity TCP socket (`localhost:9876`) paired with `uvx mcp-for-blender==2.3.3` | Pinned commit `7f31a4623caf` + SHA-256 |
| **FFmpeg & Node.js & `uv`** | **Core (verified)** | Open Source / \$0 | Hook runner (`node`), PEP 723 Python scripts (`uv run`), `video_capture` keyframes (`ffmpeg`) | Verified on PATH |
| **Material Maker `1.8`** | **Opt-in (`-WithPbrTools`)** | MIT / \$0 | Headless `.ptex` procedural PBR & heightmaps *(Windows CLI requires forward-slash `-o` paths + `.exr`→PNG)* | Portable release + SHA-256 |
| **`rfxgen 5.0` CLI** | **Opt-in (`-WithAudioTools`)** | zlib / \$0 | Deterministic procedural retro/impact/UI SFX | Portable `.exe` + SHA-256 |
| **Rokoko `v1-4-4` & RBXMonkey `3.1.3`** | **Opt-in (`-WithAnimAddons`)** | LGPL-3.0 / GPL-3.0 / \$0 | Offline Blender bone retargeting & Studio rig sync *(exclude `Roblox/roblox-blender-plugin`; ignore Rokoko's harmless Blender 4.5 `LZ4`/`boto3` headless stderr)* | Pinned tag/release + SHA-256 |

### 3.4 Human-Only Setup Wizard (`scripts/setup-human-wizard.ps1`)

Native **Windows PowerShell 5.1** interactive wizard covering steps requiring GUI clicks or credentials:
1. Install free Roblox Studio plugins: **UI Labs v1.6.1** (`14293316215`, MIT) and (when doing Blender rig work) **RBXMonkey Studio Plugin** (`16708835782`).
2. Create a creator-scoped free Roblox Open Cloud API key (`asset:read`, `asset:write`), restricted to **your current IP address** with an expiration date, store it **only** in the Windows User env var `ASPHALT_API_KEY` (never written to plaintext `.env`), and verify quota via `GET /cloud/v2/users/{user_id}/asset-quotas`.
3. Confirm `mobbin` and `gemini-api` are disabled in Antigravity Plugin Manager while `context7` and `swarm` remain enabled.
4. Per new **1-Week MVP** (30 seconds on Day 0): publish the initial place as a **Private Experience** (unlocking MCP Permissions & cloud `save_place`) and approve `<mvp>/assets/exports` as an MCP Upload Folder.
5. **Phase 2 Cutover (Stage 5)**: Once `plugins/roblox-devkit/mcp_config.json` exists and loads cleanly, remove global `Roblox_Studio` from `~/.gemini/config/mcp_config.json`.

---

## 4. Layer 3 — Lean Core Devkit Plugin (`plugins/roblox-devkit/`)

### 4.1 Lean Core Directory Layout (Phase 2 Scope)

```text
plugins/roblox-devkit/
├── plugin.json                        # Unique name: "roblox-devkit"
├── README.md                          # Human-facing setup & troubleshooting
├── mcp_config.json                    # Sole owner of `studio` + `blender` Connectors (§2.1)
├── hooks.json                         # MUST sit at plugin root (contains safety-gate only)
├── rules/
│   └── AGENTS.md                      # Always-on invariants (<30 lines, positive phrasing)
├── skills/
│   ├── roblox-dev-loop/               # SKILL.md (<100 lines) + references/ (Luau, Wally, Blink, Vide, StudioBridge)
│   ├── roblox-world-build/            # SKILL.md (<100 lines) + references/ (Blender .glb/.fbx, Asset Sanitizer, Layout Specs, PBR)
│   └── roblox-perf-qa/                # SKILL.md (<100 lines) + references/ (4-tier QA, WorldAuditCore, dual EditQualityLevel, Client video_capture)
├── agents/
│   └── luau-implementer.md            # Disk-only Luau/Lune worker (explicit verified tools:, inheritMcp: false)
└── scripts/
    └── hooks/
        └── safety-gate.mjs            # PreToolUse safety guardrail
```

*(Extra skills, glob rules, subagents, and PostToolUse/Stop hooks are intentionally deferred to §6 Graduation Backlog until a real game justifies their load.)*

### 4.2 Context Budget & Rule Partitioning

- **Mechanical checks belong in tools, not prose**: `--!strict`, `stylua`, `selene`, UTF-8 BOM bans, `PerfMonitor` loop coverage, `Workspace` in `default.project.json`, `.rbxl` size caps, and `if __STUDIO_DEV__ ~= false` are enforced deterministically by `scripts/verify.ps1`, `safety-gate.mjs`, and `scripts/check-repo.ps1`.
- **`rules/AGENTS.md` (always-on, `<30` lines, positive-phrased)**: Contains only 4 universal invariants:
  1. **Rojo-vs-Studio ownership**: Edit all Rojo-managed Luau code on disk under `src/`; use live Studio MCP `execute_luau` for `Workspace`, `Lighting`, and `Terrain` rebuilt from Git **Layout Specs**.
  2. **Studio singleton serialization**: Run disk-only Luau edits (`luau-implementer`, `workspace: "branch"`) in parallel when helpful; execute live Studio MCP mutations (`execute_luau`, `start_stop_play`, `save_place`) and GUI Blender MCP calls strictly one at a time.
  3. **Verify-before-report**: Run `scripts/verify.ps1` after code edits and batched `execute_luau` + `get_console_output` (`0` errors) on playtestable changes.
  4. **Strictly \$0, lean kits, & external-action gate**: Use only \$0 tools/assets, install/build only kits needed by the active MVP, and ask the user before cloud publishes or `.mp4`/`.mov` video uploads.
- **Judgement-call review standards (`starter-kit/CODING_STANDARDS.md`)**: Loaded **only** during `/code-review` (0 tokens during implementation). Houses the **Roblox Reuse Ladder** ((1) needed for the **1-Week MVP**? → (2) already in `src/shared/Devkit/` or `src/shared/`? → (3) native Roblox Service/Instance/Constraint/Layout? → (4) installed `wally.toml` package? → (5) minimal, readable, allocation-safe `--!strict` Luau) and clean module/UI seam criteria.

### 4.3 Lean Core Skills & Built-In `rbx-*` Delegation

All 3 model-invoked skills stay `<100` lines (pushing presets, pinned Context7 IDs, and Phase 1 verified specs into `references/`) and delegate Studio-native procedures via `get_roblox_skill`:

| Skill | Local Toolchain & Starter Kit Scope | Delegates to Studio `rbx-*` |
| --- | --- | --- |
| `roblox-dev-loop` | `--!strict` Luau, `Wally`/`sync-packages.ps1`, `Blink 0.18.9`, `Vide 0.4.1` + `vide-charm` + `Theme.luau` + `UiStoryMounter`, `Frktest 0.0.4` Lune unit tests, `StudioBridge`, `__STUDIO_DEV__ ~= false and RunService:IsStudio()`, batched playtests, pinned Context7 IDs | `rbx-debug`, `rbx-unit-test`, `rbx-docs-search`, `rbx-device-simulator-lua` |
| `roblox-world-build` | Headless `bpy` **Modular Kits** (`1 unit = 1 stud`, `.glb` `export_yup=True`, `.fbx` `axis_forward='-Z'`, `global_scale=0.01`, `bake_space_transform=False`), `roblox-devkit_blender` look-dev, invisible `Part` collision proxies, post-import **Asset Sanitizer**, **Layout Specs**, 3-layer terrain, AmbientCG/Poly Haven PBR + Material Maker Windows forward-slash & `.exr`→PNG note, `open_cloud_invoke` + `Asphalt` (`bleed=false` PBR / `bleed=true` UI) | `rbx-import-asset`, `rbx-scene-analysis`, `rbx-open-cloud-usage`, `rbx-permissions` |
| `roblox-perf-qa` | 4-tier QA gates, `WorldAuditCore.luau` (Lune + Studio Edit), `audit_hotloops.luau`, High PC + Low PC/Mobile `PerfBudget`, `PerfController` (`WindowFocused`/`WindowFocusReleased` events + `FrameTime` heuristic), **Benchmark Stations**, `qa_tour.luau`, dual `EditQualityLevel` (`EnableFRM = false`, `Level04` vs `Level16`) Edit `screen_capture` + selective Client `video_capture`, `ScriptProfilerService`, optional Open Cloud soak | `rbx-perf-profiling`, `rbx-network-simulator`, `rbx-device-simulator-lua` |

### 4.4 Lifecycle Hook (`plugins/roblox-devkit/hooks.json`) & Core Subagent (Phase 1 Verified)

- **`PreToolUse` (`safety-gate.mjs`) — exact Windows 11 contract**:
  - **Narrow matcher only**: `"call_mcp_tool|run_command|write_file|edit_file"` (never `"*"`, because each `cmd /c node` hook spawn averages **`~111 ms`** wall-clock on Windows 11).
  - **CRITICAL pass-through contract**: Always exit `0` and emit **`{"decision": "ask"}`** on non-blocked pass-through calls — returning `{}` **hard-denies** every tool call!
  - **Path safety**: Always read workspace root from `payload.cwd` (never `process.cwd()`, which points to the plugin/hook directory); if any future hook stores temp state, fall back to `path.join(os.tmpdir(), "roblox-devkit-hooks")` whenever `process.env.PLUGIN_DATA` is empty (local `.agents/plugins.json` plugins may not receive `PLUGIN_DATA`).
  - **Blocked / `force_ask` triggers**: Cloud `save_place`, mutating `open_cloud_invoke` publishes, `.mp4`/`.mov` video uploads, paid `gemini-api` media calls, `git push --force`, or adding `"Workspace"` into `default.project.json`.
- **Core Subagent (`agents/luau-implementer.md`) — exact Windows 11 contract**:
  - **Must explicitly declare verified Antigravity 2.0 `tools:`** (Phase 1 proved omitting `tools:` creates a read-only subagent): `tools: [read_file, write_file, edit_file, run_command]`, `model: inherit`, `inheritMcp: false`, `mainAgent: false`, `commandExecutionPolicy: auto`.
- **Validation**: `scripts/validate-plugin.mjs` validates `plugin.json`, `mcp_config.json` (`tools.<name>.eager`), `hooks.json` (plugin root, narrow matchers, no `{}` pass-through), `rules/`, `skills/` frontmatter, and `agents/*.md` explicit verified tool names (plus `scripts/check-repo.ps1` for BOM/JSON/PS1 AST checks).

---

## 5. Layer 4 — Lean Core Starter Kit Blueprint (`starter-kit/`)

### 5.1 Lean Core Directory Tree (Phase 3 Scope)

```text
starter-kit/
├── .gitattributes                        # LF default; CRLF for *.ps1
├── .gitignore                            # Ignores Packages/, ServerPackages/, dist/, .tools/, *.rbxl.lock, .env*
├── .agents/
│   └── plugins.json                      # Links C:/Users/Ivan/Projects/roblox-devkit/plugins (roblox-devkit)
├── AGENTS.md                             # Ultra-short (<15 lines) per-game Roblox invariants
├── CODING_STANDARDS.md                   # Review-only judgement standards + Roblox Reuse Ladder (0 impl tokens)
├── default.project.json                  # Syncs src/, Packages/, ServerPackages/ — NEVER maps Workspace
├── build.project.json                    # Release .rbxl build targeting Darklua-processed dist/
├── darklua.release.json                  # Injects __STUDIO_DEV__ = false -> compute_expression -> strips dev blocks
├── rokit.toml                            # Pinned 10-tool CLI manifest (§3.2)
├── wally.toml                            # Lean Day-0 core packages only (§5.3)
├── asphalt.toml                          # Parameterized creator.id injected by new-mvp.ps1 (ui/pbr/vfx/audio/animations)
├── blink.blink                           # Baseline typed buffer networking IDL (Yield: Coroutine, TypesOutput)
├── .luaurc                               # strict mode + clean @shared/@packages/@serverpackages aliases
├── selene.toml                           # std = "roblox+devkit" + excludes src/shared/Generated/, Packages/, ServerPackages/
├── devkit.yml                            # Custom Selene std declaring __STUDIO_DEV__ global
├── stylua.toml                           # Canonical formatting
├── types/
│   └── devkitGlobals.d.luau              # COMMITTED: `declare __STUDIO_DEV__: boolean?`
├── assets/
│   ├── ui/                               # Asphalt [inputs.ui] (bleed = true)
│   ├── pbr/                              # Asphalt [inputs.pbr] (bleed = false)
│   └── exports/                          # Studio MCP approved Upload Folder for Blender .glb/.fbx
├── scripts/
│   ├── verify.ps1                        # Single-command Tier 1 gate (§5.4)
│   ├── sync-packages.ps1                 # Fetches .tools/globalTypes.d.luau + wally + sourcemap + wally-package-types
│   ├── build-release.ps1                 # darklua process src/ dist/ -> rojo build build.project.json
│   └── perf/
│       ├── audit_hotloops.luau           # Recursive Lune hot-loop scanner (src/client, src/server, src/shared)
│       ├── audit_rbxl.luau               # Offline Lune .rbxl/.rbxm runner calling WorldAuditCore.luau
│       ├── audit_world_studio.luau       # Live Studio Edit runner calling WorldAuditCore.luau
│       └── qa_tour.luau                  # Per-game 2–5 step Studio Play-mode smoke tour manifest
├── tests/
│   ├── vendor/frktest/                   # Vendored itsfrank/frktest@0.0.4 (MIT; GitHub tag has no `v` prefix)
│   └── unit/                             # <100 ms headless Lune unit tests (Devkit core + game logic)
└── src/
    ├── shared/
    │   ├── Devkit/
    │   │   ├── StudioBridge.luau         # Live Client/Server BindableFunction bridge (stripped on release)
    │   │   ├── PerfMonitor.luau          # Ring-buffered scope profiler + MicroProfiler (no-op on release)
    │   │   ├── PerfBudget.luau           # High PC + Low PC/Mobile PASS/WARN/FAIL evaluator
    │   │   ├── PerfUtil.luau             # Diff-guarded attributes, RaycastParams helpers
    │   │   ├── WorldAuditCore.luau       # Shared Lune + Studio Edit static World Audit rulebook
    │   │   └── Theme.luau                # Typed UI design tokens (colors, typography, radii, spacing)
    │   ├── Generated/
    │   │   ├── Net/                      # Committed Blink client/server/types codegen
    │   │   └── Assets/                   # Committed Asphalt Luau asset map codegen
    │   └── Modules/                      # Game-specific pure Luau modules (Lune-testable)
    ├── server/
    │   ├── init.server.luau              # ~40-LOC Init(registry) -> Start() bootstrapper
    │   ├── Devkit/
    │   │   ├── PerfService.luau          # Bug-fixed (*1000 ms, MemoryTrackingEnabled guard) server bench + teleport
    │   │   └── DataService.luau          # ProfileStore wrapper with automatic ProfileStore.Mock in Studio tests
    │   └── Services/                     # Game-specific server services
    └── client/
        ├── init.client.luau              # ~40-LOC Init(registry) -> Start() bootstrapper
        ├── Devkit/
        │   ├── PerfController.luau       # Station sweep, F4 HUD, WindowFocused/Released + FrameTime throttle detector
        │   └── UiStoryMounter.luau       # ~30-LOC MCP viewport harness for *.story.luau
        ├── Controllers/                  # Game-specific client controllers
        └── UI/                           # Vide 0.4.1 components + companion *.story.luau UI Stories
```

### 5.2 Shared Cross-Module Runtime Contract & `__STUDIO_DEV__` Release Stripping

- **Lifecycle**: Every Service and Controller exports `Init(registry)` and `Start()`, calls `debug.setmemorycategory(moduleName)` inside `Init()`, and cleans up resources via `Trove`.
- **Profiling & Hot Loops**: Any `RunService` or polling loop wraps work in `PerfMonitor.wrapDt`/`PerfMonitor.scope` (or documents an explicit `-- perf-ignore: <reason>`).
- **Verified `__STUDIO_DEV__` Guard & Darklua Strip**:
  - Dev-only hooks (`StudioBridge.expose`, `PerfController`, `PerfService`, `UiStoryMounter`, `WorldAuditCore`) **MUST** use:
    ```luau
    if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
        ...
    end
    ```
  - **Why**: In normal Studio dev (`src/`), `__STUDIO_DEV__` is undefined (`nil`), so `nil ~= false` is `true` and `RunService:IsStudio()` provides a runtime safety backstop if an unstripped place is ever published.
  - **`darklua.release.json` exact rule order** (verified empirically with `darklua 0.19.0`; `remove_if_expression` explicitly excluded so native Luau `if/then/else` expressions never allocate tables):
    ```json
    {
      "rules": [
        { "rule": "inject_global_value", "identifier": "__STUDIO_DEV__", "value": false },
        "compute_expression",
        "remove_unused_if_branch",
        "remove_unused_while",
        "remove_empty_do",
        "remove_assertions",
        "remove_debug_profiling",
        "remove_unused_variable"
      ]
    }
    ```
  - **Type & lint declarations**: `types/devkitGlobals.d.luau` (`declare __STUDIO_DEV__: boolean?`, committed) + `devkit.yml` (`selene.toml`: `std = "roblox+devkit"`).

### 5.3 Lean Core `wally.toml` Packages (Only Install Needed Kits)

- **Day-0 Lean Core (`wally.toml`)**:
  - Shared: `sleitnick/trove@1.8.0`, `data-oriented-house/lemonsignal@2.0.0`, `littensy/charm@0.11.1`, `littensy/charm-sync@0.4.1`, `centau/vide@0.4.1`, `littensy/vide-charm@0.4.1`
  - Server: `lm-loleris/profilestore@1.0.3`
  - Built-in / vendored: native Roblox **IAS** (`InputContext`/`InputAction`/`InputBinding`), vendored `itsfrank/frktest@0.0.4` (Lune)
- **Opt-in per game (add to a game's `wally.toml` / `Vendor/` ONLY when that game needs them)**:
  - VFX / Juice / Motion: `sleitnick/shake@1.1.0`, `pyseph/objectcache@1.4.6`, `Fraktality/spr`, Nevermore `Spring`, `littensy/ripple@0.10.2`
  - Specialized gameplay: `ukendio/jecs@0.11.0`, `ldgerrits/quickzone@1.5.1`, `evaera/cmdr@1.13.1`, `paradoxum-games/lyra@0.6.1`, `Pesde` (never mixed with Wally)
- **Explicitly banned**: `evaera/promise`, `ProfileService`, `Reflex`, `Matter`, `ZonePlus`, `Knit`, legacy `Sound`/`SoundGroup`, `KeyframeSequenceProvider`, `AssetService:CreateAssetAsync` for animations, `Roblox/roblox-blender-plugin`, Bandai Namco motion dataset (CC BY-NC), and `.mp4`/`.mov` Video uploads.

### 5.4 `scripts/verify.ps1` Execution Order (Tier 1 Instant Gate)

1. UTF-8 BOM guard (fail fast if any `.luau`/`.json`/`.toml` carries a PowerShell 5.1 BOM `0xEF 0xBB 0xBF`)
2. `blink` IDL codegen freshness check (`blink.blink` → `src/shared/Generated/Net/`)
3. `rojo sourcemap default.project.json --output sourcemap.json --include-non-scripts`
4. `selene src` (using `std = "roblox+devkit"`)
5. `stylua --check src tests`
6. `luau-lsp analyze --flag:LuauSolverV2=false --sourcemap=sourcemap.json --definitions=.tools/globalTypes.d.luau --definitions=types/devkitGlobals.d.luau src`
7. `lune run tests/unit/run.luau` (`frktest@0.0.4`, `<200 ms`)
8. `lune run scripts/perf/audit_hotloops.luau` (recursive across `src/client`, `src/server`, `src/shared`)
9. `lune run scripts/perf/audit_rbxl.luau` (runs automatically when checkpoint `.rbxl`/`.rbxm` snapshots exist)

- **PowerShell 5.1 safety rules**:
  - Wrap native CLIs (`wally`, `rojo`, `blink`, `selene`, `stylua`, `luau-lsp`, `lune`, `darklua`) with `$ErrorActionPreference = 'Continue'` + explicit `$LASTEXITCODE` checks because tools like `wally` write `[INFO ]` lines to `stderr`.
  - Write any generated files using `[System.Text.UTF8Encoding]::new($false)` (never `Set-Content -Encoding UTF8`).
  - Emit a single terse `PASS` summary line on success, or only the failing step's diagnostics verbatim on failure.

---

## 6. Deferred Graduation Backlog (Do NOT Build Until Validated by a Real Game)

All architectural research and ADRs ([0001](../adr/0001-day0-private-experience-and-layout-specs.md)–[0007](../adr/0007-plugin-owned-connectors-and-decoupled-devkit-plugin.md)) remain settled reference designs for these pillars, **but their code, skills, subagents, hooks, and asset scripts are intentionally deferred until Game #1+ proves their exact interfaces**:

| Deferred Pillar | Ready Reference | Promote Into `roblox-devkit` Only After a Real Game Uses It |
| --- | --- | --- |
| **Lighting & VFX** | [ADR 0003](../adr/0003-modular-audio-api-and-audio-sprites.md), [Research 03](../research/03-lighting-vfx-and-audio-pipelines.md) | `roblox-lighting-vfx` skill; `LightingPresets`, `LightingController`, `LightingCullMath`/`LightingCullController`, `VfxCatalog`, `VfxController`, `JuiceService`, `scripts/assets/gen_particle_flipbook.py` |
| **Audio / SFX** | [ADR 0003](../adr/0003-modular-audio-api-and-audio-sprites.md), [Research 03](../research/03-lighting-vfx-and-audio-pipelines.md) | `roblox-audio-sfx` skill; `AudioSprites`, `AudioController`, `scripts/assets/master_audio.py`, curated Kenney CC0 SFX bundle |
| **Animation & Rigging** | [ADR 0004](../adr/0004-aju-procedural-rigging-and-open-cloud-animation-sync.md), [Research 04](../research/04-animation-and-rigging-pipelines.md) | `roblox-animation-rig` skill; `AnimBridge`, `ProceduralRig` |
| **World & PBR Helpers** | [ADR 0001](../adr/0001-day0-private-experience-and-layout-specs.md), [ADR 0002](../adr/0002-hybrid-asset-ingestion-and-collision-proxies.md) | `roblox-asset-scrub` skill; `WorldBuildUtil`, `TriggerZone`, `scripts/assets/normalize_pbr.py` (wrapping Material Maker forward-slash `-o` + `.exr`→PNG) |
| **Extra UI / Ceremony Skills** | [ADR 0005](../adr/0005-strict-luau-starter-kit-and-vide-ui-stack.md), [ADR 0007](../adr/0007-plugin-owned-connectors-and-decoupled-devkit-plugin.md) | `roblox-ui-hud`, `roblox-kickoff`, `roblox-signoff` skills; `rules/luau-standards.md`, `rules/rojo-config.md` (if `trigger: glob` proves needed) |
| **Extra Subagents & Hooks** | [ADR 0007](../adr/0007-plugin-owned-connectors-and-decoupled-devkit-plugin.md) | `asset-scrubber`, `perf-auditor`, `playtest-qa`, `blender-artist` subagents; `env-probe`, `luau-post-edit`, `verify-before-stop` hooks |

---

## 7. Ordered Build Plan (Lean Core Execution)

### Phase 1 — Workstation Toolchain Install & Live Spikes *(COMPLETE)*
- Verified `6 / 6` live spikes; evidence preserved in [phase1-verification-log.md](../phase1-verification-log.md).

### Phase 2 — Author & Validate the Lean Core Devkit Plugin (`plugins/roblox-devkit/`)
1. Author `plugin.json`, `README.md`, `mcp_config.json` (`roblox-devkit_studio` + `roblox-devkit_blender` pinned `uvx mcp-for-blender==2.3.3`), root `hooks.json` + `scripts/hooks/safety-gate.mjs` (`{"decision": "ask"}` pass-through, `payload.cwd`, narrow matcher), `rules/AGENTS.md` (`<30` lines, positive phrasing), the **3 core skills** + `references/` (`roblox-dev-loop`, `roblox-world-build`, `roblox-perf-qa`), and `agents/luau-implementer.md` (explicit verified `tools:`).
2. Author `scripts/validate-plugin.mjs`, wire it into `scripts/check-repo.ps1`, and verify zero errors + Antigravity **Settings → Projects → Customizations** load check.
3. Run Stage 5 of `scripts/setup-human-wizard.ps1` to remove global `Roblox_Studio` from `~/.gemini/config/mcp_config.json` once `roblox-devkit_studio` connects cleanly.

### Phase 3 — Scaffold & Verify the Lean Core Starter Kit (`starter-kit/`) & `new-mvp.ps1`
1. Author `scripts/new-mvp.ps1` and all Lean Core `starter-kit/` configs (`rokit.toml`, `wally.toml`, `asphalt.toml`, `blink.blink`, `default.project.json`, `build.project.json`, `darklua.release.json`, `.luaurc`, `selene.toml`, `devkit.yml`, `stylua.toml`, `.gitattributes`, `.gitignore`, `.agents/plugins.json`, `AGENTS.md`, `CODING_STANDARDS.md`, `types/devkitGlobals.d.luau`).
2. Author Lean Core scripts (`scripts/sync-packages.ps1`, `scripts/verify.ps1`, `scripts/build-release.ps1`, `scripts/perf/{audit_hotloops,audit_rbxl,audit_world_studio,qa_tour}.luau`), vendor `itsfrank/frktest@0.0.4`, and port/implement the Lean Core `Devkit/` modules (`StudioBridge`, `PerfMonitor`, `PerfBudget`, `PerfUtil`, `WorldAuditCore`, `Theme`, `PerfService`, `DataService`, `PerfController`, `UiStoryMounter`, `init.server`, `init.client`) using `if __STUDIO_DEV__ ~= false and RunService:IsStudio() then`.
3. Verify `scripts/sync-packages.ps1`, `scripts/verify.ps1`, and `scripts/build-release.ps1` pass cleanly (confirming `__STUDIO_DEV__` blocks run in Studio dev and strip completely in `dist/`).

### Phase 4 — Day-0 Dry-Run & Launch Game #1
1. Run `scripts/new-mvp.ps1` to generate a quick throwaway verification project outside `roblox-devkit` (verify plugin linking, `verify.ps1`, Studio MCP connection, `StudioBridge`, `WorldAuditCore`, and Darklua release `.rbxl` build).
2. Immediately start **Game #1** (a real **1-Week MVP**) and graduate lighting, VFX, audio, animation, and world-helper modules back into `roblox-devkit` only once Game #1 proves them.
