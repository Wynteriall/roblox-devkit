# Roblox Devkit — Environment Architecture Spec & Setup Plan

> **Status**: Settled & ready for build handoff (resolved via [Fast Roblox Game-Dev Environment Map](../../.scratch/fast-roblox-env/map.md)).  
> **Vocabulary**: All bolded domain terms follow [GLOSSARY.md](../../GLOSSARY.md).  
> **Standing Constraints**: Roblox only · Strictly **\$0** budget · Agent-first, human-sign-off · Windows 11 (PowerShell 5.1) · Optimized to ship a polished **1-Week MVP** across all 10 production pillars · Strictly scoped to Roblox tools, **Connectors**, skills, rules, hooks, subagents, and the **Starter Kit** (decoupled from external planning frameworks).

---

## 1. Repository & 4-Layer Architecture

`C:/Users/Ivan/Projects/roblox-devkit` is the single-source monorepo organizing all four architectural layers:

```text
C:/Users/Ivan/Projects/roblox-devkit/
├── GLOSSARY.md                           # Canonical domain vocabulary
├── AGENTS.md                             # Repo-level authoring constraints
├── docs/
│   ├── architecture/
│   │   └── environment-spec.md           # This specification
│   ├── adr/                              # ADRs 0001–0007
│   └── research/                         # Primary-source reports 01–07
├── plugins/
│   └── roblox-devkit/                    # Layer 3: Canonical Devkit Plugin (sole owner of Roblox Connectors)
├── starter-kit/                          # Layer 4: Day-0 Starter Kit cloned for every new 1-Week MVP
└── scripts/
    ├── setup-workstation.ps1             # Layer 2: Automated $0 Windows 11 Toolchain installer & PATH audit
    ├── new-mvp.ps1                       # Clones starter-kit/, links .agents/plugins.json, runs initial checks
    ├── validate-plugin.mjs               # Offline schema/frontmatter validator for plugins/roblox-devkit
    └── assets/                           # Shared PEP 723 `uv run` Python scripts (PBR, flipbooks, audio mastering)
        ├── gen_particle_flipbook.py
        ├── master_audio.py
        └── normalize_pbr.py
```

**Distribution & Cutover Rules**:
- **Single-source linking**: Every new **1-Week MVP** created via `scripts/new-mvp.ps1` links `plugins/roblox-devkit` through `.agents/plugins.json` using an explicit absolute path (`C:/Users/Ivan/Projects/roblox-devkit/plugins` with `"include_only": ["roblox-devkit"]`), because Antigravity does not expand `~` in manifests.
- **Legacy repo untouched**: `C:/Users/Ivan/Projects/roblox-game` stays untouched on its own `.agents/plugins/roblox-dev` plugin (`roblox-dev_studio`), requiring zero migration churn.

---

## 2. Layer 1 — Connectors Manifest

See [ADR 0007](../adr/0007-plugin-owned-connectors-and-decoupled-devkit-plugin.md) and [Research 01](../research/01-roblox-studio-mcp-and-open-cloud-capabilities.md) / [Research 07](../research/07-antigravity-customizations-and-ecosystem-plugins.md).

### 2.1 Plugin-Owned Connectors (`plugins/roblox-devkit/mcp_config.json`)

Remove `Roblox_Studio` from global `C:/Users/Ivan/.gemini/config/mcp_config.json` so the **Devkit Plugin** is the sole version-controlled owner of Roblox-specific **Connectors** (zero duplication, zero non-Roblox workspace overhead):

| Runtime Name | Server Key | Launch Command | Tuning & Guardrails |
| --- | --- | --- | --- |
| `roblox-devkit_studio` | `studio` | `cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"` | `"eager": true` **only** on `execute_luau`, `get_studio_state`, `start_stop_play`, `get_console_output`; remaining ~34 tools lazy-loaded; `"disabledTools": ["submit_feedback"]`; `"timeoutSeconds": 600`. |
| `roblox-devkit_blender` | `blender` | `uvx blender-mcp` (`env: { "DISABLE_TELEMETRY": "true" }`) | Connects to Blender addon on `localhost:9876` for interactive hero-prop look-dev, live viewport checks, and Poly Haven browsing. Paid third-party AI generators inside Blender MCP (Hyper3D, Meshy, Sketchfab paid, etc.) are banned. `"timeoutSeconds": 600`. |

### 2.2 Global Ecosystem Plugins & Open Cloud Bridges

| Connector / Plugin | Scope | Status | Purpose & \$0 Guardrail |
| --- | --- | --- | --- |
| **`context7`** | Global plugin | **Keep Enabled** | \$0 free tier (1,000 calls/mo, hard 429 block). Verified live coverage for `Vide`, `Charm`, `Blink`, `ProfileStore`, `Lune`, `Rojo`, `luau-lsp`, `Jecs`. Pin exact library IDs inside Devkit Plugin `references/`. |
| **`swarm`** | Built-in | **Keep Enabled** | \$0 on all plans; usable for parallel disk-only tracks while serializing live Studio access. |
| **`mobbin`** | Global plugin | **Disable** | Paid plan required; consumer mobile SaaS UI (poor fit for 3D Roblox HUDs); wastes 8 MCP tools + 4 skills per turn. |
| **`gemini-api`** | Global plugin | **Disable** | All image/music/video models are paid-only; carries 2 eager MCP tools and `GEMINI_API_KEY` billing hazard. |
| **`canva` / `chrome-devtools-plugin` / Google Workspace / `firebase`** | Global plugins | **Keep Disabled** | Paid transparent PNGs or irrelevant to native Roblox Studio development. |
| **Roblox Open Cloud APIs** | Studio MCP `open_cloud_invoke` + `Asphalt` CLI | **Active (\$0)** | `open_cloud_invoke` (Studio-managed auth, requires Day-0 published Private Experience + approved `assets/exports/` Upload Folder) for `.glb`/`.fbx` meshes, `asset-permissions`, `asset-quotas`, `generateSpeechAsset`, and optional Luau Execution soak tests. `Asphalt` (`ASPHALT_API_KEY` env var) for images, PBR, VFX, audio, and `.rbxm`/`.rbxmx` animations. **Hard ban** on `.mp4`/`.mov` Video uploads (2,000 Robux each). |

---

## 3. Layer 2 — Toolchain Install Manifest (Windows 11)

### 3.1 Workstation Audit & PATH Hygiene

- **Already installed on PC**: `node`, `python 3.11`, `uv`/`uvx`, `ffmpeg`, `git`, `winget`, and Rokit base tools (`rojo`, `lune`, `selene`, `stylua`, `luau-lsp`, `wally`).
- **Required PATH fix**: Remove or unshadow stale `C:\Users\Ivan\.local\bin\rojo.exe` and `C:\Users\Ivan\.local\bin\lune.exe` so `C:\Users\Ivan\.rokit\bin\` takes precedence everywhere.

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
blink = "1Axen/blink@0.18.9"          # Windows fallback if needed: red-blox/zap@0.6.29
darklua = "seaofvoices/darklua@0.19.0" # Release builds only
asphalt = "jackTabsCode/asphalt@2.0.2"
```

### 3.3 Automated Desktop/CLI Installs (`scripts/setup-workstation.ps1`)

| Tool | License / Cost | Role | Install Method |
| --- | --- | --- | --- |
| **Blender LTS** | GPL-3.0 / \$0 | Headless `bpy` / Geometry Nodes **Modular Kits**, UV/decimation/baking, Cycles volumetric VFX renders, plus live `mcp-for-blender` look-dev | `winget` (`BlenderFoundation.Blender.LTS.*`) |
| **Material Maker** | MIT / \$0 | Headless `.ptex` CLI procedural PBR textures, seamless tiling VFX maps, and 16-bit eroded terrain heightmaps | Portable Windows release into local tools dir + PATH |
| **`rfxgen` CLI** | zlib / \$0 | Deterministic procedural retro/impact/UI SFX synthesis | Single portable `.exe` into local tools dir + PATH |
| **`rokoko-studio-live-blender`** | LGPL-3.0 / \$0 | 100% offline Blender bone retargeting (no Rokoko account/hardware) | Automated Blender addon install |
| **RBXMonkey Blender Addon** (`Cautioned/Blender-Animations-Plugin`) | GPL-3.0 / \$0 | Live Blender↔Studio TCP rig/keyframe sync with lossless easing *(exclude `Roblox/roblox-blender-plugin`)* | Automated Blender addon install |
| **Python Asset Utilities** (`Pillow`, `NumPy`, `SciPy`, `pyfxr`) | Open Source / \$0 | `gen_particle_flipbook.py`, `master_audio.py`, `normalize_pbr.py` | Zero global pip pollution — invoked via **`uv run`** with PEP 723 inline dependency headers |
| **FFmpeg** *(installed)* | LGPL/GPL / \$0 | Two-pass EBU R128 `loudnorm`, `acrossfade` loops, **Audio Sprite** packing, Play-mode `video_capture` keyframe extraction | Verified on PATH |
| **Node.js** *(installed)* | MIT / \$0 | `<40 ms` `hooks.json` runners + `scripts/validate-plugin.mjs` | Verified on PATH |

### 3.4 Human-Only Setup Wizard (`/wizard` Script)

Steps requiring GUI clicks or account credentials live in a guided interactive wizard rather than agent automation:
1. Install free Roblox Studio plugins: **UI Labs v1.6.1** (`asset/14293316215`, MIT) and **RBXMonkey Studio Plugin** (`16708835782`).
2. Create a creator-scoped free Roblox Open Cloud API key (`asset:read`, `asset:write`), save it to Windows user env var `ASPHALT_API_KEY`, and verify account audio quota via `GET /cloud/v2/users/{user_id}/asset-quotas`.
3. Disable `mobbin` and `gemini-api` in Antigravity Plugin Manager, remove global `Roblox_Studio` from `~/.gemini/config/mcp_config.json`, and confirm `plugins/roblox-devkit` loads cleanly in **Settings → Projects → Customizations**.
4. Per new **1-Week MVP** (30 seconds on Day 0): publish the initial place as a **Private Experience** (unlocking MCP Permissions & cloud `save_place`) and approve `assets/exports/` as an MCP Upload Folder.

---

## 4. Layer 3 — Devkit Plugin Architecture (`plugins/roblox-devkit/`)

### 4.1 Directory Layout

```text
plugins/roblox-devkit/
├── plugin.json                        # Unique name: "roblox-devkit"
├── README.md                          # Human-facing setup & troubleshooting
├── mcp_config.json                    # Sole owner of `studio` + `blender` Connectors
├── hooks.json                         # MUST sit at plugin root (not hooks/hooks.json)
├── rules/
│   ├── AGENTS.md                      # Always-on invariants (<30 lines, ~400 tokens)
│   ├── luau-standards.md              # trigger: glob ("src/**/*.luau, tests/**/*.luau")
│   └── rojo-config.md                 # trigger: glob ("default.project.json, build.project.json, rokit.toml, wally.toml, asphalt.toml, .luaurc")
├── skills/
│   ├── roblox-dev-loop/               # SKILL.md (<100 lines) + references/
│   ├── roblox-world-build/            # SKILL.md + references/
│   ├── roblox-lighting-vfx/           # SKILL.md + references/
│   ├── roblox-animation-rig/          # SKILL.md + references/
│   ├── roblox-audio-sfx/              # SKILL.md + references/
│   ├── roblox-ui-hud/                 # SKILL.md + references/
│   ├── roblox-perf-qa/                # SKILL.md + references/
│   ├── roblox-asset-scrub/            # SKILL.md + references/
│   ├── roblox-kickoff/                # disable-model-invocation: true (Day-0 Starter Kit & Connector check)
│   └── roblox-signoff/                # disable-model-invocation: true (Visual/Perf capture packet)
├── agents/
│   ├── luau-implementer.md            # model: inherit, inheritMcp: false, mainAgent: false
│   ├── asset-scrubber.md              # model: flash,   inheritMcp: true,  mainAgent: false
│   ├── perf-auditor.md                # model: inherit, inheritMcp: true,  mainAgent: true
│   ├── playtest-qa.md                 # model: inherit, inheritMcp: true,  mainAgent: true
│   └── blender-artist.md              # model: inherit, inheritMcp: true,  mainAgent: true
└── scripts/
    └── hooks/
        ├── env-probe.mjs              # SessionStart
        ├── safety-gate.mjs            # PreToolUse
        ├── luau-post-edit.mjs         # PostToolUse
        └── verify-before-stop.mjs     # Stop
```

### 4.2 Context Budget & Rule Partitioning

- **`rules/AGENTS.md` (always-on, `<30` lines)**: Contains only 4 universal Roblox invariants:
  1. **Rojo-vs-Studio ownership**: Disk `src/` is source of truth for code (never `multi_edit` Rojo-managed scripts); Studio owns `Workspace`/`Lighting`/`Terrain` rebuilt from Git **Layout Specs**.
  2. **Studio singleton serialization**: Pure disk-only Luau edits (`luau-implementer`, `workspace: "branch"`) can run in parallel; live Studio MCP mutations (`execute_luau`, `start_stop_play`, `save_place`) and GUI Blender MCP edits must run strictly one at a time.
  3. **Verify-before-report**: Run `scripts/verify.ps1` after code edits and batched `execute_luau` + `get_console_output` (`0` errors) on playtestable changes.
  4. **Strictly \$0 & external-action gate**: Never invoke paid tools, `.mp4`/`.mov` video uploads, or cloud publishes without user confirmation.
- **Glob rules (0 tokens until matched; comma-separated `globs:` strings)**:
  - `luau-standards.md`: `--!strict`, native require-by-string (`./`, `../`, `@self/`, `@game/`), `Init()`/`Start()` + `debug.setmemorycategory`, `PerfMonitor` loop wrapping, `if __STUDIO_DEV__ then StudioBridge.expose(...)`, `luau-lsp` union-narrowing notes, and the **Roblox Reuse Ladder** (distilled from Ponytail — check before writing new Luau: (1) needed for the **1-Week MVP**? → (2) already in `src/shared/Devkit/` or `src/shared/`? → (3) native Roblox Engine Service/Instance/Constraint/Layout? → (4) installed `wally.toml` / `Vendor/` package? → (5) minimal, readable, allocation-safe `--!strict` Luau; intentionally omits clever one-liners and never skips server trust-boundary validation, `StudioBridge.expose`, `PerfMonitor`, or `debug.setmemorycategory`).
  - `rojo-config.md`: Never map `Workspace` in `default.project.json`, `.rbxl` 50 MB guardrail, committed `src/shared/Generated/` (`Net/`, `Assets/`), gitignored `Packages/`/`ServerPackages/`, `rokit.toml`/`wally.toml`/`asphalt.toml` conventions.

### 4.3 Discipline Skills & Built-In `rbx-*` Delegation

All 8 model-invoked skills stay `<100` lines (pushing presets, Context7 library IDs, and checklists into `references/`) and delegate Studio-native procedures via `get_roblox_skill` rather than duplicating them:

| Skill | Invocation | Local Toolchain & Starter Kit Scope | Delegates to Studio `rbx-*` |
| --- | --- | --- | --- |
| `roblox-dev-loop` | Model + User | `--!strict` Luau, `Wally`/`sync-packages.ps1`, `Blink`, `Frktest` Lune unit tests, `StudioBridge`, batched playtests | `rbx-debug`, `rbx-unit-test`, `rbx-docs-search` |
| `roblox-world-build` | Model + User | Headless `bpy` **Modular Kits**, `roblox-devkit_blender` hero props, `.glb` export rules, collision proxies, **Layout Specs**, 3-layer terrain, Material Maker + AmbientCG/Poly Haven PBR | `rbx-import-asset`, `rbx-scene-analysis`, `rbx-open-cloud-usage` |
| `roblox-lighting-vfx` | Model + User | Unified Lighting (`Realistic`), **Lighting Presets**, camera-local PostEffects, dual `EditQualityLevel` capture, `gen_particle_flipbook.py`, Material Maker & Blender Cycles VFX, `VfxCatalog.luau`, `spr`/`shake`/`ObjectCache`/`JuiceService` | `rbx-scene-analysis` |
| `roblox-animation-rig` | Model + User | R15/R15+ AJU default, 4-tier motion hierarchy (Procedural/`IKControl` → Catalog → `generate_animation` → Mixamo/CMU; ban Bandai Namco), Rokoko/RBXMonkey, `RegisterAnimationClip` + Asphalt `[inputs.animations]`, `AnimBridge`/`ProceduralRig`/`Spring` | `rbx-import-asset`, `rbx-open-cloud-usage` |
| `roblox-audio-sfx` | Model + User | Modular Audio API (`AudioPlayer`/`Wire`/`AudioEmitter`/`AudioAnalyzer`), Creator Store/APM + `AudioTextToSpeech` + Kenney CC0/`rfxgen`/`master_audio.py`, **Audio Sprites**, `asphalt sync studio` → `cloud` quota checks | `rbx-open-cloud-usage` |
| `roblox-ui-hud` | Model + User | `Vide 0.4.1` + `vide-charm` (pinned Context7 IDs), `Theme.luau`, `CoreUISafeInsets`/flexbox/`UIScale`/`≥48×48` touch rules, dual **UI Stories** (`UI Labs` + `UiStoryMounter`) | `rbx-device-simulator-lua` |
| `roblox-perf-qa` | Model + User | 4-tier QA gates, `WorldAuditCore.luau`, `audit_hotloops.luau`, High PC + Low PC/Mobile `PerfBudget`, **Benchmark Stations**, `qa_tour.luau`, Edit `screen_capture` + selective Client `video_capture`, optional Open Cloud soak | `rbx-perf-profiling`, `rbx-network-simulator`, `rbx-device-simulator-lua` |
| `roblox-asset-scrub` | Model + User | **Asset Sanitizer** gate on free Creator Store (`priceFilter="free"`) and imported `.glb`/`.fbx`/`.rbxm` models (strip scripts/`PackageLink`, fix collisions/anchoring, enforce tri budgets) | `rbx-import-asset`, `rbx-permissions` |
| `roblox-kickoff` | User only (`disable-model-invocation: true`) | Day-0 **Starter Kit** health check: verify `roblox-devkit_studio`/`blender` connected, Private Experience + Upload Folder ready, `sync-packages.ps1`, `verify.ps1` green | `rbx-permissions` |
| `roblox-signoff` | User only (`disable-model-invocation: true`) | Capture dual-quality Edit **Benchmark Station** screenshots, **UI Story** screenshots, and `PerfController` / `WorldAudit` summary packet for human visual sign-off | — |

### 4.4 Lifecycle Hooks (`plugins/roblox-devkit/hooks.json`) & Subagents

- **Node.js hooks (`<40 ms`, exit `0`, camelCase JSON)**:
  1. `SessionStart` (`env-probe.mjs`): Probes **Toolchain** binaries, warns on `~/.local/bin` PATH shadowing, and checks `rojo serve` port `34872`.
  2. `PreToolUse` (`safety-gate.mjs`, matching both `write_file`/`edit_file` and `write_to_file`/`replace_file_content` plus `call_mcp_tool`/`mcp_.*`/`run_command`): Returns `{"decision": "force_ask", ...}` on cloud `save_place`, mutating `open_cloud_invoke` publishes, `.mp4`/`.mov` video uploads, paid `gemini-api` media calls, `git push --force`, or adding `"Workspace"` into `default.project.json`.
  3. `PostToolUse` (`luau-post-edit.mjs`): Formats edited `.luau` files via `stylua` and writes `${PLUGIN_DATA}/dirty-<workspaceHash>.flag`; clears flag on exit-`0` `scripts/verify.ps1`.
  4. `Stop` (`verify-before-stop.mjs`): Guarded by `!continuationActive && fullyIdle && terminationReason === "NO_TOOL_CALL"`, prompts the agent to run `scripts/verify.ps1` if the dirty flag is present.
- **Declarative subagents (`agents/*.md`)**: All 5 specialist subagents omit `tools:` until Phase 1 verifies exact safe tool allowlists on Windows 11 (avoiding the documented hang bug). `luau-implementer.md` sets `inheritMcp: false` so parallel worktree code tasks pay zero MCP schema cost.
- **Validation**: `scripts/validate-plugin.mjs` validates `plugin.json`, `mcp_config.json`, `hooks.json`, and rule/skill/agent frontmatter offline; run `agy plugin validate --strict ./plugins/roblox-devkit` as well if `agy` CLI is installed.

---

## 5. Layer 4 — Starter Kit Blueprint (`starter-kit/`)

### 5.1 Directory Tree

```text
starter-kit/
├── .agents/
│   └── plugins.json                      # Links C:/Users/Ivan/Projects/roblox-devkit/plugins (roblox-devkit)
├── AGENTS.md                             # Ultra-short (<15 lines) per-game Roblox invariants
├── default.project.json                  # Syncs src/, Packages/, ServerPackages/ — NEVER maps Workspace
├── build.project.json                    # Release .rbxl build targeting Darklua-processed dist/
├── darklua.release.json                  # Injects __STUDIO_DEV__ = false; strips dev harnesses & assertions
├── rokit.toml                            # Pinned 10-tool CLI manifest (§3.2)
├── wally.toml                            # Core Day-0 runtime packages (§5.3)
├── asphalt.toml                          # Inputs: ui/vfx (bleed=true), pbr (bleed=false), audio, animations; userId default
├── blink.blink                           # Baseline typed buffer networking IDL (Yield: Coroutine, TypesOutput)
├── .luaurc                               # strict mode + clean @shared/@devkit/@packages aliases
├── selene.toml                           # Roblox std + excludes src/shared/Generated/, Packages/, ServerPackages/
├── stylua.toml                           # Canonical formatting
├── .gitignore                            # Ignores Packages/, ServerPackages/, dist/, .tools/, *.rbxl.lock
├── assets/
│   ├── ui/                               # Asphalt [inputs.ui] (bleed = true)
│   ├── pbr/                              # Asphalt [inputs.pbr] (bleed = false)
│   ├── vfx/                              # Asphalt [inputs.vfx] (bleed = true)
│   ├── audio/                            # Asphalt [inputs.audio] (+ bundled curated Kenney CC0 SFX)
│   ├── animations/                       # Asphalt [inputs.animations] (.rbxm/.rbxmx)
│   └── exports/                          # Studio MCP approved Upload Folder for Blender .glb/.fbx
├── scripts/
│   ├── verify.ps1                        # Single-command Tier 1 gate (§5.4)
│   ├── sync-packages.ps1                 # wally install -> rojo sourcemap -> wally-package-types
│   ├── build-release.ps1                 # darklua process src/ dist/ -> rojo build build.project.json
│   └── perf/
│       ├── audit_hotloops.luau           # Recursive Lune hot-loop scanner (src/client, src/server, src/shared)
│       ├── audit_rbxl.luau               # Offline Lune .rbxl/.rbxm runner calling WorldAuditCore.luau
│       ├── audit_world_studio.luau       # Live Studio Edit runner calling WorldAuditCore.luau
│       └── qa_tour.luau                  # Per-game 2–5 step Studio Play-mode smoke tour manifest
├── tests/
│   ├── vendor/frktest/                   # Vendored itsfrank/frktest@0.0.4 (MIT)
│   └── unit/                             # <100 ms headless Lune unit tests (including Devkit core tests)
└── src/
    ├── shared/
    │   ├── Devkit/
    │   │   ├── StudioBridge.luau         # Live Client/Server BindableFunction bridge (stripped on release)
    │   │   ├── PerfMonitor.luau          # Ring-buffered scope profiler + MicroProfiler (no-op on release)
    │   │   ├── PerfBudget.luau           # High PC + Low PC/Mobile PASS/WARN/FAIL evaluator
    │   │   ├── PerfUtil.luau             # Diff-guarded attributes, RaycastParams helpers
    │   │   ├── LightingCullMath.luau     # Pure Lune-tested frustum/hysteresis light-cull math
    │   │   ├── WorldAuditCore.luau       # Shared Lune + Studio Edit static World Audit rulebook
    │   │   ├── WorldBuildUtil.luau       # Role-based Structural/Decor/Interactable part helpers + Asset Sanitizer
    │   │   ├── LightingPresets.luau      # Typed DayClear & Night presets (Unified Lighting Realistic)
    │   │   ├── VfxCatalog.luau           # Typed ParticleEmitter/Beam/Trail templates referencing Assets
    │   │   ├── AudioSprites.luau         # Generated Audio Sprite PlaybackRegion lookup table
    │   │   ├── TriggerZone.luau          # ~40-LOC --!strict OverlapParams helper (<50 trigger volumes)
    │   │   ├── Theme.luau                # Typed UI design tokens (colors, typography, radii, spacing)
    │   │   └── Vendor/
    │   │       ├── spr.luau              # Fraktality/spr (MIT, single-file Instance springs)
    │   │       └── Spring.luau           # Nevermore Spring (MIT, single-file lazy scalar/Vector springs)
    │   ├── Generated/
    │   │   ├── Net/                      # Committed Blink client/server/types codegen
    │   │   └── Assets/                   # Committed Asphalt Luau asset map codegen
    │   └── Modules/                      # Game-specific pure Luau modules (Lune-testable)
    ├── server/
    │   ├── init.server.luau              # ~40-LOC Init(registry) -> Start() bootstrapper
    │   ├── Devkit/
    │   │   ├── PerfService.luau          # Bug-fixed (*1000 ms, MemoryTrackingEnabled guard) server bench + teleport (stripped)
    │   │   └── DataService.luau          # ProfileStore wrapper with automatic ProfileStore.Mock in Studio tests
    │   └── Services/                     # Game-specific server services
    └── client/
        ├── init.client.luau              # ~40-LOC Init(registry) -> Start() bootstrapper
        ├── Devkit/
        │   ├── PerfController.luau       # Station sweep, F4 HUD, backgroundThrottle detector, probe hooks (stripped)
        │   ├── LightingController.luau   # Smooth Lighting Preset blending + Camera-local reactive PostEffects
        │   ├── LightingCullController.luau # Event-driven client light culler + registerExemptPredicate hook (kept in release)
        │   ├── VfxController.luau        # Pooled burst emitter & Highlight manager (<255 cap, zero leaks)
        │   ├── JuiceService.luau         # Hit-stop, FOV punches, Shake presets, camera flashes
        │   ├── AudioController.luau      # Modular Audio API buses (Music/Ambience/SFX/UI) + AcousticSim + AudioAnalyzer tap
        │   ├── AnimBridge.luau           # Asphalt prod IDs + Studio RegisterAnimationClip preview + track caching
        │   ├── ProceduralRig.luau        # AJU-safe AnimationConstraint/Motor6D/Bone PreSimulation loop + IKControl + ragdoll
        │   └── UiStoryMounter.luau       # ~30-LOC MCP viewport harness for *.story.luau (stripped on release)
        ├── Controllers/                  # Game-specific client controllers
        └── UI/                           # Vide 0.4.1 components + companion *.story.luau UI Stories
```

### 5.2 Shared Cross-Module Runtime Contract

- **Lifecycle**: Every Service and Controller exports `Init(registry)` and `Start()`, calls `debug.setmemorycategory(moduleName)` inside `Init()`, and cleans up resources via `Trove`.
- **Profiling & Hot Loops**: Any `RunService` or polling loop wraps work in `PerfMonitor.wrapDt`/`PerfMonitor.scope` (or documents an explicit `-- perf-ignore: <reason>`).
- **Release Stripping (`__STUDIO_DEV__`)**: Dev-only hooks (`StudioBridge.expose`, `PerfController` HUD/bench, `PerfService`, `UiStoryMounter`, `WorldAuditCore`) sit behind `if __STUDIO_DEV__ then ... end`. `darklua.release.json` injects `__STUDIO_DEV__ = false`, removes dead branches/assertions/profiling, and collapses `PerfMonitor` to a zero-cost no-op while preserving player-facing optimizations (`LightingCullController`, `WorldBuildUtil`).

### 5.3 Core `wally.toml` Packages (Day-0 Default vs. Opt-In / Banned)

- **Default (`wally.toml` + vendored)**: `lm-loleris/profilestore@1.0.3` (server), `sleitnick/trove@1.8.0`, `data-oriented-house/lemonsignal@2.0`, `littensy/charm@0.11.1`, `littensy/charm-sync@0.4.1`, `centau/vide@0.4.1`, `littensy/vide-charm@0.4.1`, `sleitnick/shake`, `pyseph/objectcache` + vendored `Fraktality/spr`, Nevermore `Spring`, `frktest@0.0.4` + native Roblox **IAS** (`InputContext`/`InputAction`/`InputBinding`).
- **Opt-in per game**: `ukendio/jecs@0.11.0`, `ldgerrits/quickzone@1.5.1`, `evaera/cmdr@1.13.1`, `paradoxum-games/lyra@0.6.1`, `littensy/ripple@0.10.2`, `Pesde` (never mixed with Wally), `ViewmodelRig`, Animation Graph Editor, Freesound CC0 / unversioned Sonniss GDC audio.
- **Explicitly banned**: `evaera/promise`, `ProfileService`, `Reflex`, `Matter`, `ZonePlus`, `Knit`, legacy `Sound`/`SoundGroup`, `KeyframeSequenceProvider`, `AssetService:CreateAssetAsync` for animations, `Roblox/roblox-blender-plugin`, Bandai Namco motion dataset (CC BY-NC), and `.mp4`/`.mov` Video uploads.

### 5.4 `scripts/verify.ps1` Execution Order (Tier 1 Instant Gate)

1. `blink` IDL codegen freshness check (`blink.blink` → `src/shared/Generated/Net/`)
2. `rojo sourcemap default.project.json --output sourcemap.json --include-non-scripts`
3. `selene src`
4. `stylua --check src tests`
5. `luau-lsp analyze` (with pinned solver flag verified in Phase 1)
6. `lune run tests/unit/run.luau` (`frktest`, `<100 ms`)
7. `lune run scripts/perf/audit_hotloops.luau` (recursive across `src/client`, `src/server`, `src/shared`)
8. `lune run scripts/perf/audit_rbxl.luau` (runs automatically when checkpoint `.rbxl`/`.rbxm` snapshots exist)

- **Terse Output Contract**: Emit a single compact `PASS` summary line (step count + duration) when all checks succeed, and print only the failing step's diagnostics verbatim on failure (avoiding terminal-log token bloat without an external CLI proxy).

---

## 6. Cross-Pillar Technical Decisions Summary (ADRs 0001–0007)

| Pillar | Settled Architecture | Reference |
| --- | --- | --- |
| **Map Building, 3D & PBR** | Dual Blender (`blender -b -P` **Modular Kits** + `roblox-devkit_blender` hero look-dev), `.glb` (`1 unit = 1 stud`) + invisible `Part` collision proxies + **Asset Sanitizer**, Day-0 Private Experience + Git **Layout Specs** + milestone `.rbxl` checkpoints, 3-layer hybrid terrain, Material Maker + AmbientCG/Poly Haven + `MaterialVariant`-first PBR, Asphalt (`bleed = false`, `userId`) + `open_cloud_invoke` | [ADR 0001](../adr/0001-day0-private-experience-and-layout-specs.md), [ADR 0002](../adr/0002-hybrid-asset-ingestion-and-collision-proxies.md) |
| **Lighting, VFX & Audio** | Unified Lighting (`Realistic`, `PrioritizeLightingQuality = true`), `DayClear`/`Night` **Lighting Presets**, camera-local PostEffects, dual `EditQualityLevel` QA; Python default + Material Maker + Blender Cycles VFX (`[inputs.vfx]` `bleed = true`), `VfxCatalog.luau` + `spr`/`shake`/`ObjectCache`/`JuiceService`; Modular Audio API only + **Audio Sprites** + Creator Store/APM/`AudioTextToSpeech`/Kenney/`rfxgen`/`master_audio.py` | [ADR 0003](../adr/0003-modular-audio-api-and-audio-sprites.md) |
| **Animation & Rigging** | R15/R15+ AJU default + `generate_avatar`/`auto_setup_avatar("Development")`/Adaptive Animation + R1 `Bone`/`Motor6D` for non-humanoids; 4-tier split (Procedural/`IKControl` → 17 Catalog packs → `generate_animation` → Mixamo/CMU); Rokoko + RBXMonkey; `RegisterAnimationClip` dev preview + Asphalt `[inputs.animations]` Open Cloud publish; `Spring`/`AnimBridge`/`ProceduralRig` + pure Luau state machines | [ADR 0004](../adr/0004-aju-procedural-rigging-and-open-cloud-animation-sync.md) |
| **Coding, Core & UI/HUD** | `Wally` + `wally-package-types`, `Blink 0.18.9` (`Zap` fallback), native string requires + release-only `Darklua`, vendored `Frktest`, `ProfileStore` (`Mock` test safety)/`Trove`/`LemonSignal`/`Charm`+`CharmSync`/native IAS, `Vide 0.4.1` + `vide-charm` + `Theme.luau` + responsive HUD contract + dual **UI Stories** (`UI Labs` + `UiStoryMounter`) | [ADR 0005](../adr/0005-strict-luau-starter-kit-and-vide-ui-stack.md) |
| **Performance & QA** | 4-tier QA (`verify.ps1` Lune `~20 ms` → Studio Edit **World Audit** + dual-quality **Benchmark Station** `screen_capture` → Studio Play `qa_tour.luau` + `0` console errors + selective Client `video_capture` → optional Open Cloud soak); High PC + Low PC/Mobile `PASS`/`WARN`/`FAIL` budgets; smart `StreamingEnabled`; bug-fixed decoupled Perf Core stripped by Darklua | [ADR 0006](../adr/0006-four-tier-performance-and-automated-qa-gates.md) |
| **Devkit Plugin & Connectors** | Sole-owner `plugins/roblox-devkit/mcp_config.json` (`studio` + `blender`), absolute `.agents/plugins.json`, `<30`-line `rules/AGENTS.md` + 2 glob rules + 8+2 skills (`get_roblox_skill` delegation) + 4 Node.js hooks + 5 subagents (`tools:` omitted), Roblox-only decoupled scope | [ADR 0007](../adr/0007-plugin-owned-connectors-and-decoupled-devkit-plugin.md) |

---

## 7. Ordered 4-Phase Setup & Verification Plan (Post-Handoff Execution)

### Phase 1 — Workstation Toolchain Install & Live Windows 11 / Studio Verification Spikes

1. **Install Toolchain & Fix PATH**: Implement and run `scripts/setup-workstation.ps1` (unshadow `~/.local/bin/{rojo,lune}.exe`, install Rokit additions, Blender LTS + Rokoko + RBXMonkey addons, Material Maker, `rfxgen`), then run the human `/wizard` (Studio plugins, `ASPHALT_API_KEY` + `/asset-quotas`, disable `mobbin`/`gemini-api`, remove global `Roblox_Studio`).
2. **Run Bundled Live Smoke Tests (all 6 areas before authoring full templates)**:
   - *Map / 3D / PBR*: Headless Blender `.glb` (`1 unit = 1 stud` + PBR) → `open_cloud_invoke` → `insert_asset` + **Asset Sanitizer**; Material Maker OpenGL `+Y` normal export; Asphalt `[inputs.pbr]` (`bleed = false`) upload.
   - *Lighting / VFX / Audio*: `gen_particle_flipbook.py` + `blender -b -E CYCLES` smoke frame → `asphalt sync studio` (`bleed = true`) → dual `EditQualityLevel` `screen_capture`; `rfxgen` + `master_audio.py` → `asphalt sync studio` → `AudioAnalyzer.RmsLevel > 0` across `AudioPlayer` (`PlaybackRegion`) → `Wire` → `AudioLimiter` → `AudioDeviceOutput`.
   - *Animation*: Live `generate_animation` output shape check; `@lune/roblox` `serializeModel` `.rbxm` upload via Asphalt `[inputs.animations]` (verifying vs Studio-saved `.rbxm`); Blender `.fbx` facing test locking `+Z` vs `-Z` export polarity.
   - *Coding & UI*: `rokit add 1Axen/blink@0.18.9` on Windows 11 (confirming no `.tar.gz` issue, or falling back to `red-blox/zap@0.6.29`); `sync-packages.ps1` + `luau-lsp 1.70.1` strict check on `Vide 0.4.1` + `vide-charm` + `Blink` (locking solver flag); `lune` `frktest` + `darklua process` `__STUDIO_DEV__ = false` strip; `UiStoryMounter` + `screen_capture`.
   - *Performance & QA*: Studio `PluginSecurity` test of `settings().Rendering.EnableFRM` / `EditQualityLevel` and `ScriptProfilerService` JSON capture; live `video_capture(datamodel_type: "Client")` + `subagent("screen_capture")` check (including unfocused Windows 11 behavior); `WorldAuditCore.luau` dual execution in Lune (`~20 ms`) and Studio Edit.
   - *Antigravity Hooks & Subagents*: Log live Windows 11 `PreToolUse`/`PostToolUse` `toolCall.name` payloads (`write_file`/`edit_file` vs `write_to_file`/`replace_file_content`), confirm `<40 ms` Node hook execution, and verify `agents/*.md` runs cleanly with `tools:` omitted + `inheritMcp: false`.

### Phase 2 — Author & Validate the Devkit Plugin (`plugins/roblox-devkit/`)

1. Author `plugin.json`, `mcp_config.json`, `hooks.json`, the 4 Node.js hook scripts, `rules/{AGENTS,luau-standards,rojo-config}.md`, all 8+2 skills + `references/` (with pinned Context7 IDs and `get_roblox_skill` delegation), and the 5 declarative subagents in `agents/*.md`.
2. Build `scripts/validate-plugin.mjs` and verify zero errors (plus `agy plugin validate --strict` if available and Antigravity Settings → Customizations inspection).

### Phase 3 — Scaffold & Verify the Starter Kit (`starter-kit/`) & Asset Utilities

1. Author `scripts/assets/{gen_particle_flipbook,master_audio,normalize_pbr}.py` (PEP 723 `uv run`), `scripts/new-mvp.ps1`, and all `starter-kit/` configs (`rokit.toml`, `wally.toml`, `asphalt.toml`, `blink.blink`, `default.project.json`, `build.project.json`, `darklua.release.json`, `.luaurc`, `selene.toml`, `stylua.toml`, `.agents/plugins.json`).
2. Port, bug-fix, and decouple the reusable `roblox-game` perf core (`PerfMonitor`, `PerfBudget`, `PerfUtil`, `LightingCullMath`, `StudioBridge`, `PerfService`, `PerfController`, `LightingCullController`, `WorldBuildUtil`) and implement the remaining `Devkit/` modules (`WorldAuditCore`, `LightingPresets`/`LightingController`, `VfxCatalog`/`VfxController`/`JuiceService`, `AudioSprites`/`AudioController`, `AnimBridge`/`ProceduralRig`, `DataService`, `TriggerZone`, `Theme`, `UiStoryMounter`, `init.server`/`init.client`).
3. Author `scripts/{verify,sync-packages,build-release}.ps1`, `scripts/perf/{audit_hotloops,audit_rbxl,audit_world_studio,qa_tour}.luau`, sample `*.story.luau` **UI Story**, and Lune `frktest` unit tests — verifying `scripts/verify.ps1` and `scripts/build-release.ps1` pass cleanly.

### Phase 4 — End-to-End Day-0 Sandbox MVP Dry-Run

1. Run `scripts/new-mvp.ps1` to generate a throwaway sandbox MVP outside `roblox-devkit`, run `/roblox-kickoff`, and execute a full mini vertical slice (1 Blender **Modular Kit** room + **Layout Spec**, `DayClear`/`Night` lighting switch, 1 VFX burst, 1 **Audio Sprite** SFX, 1 procedural + published animation, 1 `Vide` **UI Story**, Tier 1–3 QA gates, and release Darklua `.rbxl` build) to confirm zero friction before starting the first real **1-Week MVP**.
