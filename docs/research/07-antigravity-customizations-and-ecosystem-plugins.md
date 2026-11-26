# Research: Antigravity Customizations, Ecosystem Plugins & Matt Pocock Workflow Integration

- **Ticket**: [07-antigravity-customizations-and-ecosystem-plugins.md](../../.scratch/fast-roblox-env/issues/07-antigravity-customizations-and-ecosystem-plugins.md)
- **Scope**: Designing the `roblox-devkit` **Devkit Plugin** (packaging, rules, skills, hooks, subagents, **Connector** registration), auditing Antigravity Marketplace & installed plugins under the strictly \$0 constraint, and integrating Matt Pocock's planning/delivery workflow for a **1-Week MVP** on Windows 11.
- **Primary Sources Verified**:
  - Official live Antigravity documentation (`https://antigravity.google/docs/{customization-discovery,plugins,build-plugins,rules,skills,hooks,mcp,subagents,dynamic-workflows}.md`, fetched from `https://antigravity.google/llms.txt`)
  - Local Antigravity built-in specs (`C:/Users/Ivan/.gemini/antigravity/builtin/skills/agy-customizations/{SKILL.md,docs/*.md}`, `.../plugin/SKILL.md`, `.../run-workflow/SKILL.md`)
  - Local workstation configs & installed plugins (`C:/Users/Ivan/.gemini/config/{config.json,mcp_config.json,plugins/*}`, `C:/Users/Ivan/AppData/Local/Roblox/mcp.bat`)
  - Reference project plugin (`C:/Users/Ivan/Projects/roblox-game/{AGENTS.md,.agents/plugins/roblox-dev/*}`)
  - Matt Pocock skills (`C:/Users/Ivan/.gemini/config/skills/{writing-for-agents,ask-matt,wayfinder,to-spec,to-tickets,implement,implement-spec,tdd,code-review,retro,setup-matt-pocock-skills}/*`)
  - Live tool verification (`search_marketplace`, `context7_context7/resolve-library-id`, `https://ai.google.dev/gemini-api/docs/pricing.md.txt`, `https://raw.githubusercontent.com/upstash/context7/master/README.md`)

---

## Executive Verdict

1. **Package `roblox-devkit` once and link per-game via `.agents/plugins.json`**: Keep the canonical **Devkit Plugin** in `C:/Users/Ivan/Projects/roblox-devkit/plugins/roblox-devkit/` and ship a 7-line `.agents/plugins.json` (using an absolute path, since Antigravity does not expand `~` in manifests) inside the **Starter Kit**. This activates Roblox rules, skills, hooks, subagents, and **Connectors** automatically in every Roblox workspace without leaking into non-Roblox projects or drifting across copied folders.
2. **Eliminate MCP duplication by making the Devkit Plugin the sole owner of Roblox Connectors**: Forensic inspection proves `Roblox_Studio` (global `~/.gemini/config/mcp_config.json`) and `roblox-dev_studio` (project plugin `mcp_config.json`) both loaded simultaneously because plugin MCP keys namespace as `<plugin-name>_<server-key>`. Move `Roblox_Studio` out of global config into `roblox-devkit/mcp_config.json` (`roblox-devkit_studio` + `roblox-devkit_blender`), mark only 3–4 hot tools `"eager": true`, and keep the rest lazy-loaded.
3. **Protect context budget via 3 tiers (`rules/AGENTS.md` < 30 lines, `glob` rules, 8 focused discipline skills + `hooks.json`)**: Reserve `rules/AGENTS.md` for universal cross-turn invariants, move Luau/Rojo conventions into `trigger: glob` rules, split `roblox-dev-loop` into 8 model-invoked discipline skills (+ user-invoked `disable-model-invocation: true` sprint skills at 0 context load), and enforce safety/formatting/verification deterministically via `hooks.json` (`PreToolUse`, `PostToolUse`, `SessionStart`, `Stop`).
4. **Use declarative plugin subagents (`agents/*.md`) and `/run-workflow` for disk parallelism, but serialize all Studio mutations**: Antigravity supports plugin-bundled `agents/<name>.md` and Python `/run-workflow` scripts on **all plans** (unlike `/boost` and `/teamwork`, which require paid plans). Run pure-disk Luau/Lune tasks in parallel Git worktrees (`inheritMcp: false`), while serializing Roblox Studio MCP world edits and playtests behind a single checkout.
5. **Marketplace has zero \$0 Roblox/Blender/audio plugins; keep `context7`, disable `mobbin` & `gemini-api` by default**: `search_marketplace` returned no Roblox, Luau, Blender, or audio plugins (`Unity` is out of scope; `Meshy` requires paid credits). Among installed plugins, `context7` is **verified live** to index `Vide`, `Fusion`, `React-Lua`, `Charm`, `Blink`, `ProfileStore`, `Jecs`, `Lune`, `Rojo`, and `luau-lsp` at \$0 (1,000 calls/month free tier). `mobbin` explicitly requires a paid plan; `gemini-api` image/music/video models are all paid-only (only `gemini-3.8-flash-tts` has a free tier on an unbilled key, with high env-var billing hazard); `canva` gates transparent PNGs behind Pro.
6. **Adapt Matt Pocock's flow with 3 Roblox-specific bridges**: Default 1-Week MVPs to `/grill-with-docs` → `/to-spec` → `/to-tickets` (reserving `/wayfinder` for genuinely foggy architecture), split `/tdd` seams into **Lune Unit Seams** vs **Studio Playtest Seams**, tag tickets `code-only` vs `studio-world` so `/implement-spec` never races `game.rbxl`, and place explicit **Human Visual Sign-Off** checkpoints at milestone phase boundaries.

---

## 1. Plugin Packaging, Loading Priority & Eliminating MCP Duplication

### 1.1 Antigravity Discovery & Precedence Rules

From `https://antigravity.google/docs/customization-discovery.md` and `https://antigravity.google/docs/plugins.md`:

- **Two standard roots**: Workspace (`.agents/` walking upward from CWD to `.git` root; subfolders below workspace root are **not** scanned) and Personal/Global (`~/.gemini/config/`).
- **One-level scan depth**: Antigravity scans `plugins/`, `skills/`, `rules/`, and `agents/` **one level deep**. Nested items are silently skipped unless named in a manifest (`plugins.json`, `skills.json`, `rules.json`, `agents.json`).
- **Priority order (highest to lowest)**:
  1. Repository personal dir (if `.gemini/config.json` sets `personal_customization_dir`)
  2. Workspace (`.agents/` + `.agents/*.json` manifests)
  3. Personal global (`~/.gemini/config/` + personal manifests)
  4. Built-in customizations
- **Deduplication & collision behavior**:
  - **Plugin `name`** (`plugin.json`): Global unique namespace (`^[a-z0-9]+(-[a-z0-9]+)*$`). Per `plugin/SKILL.md` (lines 170–172), if two discovered plugins share the same `name`, **the first discovered wins and the second is silently dropped**.
  - **Plugin skills**: Namespaced automatically as `<plugin>:<skill>` (`customization-discovery.md` line 186), so they never collide with global skills (such as Matt Pocock's `~/.gemini/config/skills/*`).
  - **Rules**: Cumulative rather than overriding — every discovered rule loads and deduplicates only by resolved file path (`rules.md` line 13).
  - **Plugin MCP servers**: Always prefixed as `<plugin-name>_<server-key>` (`build-plugins.md` line 315; confirmed locally by `context7_context7`, `mobbin_mobbin`, `gemini-api_gemini-api-docs`, and `roblox-dev_studio`).
- **Manifest path caveat (`customization-discovery.md` line 126)**: Antigravity **does not expand `~`** inside `plugins.json` / `skills.json` / `rules.json` / `agents.json` (contradicting the older local offline note in `agy-customizations/docs/json_configs.md` line 92). Always use explicit absolute paths (e.g., `C:/Users/Ivan/Projects/roblox-devkit/plugins`) or workspace-relative paths. Wildcards (e.g. `roblox-*`) are not supported in `include_only` / `exclude`.

### 1.2 Forensic Root Cause: `Roblox_Studio` vs `roblox-dev_studio` Duplication

Inspecting the actual local files explains the exact duplication observed in `C:/Users/Ivan/Projects/roblox-game`:

| Source File | Declared Server Key | Runtime Server Name | Command Spawned |
| --- | --- | --- | --- |
| `C:/Users/Ivan/.gemini/config/mcp_config.json` (global) | `"Roblox_Studio"` | `Roblox_Studio` | `cmd.exe /c "cd /d %LOCALAPPDATA%\Roblox && .\mcp.bat"` |
| `C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/mcp_config.json` (project plugin) | `"studio"` (in plugin `"roblox-dev"`) | `roblox-dev_studio` | `cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"` |

- **Why both ran**: Because Antigravity namespaces the plugin server to `roblox-dev_studio`, its name never collided with global `Roblox_Studio`. Both connected simultaneously, launching duplicate `StudioMCP.exe` processes (`C:/Users/Ivan/AppData/Local/Roblox/mcp.bat` invokes `"C:\Users\Ivan\AppData\Local\Roblox\Versions\version-8d7a1009c17e4ff8\StudioMCP.exe" %*` with a registry fallback, so `cd /d` was unnecessary).
- **Direct proof in `C:/Users/Ivan/.gemini/config/config.json` (lines 106–111)**: Global permission grants fragmented across both servers (`mcp(roblox-dev_studio/list_roblox_studios)`, `mcp(roblox-dev_studio/get_studio_state)` alongside `mcp(Roblox_Studio/list_roblox_studios)`, `mcp(Roblox_Studio/search_game_tree)`, `mcp(Roblox_Studio/inspect_instance)`), and every turn inside `roblox-game` carried **64 Studio tool listings** instead of 32.

### 1.3 Recommended Distribution & MCP Architecture

| Distribution Option | Pros | Cons | Verdict |
| --- | --- | --- | --- |
| **A. Linked via `.agents/plugins.json`** pointing to `C:/Users/Ivan/Projects/roblox-devkit/plugins` | Single source of truth; edits to `roblox-devkit` update every 1-Week MVP immediately; zero pollution in non-Roblox workspaces; zero manual toggling | Machine-local absolute path in `.agents/plugins.json` (fine for solo local dev; easily updated on another PC) | **Recommended** |
| **B. Global plugin** (`~/.gemini/config/plugins/roblox-devkit/`) | Works without `.agents/plugins.json` | Always-on rules, hooks, and Studio/Blender MCP servers fire in every non-Roblox repo unless toggled off manually | Avoid |
| **C. Copied per project** (`.agents/plugins/roblox-devkit/`) | Self-contained repo | Immediate drift across MVPs; retro fixes in Game 2 don't reach Game 1 or Starter Kit | Avoid |

**Exact packaging layout in `roblox-devkit`**:
```text
C:/Users/Ivan/Projects/roblox-devkit/
└── plugins/
    └── roblox-devkit/                 # Unique name (no collision with legacy "roblox-dev")
        ├── plugin.json                # "$schema": "https://antigravity.google/schemas/v1/plugin.json"
        ├── README.md                  # Human-facing setup & troubleshooting (never read by agent)
        ├── assets/logo.svg            # Optional 1:1 square icon (>=128x128, 10% padding)
        ├── mcp_config.json            # Sole owner of studio + blender MCP servers
        ├── hooks.json                 # MUST live at plugin root (not hooks/hooks.json)
        ├── rules/
        │   ├── AGENTS.md              # Ultra-lean always-on invariants (<30 lines)
        │   ├── luau-standards.md      # trigger: glob ("src/**/*.luau, tests/**/*.luau")
        │   └── rojo-config.md         # trigger: glob ("default.project.json, rokit.toml, ...")
        ├── skills/
        │   └── <skill-name>/          # SKILL.md + references/ + scripts/
        ├── agents/
        │   └── <agent-name>.md        # Declarative specialist subagents
        └── scripts/
            └── hooks/                 # Fast cross-platform hook runners (Node/Python)
```

**Starter Kit `.agents/plugins.json`** (cloned into every new 1-Week MVP):
```json
{
  "entries": [
    {
      "path": "C:/Users/Ivan/Projects/roblox-devkit/plugins",
      "include_only": ["roblox-devkit"]
    }
  ]
}
```

**Single-Owner MCP Policy & `mcp_config.json` Tuning** (per `https://antigravity.google/docs/mcp.md`):
- **Remove `Roblox_Studio` from `~/.gemini/config/mcp_config.json`** (per `plugin/SKILL.md` lines 184–190, warn the user before moving it because server lifecycle ties to the plugin). Declare `studio` (and `blender` once Ticket 08 selects the server) solely in `plugins/roblox-devkit/mcp_config.json` → runtime names `roblox-devkit_studio` and `roblox-devkit_blender`.
- **Exploit Lazy vs. Eager tool loading (`mcp.md` lines 189–238)**:
  - All MCP tools default to **lazy** (schema cached to `~/.gemini/antigravity/mcp/<serverName>/<toolName>.json`; invoked via `call_mcp_tool`), saving thousands of tokens per turn.
  - Set `"eager": true` **only** on the 4 highest-frequency Studio tools used on almost every playtest/build turn (`execute_luau`, `get_studio_state`, `start_stop_play`, `get_console_output`) so they invoke in 1 turn without a `read_file` schema lookup.
  - Keep the other ~28 Studio tools (`generate_mesh`, `generate_texture`, `generate_scene`, `insert_asset`, `search_asset`, `screen_capture`, `video_capture`, etc.) **lazy**.
  - Use `"disabledTools"` to hide unused noise tools (e.g., `submit_feedback`), and set `"timeoutSeconds": 600` on servers that run long Blender renders or Studio asset generation (`mcp.md` lines 159–187; default is 180s/call, 300s/connect).
- **Consolidate permissions**: Grant `mcp(roblox-devkit_studio/*)` (or explicit non-destructive allowlist while gating `save_place` and `open_cloud_invoke` via `PreToolUse` hook).
- **Validation**: Official CLI validator is `agy plugin validate --strict ./plugins/roblox-devkit` (`build-plugins.md` line 516). Note that `agy` CLI is **not currently installed on PATH** on this Windows 11 PC; inspect loaded components and token counts via Antigravity App **Settings → Projects → Customizations** (`customization-discovery.md` lines 192–200) or install `agy` CLI to wire validation into `roblox-devkit` checks.

---

## 2. Context Budget, Modular Skills, Rules & Lifecycle Hooks

### 2.1 Antigravity Budgets & Writing-for-Agents Principles

- **Hard Antigravity budgets** (`https://antigravity.google/docs/rules.md` lines 142–148):
  - **24 KB (24,000 bytes)** per-file cap on any rule (after `@[label](path)` expansion), truncated on line boundaries.
  - **20,000-token** aggregate budget across all global + `always_on` rules (over-budget rules demote to path pointers). Skills, subagents, and MCP declarations share a separate customization budget.
- **Audit of `roblox-game` plugin bloat & leakage**:
  - `C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/rules/AGENTS.md` (32 lines) is well-structured, **but** duplicates several procedures already in `skills/roblox-dev-loop/SKILL.md` (single-source-of-truth violation per `writing-for-agents/SKILL.md` line 78).
  - `roblox-dev-loop/SKILL.md` line 68 leaked a game-specific attribute (`IV_ForceFirstPerson`) from *Don't Make a Sound* into a supposedly reusable plugin skill, and `roblox-game/AGENTS.md` grew dense with game-specific performance and rig details.
- **Partitioning discipline** (combining `writing-for-agents/SKILL.md`, `SKILL-MECHANICS.md`, `retro/SKILL.md`, and `rules.md`):
  1. **Implementation agents have the highest context pressure; review agents have the lowest** (`retro/SKILL.md` lines 31–35). Put judgement-call coding standards in Starter Kit's `CODING_STANDARDS.md` (read ONLY by `/code-review`), NOT in always-on `AGENTS.md`.
  2. **Mechanical rules belong in deterministic checks/hooks, not prose** (`retro/SKILL.md` line 19). If `scripts/verify.ps1` or `hooks.json` enforces `--!strict`, `stylua`, `selene`, `PerfMonitor` wrapping, or `.rbxl` size limits, don't repeat paragraphs of prose telling the agent to remember them.
  3. **Cache only unwritten traps** (`writing-for-agents/SKILL.md` line 79). Leave directory layout and script flags to the filesystem/`--help`; document only gotchas the environment does not confess (like `StudioBridge` cross-VM isolation and `luau-lsp` union widening).
  4. **Positive phrasing over negation** (`writing-for-agents/SKILL.md` line 74). State the target behavior directly, reserving prohibitions for hard safety guardrails paired with the positive path.

### 2.2 Target 4-Layer Context Partition for `roblox-devkit`

| Layer | Location | Trigger / Load Cost | Exact Responsibility |
| --- | --- | --- | --- |
| **Always-on Plugin Rules** | `plugins/roblox-devkit/rules/AGENTS.md` | Always on (~25 lines, ~400 tokens) | 4 universal invariants only: (1) Hybrid Rojo-owns-`src/` vs Studio-owns-`game.rbxl` boundary, (2) Mandatory autonomous verify+playtest loop (1–3 batched MCP scripts), (3) Strictly \$0 & external-action approval gate, (4) Pointers to workspace `GLOSSARY.md`, `CODING_STANDARDS.md`, `scripts/verify.ps1` |
| **Glob-Triggered Plugin Rules** | `plugins/roblox-devkit/rules/luau-standards.md`<br>`plugins/roblox-devkit/rules/rojo-config.md` | **0 tokens** until matching file enters context (`globs` MUST be comma-separated string, e.g. `"src/**/*.luau, tests/**/*.luau"` — YAML arrays or missing frontmatter silently discard the rule per `rules.md` lines 45, 63!) | `luau-standards.md`: `--!strict`, `require("./...")`, `StudioBridge.expose`, `PerfMonitor` loop wrapping, `luau-lsp` union-narrowing gotcha.<br>`rojo-config.md`: Never map `Workspace` in `default.project.json`, `.rbxl` 50 MB guardrail, Rokit/Wally/Pesde pin rules |
| **Workspace-Specific Rules & Review Standards** | `<game>/AGENTS.md`<br>`<game>/CODING_STANDARDS.md` | `AGENTS.md` always on (<15 lines: tracker, game invariants, protected visual invariants); `CODING_STANDARDS.md` **0 tokens** during implementation (loaded only during `/code-review`) | Game-specific invariants (e.g., first-person rig rules, game-specific visual invariants), local issue tracker pointer, domain glossary pointer |
| **Model-Invoked Discipline Skills** | `plugins/roblox-devkit/skills/<name>/SKILL.md` (+ `references/`, `scripts/`) | Only `name` + crisp 1-sentence `description` (~30 tokens/skill × 8 = ~240 tokens total); full body + `references/` loaded strictly on demand | 8 branch-isolated runbooks (table below), each `SKILL.md` < 100 lines with bulky presets, Context7 library IDs, and checklists pushed down to `references/` |
| **User-Invoked Sprint Skills** | `plugins/roblox-devkit/skills/<name>/SKILL.md` with `disable-model-invocation: true` | **0 tokens** always-on (`SKILL-MECHANICS.md` line 10; `build-plugins.md` line 310) | Human-triggered ceremony flows: `/roblox-kickoff` (Day 0 Starter Kit init), `/roblox-signoff` (milestone visual sign-off pack) |

**Recommended Discipline Skill Map** (exact internals finalized after Tickets 08–12 lock each discipline's **Toolchain**):

| Skill Name | Invocation | Trigger Branch (Leading Words) | Disclosed `references/` / `scripts/` |
| --- | --- | --- | --- |
| `roblox-dev-loop` | Model + User | Implementing Luau features, Rojo sync, batched Studio playtest, console error auto-fix | `references/studio-bridge-patterns.md`, `references/playtest-gotchas.md` |
| `roblox-world-build` | Model + User | Map layout, modular kits, terrain sculpting, Blender 3D mesh/PBR export & Studio import | `references/modular-kit-rules.md`, `references/blender-export-spec.md` |
| `roblox-lighting-vfx` | Model + User | Atmospheric lighting, `MaterialVariant` PBR, particles, beams, post-FX, hero-shadow tiering | `references/lighting-presets.md`, `references/vfx-budgets.md` |
| `roblox-animation-rig` | Model + User | R15/custom rigs, IK/procedural motion, `KeyframeSequence`, Blender animation export | `references/rig-constraints.md` |
| `roblox-audio-sfx` | Model + User | Spatial audio, verified `rbxasset://sounds/` bank, FFmpeg/procedural SFX processing | `references/local-sound-bank.md`, `scripts/normalize-sfx.ps1` |
| `roblox-ui-hud` | Model + User | Reactive Luau UI (`Vide`/`Fusion`), desktop + mobile HUD responsiveness, Context7 IDs | `references/ui-framework-context7.md`, `references/mobile-hud-rules.md` |
| `roblox-perf-qa` | Model + User | Static world audit, `PerfController` benchmark, desktop/mobile budgets, visual capture QA | `references/perf-budgets.md` |
| `roblox-asset-scrub` | Model + User | Scrubbing Creator Store / external `.rbxm` / `.fbx` assets for malicious scripts & mesh hygiene | `references/scrub-checklist.md` |
| `roblox-kickoff` | User only (`disable-model-invocation: true`) | Day 0 MVP bootstrap from Starter Kit + Matt Pocock setup | — |
| `roblox-signoff` | User only (`disable-model-invocation: true`) | Generating milestone Human Visual Sign-Off checklist + before/after screenshot packet | — |

### 2.3 Antigravity Lifecycle Hooks (`hooks.json`): Exact Capabilities & Windows Caveats

From `https://antigravity.google/docs/hooks.md`, `https://antigravity.google/docs/build-plugins.md` (lines 457–498), and `agy-customizations/docs/hooks.md`:

- **Exact placement**: Native plugins **must** place `hooks.json` directly at `<plugin-root>/hooks.json` (NOT `hooks/hooks.json`; `agy-customizations/docs/plugins.md` lines 61–70).
- **Execution model & critical limitations**:
  - Only `"type": "command"` is supported; hooks execute **synchronously** and block the agent loop (`agy-customizations/docs/hooks.md` lines 428–429).
  - On Windows, commands run via **`cmd /c`** with process `cwd` = `<plugin-root>` (while JSON `stdin` provides `cwd` = agent workspace directory, plus `PLUGIN_ROOT` and `PLUGIN_DATA` env vars).
  - **Fail-open behavior**: Non-zero exit codes are logged as errors and **ignored** (`build-plugins.md` line 461). Hook scripts MUST exit `0` and emit valid camelCase JSON to `stdout`.
  - **`PostToolUse` output limitation**: `PostToolUse` receives `toolCall` (`name`, `args`) and `error` — **NOT** the tool's output — and expects `{}` on `stdout`. It cannot inject messages directly back to the model; use it for silent fast side-effects (auto-formatting, writing dirty markers to `${PLUGIN_DATA}`).
  - **Preventing `Stop` hook loops**: Always inspect `continuationActive` (and `terminationReason === "NO_TOOL_CALL"` and `fullyIdle === true`) in `Stop` hook input (`agy-customizations/docs/hooks.md` lines 388–395) so a `Stop` hook never traps the agent in an infinite continuation loop.
  - **Performance caveat on Windows 11**: Launching `powershell.exe` on every `PreToolUse`/`PostToolUse` adds ~200–400 ms per tool call. Author hook scripts in **Node.js** (`node ./scripts/hooks/...`) or **Python** (whichever fast interpreter is guaranteed on PATH) for <40 ms execution.
  - **Tool-name matcher caveat**: `hooks.md` documents `write_to_file` / `replace_file_content` / `multi_replace_file_content`, whereas Antigravity App 2.0 also invokes `write_file` / `edit_file`. Match both via regex alternation until verified in a live Windows spike.

**High-Value Hooks Blueprint for `plugins/roblox-devkit/hooks.json`**:

| Hook Group | Event & Matcher | Action | Concrete Value |
| --- | --- | --- | --- |
| `env-probe` | `SessionStart` (flat array, runs once) | Check `rokit`/`rojo`/`lune`/`selene`/`stylua`/`luau-lsp`/`blender` presence & whether `rojo serve` port 34872 is listening; inject a 2-line `systemMessage` | Eliminates repeated environment probing turns; zero per-turn latency |
| `safety-gate` | `PreToolUse` (`"call_mcp_tool\|mcp_.*\|run_command\|edit_file\|write_file\|replace_file_content\|write_to_file"`) | Return `{"decision": "force_ask", "reason": "..."}` on `save_place` (cloud places), `open_cloud_invoke` publish calls, paid `gemini-api` media commands (`image`/`video`/`music`), `git push --force`, or adding `"Workspace"` into `default.project.json` | Deterministic enforcement of strictly \$0 + external-action + Rojo boundary guardrails |
| `luau-post-edit` | `PostToolUse` (`"edit_file\|write_file\|replace_file_content\|multi_replace_file_content\|write_to_file"`) | If edited path ends in `.luau`: run fast `stylua` on that single file (optional, <50ms) and touch `${PLUGIN_DATA}/dirty-<workspaceHash>.flag`; clear flag on successful `verify.ps1` `run_command` | Zero-drift formatting + tracks unverified Luau edits silently |
| `verify-before-stop` | `Stop` (flat array) | If `!continuationActive && fullyIdle && terminationReason === "NO_TOOL_CALL"` and dirty flag exists for current workspace: return `{"decision": "continue", "reason": "Luau files changed since last verify.ps1. Run scripts/verify.ps1 before reporting completion."}` | Guarantees static/Lune checks never get skipped before finishing, with zero overhead on non-code turns |

---

## 3. Specialist Subagents & Parallel Orchestration

### 3.1 Declarative Plugin Subagents (`agents/<name>.md`)

Confirmed from `https://antigravity.google/docs/subagents.md`, `https://antigravity.google/docs/build-plugins.md` (lines 380–426), and a live installed example (`C:/Users/Ivan/.gemini/config/plugins/firebase/agents/firestore-rules-author.md`):

- Antigravity plugins natively bundle custom subagents as `<plugin-root>/agents/<agent-name>.md` (or `agents/<agent-name>/agent.md`).
- Supported YAML frontmatter fields:
  - `name` (required), `description` (required)
  - `model`: `"inherit"` | `"flash_lite"` | `"flash"` | `"pro"`
  - `mainAgent` (default `true`): selectable as primary session agent
  - `subagent` (default `true`): invocable via `invoke_subagent` and `run_workflow` (`type_name`)
  - `tools`: allowlist of built-in tools (omitting inherits all tools; `send_message` always included)
  - `commandExecutionPolicy`: `"off"` | `"auto"` | `"eager"` | `"sandbox"`
  - `skills`: skill paths loaded by this agent
  - `mcpServers`: agent-specific MCP servers
  - `inheritMcp` / `inheritCustomizations` (default `true`): **crucial lever** — setting `inheritMcp: false` strips heavy MCP schemas from pure-code subagents!
- **CRITICAL KNOWN BUG (`subagents.md` line 57)**: *"Specifying an unmapped or misspelled tool name in the `tools` list may cause the subagent process to hang during execution."* Until validated on this build, **omit `tools:`** on write-capable subagents (relying on `inheritMcp: false` and clear prompts) or test exact built-in names in a dedicated spike before committing them.
- **Distinction from Roblox Studio's internal `subagent` MCP tool** (`C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/subagent.json`): Roblox Studio's MCP server exposes its own tool named `subagent` (`subagent_type`: `explore`, `playtest`, `screen_capture`, `unit_test`) which executes inside Studio's backend. Keep the terminology separate: Antigravity subagents (`invoke_subagent` / `agents/*.md`) orchestrate Antigravity sessions; Roblox Studio's `subagent` MCP tool is only a specialized Studio-side playtest/explore helper.

### 3.2 Recommended `roblox-devkit` Specialist Subagents

| Agent File (`agents/*.md`) | Model | `inheritMcp` | `mainAgent` | Purpose |
| --- | --- | --- | --- | --- |
| `luau-implementer.md` | `inherit` | `false` | `false` | Pure disk-only Luau/Rojo/Lune TDD worker; safe for parallel `workspace: "branch"` worktrees with zero MCP schema bloat |
| `asset-scrubber.md` | `flash` | `true` | `false` | Cheap/fast inspector for Creator Store models & `.fbx`/`.rbxm` imports (scripts, `require(<id>)`, `getfenv`/`loadstring`, tri counts, `CollisionFidelity`) |
| `perf-auditor.md` | `inherit` | `true` | `true` | Runs `audit_world.luau`, `PerfController.runBenchmark()`, hot-loop & hero-shadow light audits vs `docs/perf/baseline.md` |
| `playtest-qa.md` | `inherit` | `true` | `true` | Runs batched Server/Client `execute_luau` assertions, console log audit, Studio Playtest Agent (`subagent`), and visual capture checks |
| `blender-artist.md` *(if Ticket 08 adopts Blender MCP)* | `inherit` | `true` | `true` | Isolated 3D asset/PBR/rig generation & `.fbx`/`.glb` export without cluttering gameplay context |

### 3.3 Parallelism Matrix & Plan Availability ($0 Check)

From `https://antigravity.google/docs/subagents.md` (lines 149–171) and `https://antigravity.google/docs/dynamic-workflows.md` (line 9):

| Mechanism | Plan Requirement | Safe Parallel Scope in Roblox | Must Serialize (Singleton Lock) |
| --- | --- | --- | --- |
| **`invoke_subagent`** (single or multi) | **All plans (\$0 OK)** | Code-only `src/` slices (`workspace: "branch"`), parallel `/code-review` (Standards + Spec), asset scrubbing, headless Blender CLI batch exports | Live **Roblox Studio MCP** mutations (`game.rbxl`, `start_stop_play`, `Rojo serve`), single GUI **Blender MCP** instance |
| **`/run-workflow`** (`parallel()` + `pipeline()`) | **All plans (\$0 OK)** (includes bundled Python runtime!) | Repeatable multi-phase pipelines: e.g., `phase("Static Audit")` (`parallel` `flash` module checks) → `phase("Studio QA")` (`pipeline` serialized `perf-auditor` + `playtest-qa`) → JSON verdict; or batch asset optimization | Any phase touching live Roblox Studio MUST use `pipeline()` (1 agent at a time) |
| **`/swarm`** | **All plans (\$0 OK)** | Broad features needing live peer interface agreement (e.g., Gameplay Coder + UI Builder + Verifier sharing contracts on the board) | Only ONE swarm worker may hold the Studio MCP lock at a time |
| **`/boost` & `/teamwork`** | **Paid plans only** | **Do not depend on** in `roblox-devkit` workflows (violates strictly \$0 portability) | N/A |

---

## 4. Marketplace & Existing Installed Plugins Audit (Strictly \$0)

### 4.1 Antigravity Marketplace Audit (`search_marketplace`)

Queried `search_marketplace(kind="all", limit=15)` across 12 targeted keywords (`roblox`, `game dev`, `blender`, `3d`, `audio`, `gamedev`, `luau`, `shader`, `sound`, `asset`, `texture`, `game`). **Zero official or partner Marketplace plugins exist for Roblox, Luau, Blender, or game audio.** Only 3 tangentially related plugins appeared — all disqualified:

| Marketplace Entry | ID | Verdict | Reason |
| --- | --- | --- | --- |
| **Unity** | `antigravity-plugins-partners/plugin/unity` | **Exclude** | Non-Roblox engine (Out of scope) |
| **Meshy** | `antigravity-plugins-partners/plugin/meshy` | **Exclude** | Consumes paid Meshy credits (violates strictly \$0; Roblox Studio already offers free `generate_mesh`) |
| **Robotics** | `antigravity-plugins-official/plugin/robotics` | **Exclude** | MuJoCo / SimReady robotics tooling, unrelated to Roblox |

### 4.2 Installed Workstation Plugins Audit (`C:/Users/Ivan/.gemini/config/config.json`)

| Installed Plugin | Current State | \$0 Compliance | Verified Roblox Utility | Action |
| --- | --- | --- | --- | --- |
| **`context7`** (`mcp.context7.com/mcp`) | **Enabled** | **YES — \$0 Free Plan**: 1,000 API calls/mo (+20 daily bonus calls on cap; hard 429 block, zero overage charges). Anonymous works immediately; free API key at `context7.com/dashboard` raises hourly throttle (`upstash/context7` README + `context7.com/plans`). | **High value — verified live** via `resolve-library-id`: indexes **all** major Roblox/Luau frameworks & tools (table below). | **KEEP ENABLED**. Pin exact Context7 library IDs in Devkit Plugin `references/` to save `resolve-library-id` round-trips. |
| **`mobbin`** (`api.mobbin.com/mcp`) | **Enabled** | **NO — Paid Only**. Installed primary source (`mobbin/skills/best-practices/references/introduction.md` line 34): *"The Mobbin MCP requires a paid Mobbin plan."* (Pro starts at \$10/mo yearly). | **Low fit even if paid**: Indexes consumer iOS/Android/Web SaaS apps, not 3D Roblox HUDs. Currently wastes 8 MCP tool listings + 4 skill descriptions every turn. | **DISABLE** via `[mobbin](customization://mobbin)` to reclaim context budget. |
| **`gemini-api`** (`gemini-api-docs` MCP + 4 skills) | **Enabled** (`2` **eager** MCP tools!) | **HIGH BILLING HAZARD**. Per `https://ai.google.dev/gemini-api/docs/pricing.md.txt`: **ALL** image (`gemini-nano-banana-2.1`, `gemini-3.1-flash-image`, `gemini-3-pro-image`, `gemini-2.5-flash-image`), music (`lyria-3.5`, `lyria-3`), video (`gemini-omni-1.2-flash`), and world (`genie-4`) models are **Paid Only** (`Free Tier: Not available`). **Exception**: `gemini-3.8-flash-tts` / `gemini-3.8-flash-lite-tts` / `gemini-2.5-flash-preview-tts` have `Free of charge` input & output on an **unbilled** Google AI Studio key (data may be used to improve products). `gemini-api-cli/SKILL.md` line 25 warns an exported `GEMINI_API_KEY` silently bills whichever GCP project owns it. | **Not usable for textures, music, or video at \$0** (use Roblox Studio's free `generate_texture` / `generate_material` / `generate_mesh` + local open-source tools). Narrow optional niche: `gemini-3.8-flash-tts` for NPC voice lines *only* with an unbilled AI Studio key. | **DISABLE by default** during Roblox sprints (removes 2 eager MCP schemas + 4 skills + accidental billing risk); re-enable *only* for explicit unbilled TTS voice-line passes guarded by `PreToolUse` hook. |
| **`canva`** (`mcp.canva.com/mcp`) | **Disabled** | **Partial Free Tier**: Canva Free connects to MCP, **but** transparent PNG exports (required for Roblox HUD icons/sprites/decals), `resize-design`, and Brand Templates require **Canva Pro**, and Canva Free caps AI generation (~20 uses/mo). | Narrow niche only: opaque 16:9 game thumbnails or square game icons. Cannot export transparent UI decals at \$0. | **KEEP DISABLED** by default; use local \$0 tools (Blender renders, Python Pillow, Inkscape/SVG) for transparent HUD assets. |
| **`chrome-devtools-plugin`** | **Disabled** | **YES — Free (Apache-2.0)** | **None**: Roblox Studio is a native desktop app, and Antigravity's built-in `browser` subagent already covers web docs/Creator Hub. | **KEEP DISABLED**. |
| **`firebase`, `gcalendar`, `gdocs`, `gdrive`, `gmail`** | **Disabled** | N/A | None for local Roblox dev. | **KEEP DISABLED**. |
| **`swarm`** (built-in) | **Enabled** | **YES — All plans** | Useful when broad MVP tracks benefit from peer coordination. | **KEEP ENABLED**. |

**Live-Verified Context7 Coverage for Roblox / Luau Ecosystem** (tested directly via `context7_context7/resolve-library-id`):

| Library / Tool | Canonical Context7 Library ID | Snippets | Reputation / Benchmark |
| --- | --- | --- | --- |
| **Vide** (reactive UI) | `/littensy/vide` or `/centau/vide` or `/websites/centau_github_io_vide` | 181 / 163 / 147 | High / Medium (82.4) |
| **Fusion** (reactive UI) | `/dphfox/fusion` or `/websites/elttob_uk_fusion` (`0.4`, `0.2`) | 813 / 593 | High (74.85) |
| **React-Lua** (UI) | `/jsdotlua/react-lua` | 476 | Medium (67.64) |
| **Charm** (atomic state) | `/littensy/charm` | 479 | High (81.39) |
| **Blink** (buffer networking) | `/1axen/blink` | 200 | High (72.37) |
| **ProfileStore** (DataStore) | `/madstudioroblox/profilestore` | 330 | High (84.69) |
| **Jecs** (ECS) | `/ukendio/jecs` (`v0.11.0`) | 357 | High (67.24) |
| **Lune** (Luau runtime) | `/lune-org/docs` or `/lune-org/lune` (`v0_10_2`) | 403 / 204 | Medium (78.11) |
| **Rojo** (disk sync) | `/rojo-rbx/rojo` or `/websites/rojo_space_v7` | 466 / 149 | High (76.92) |
| **Luau-LSP** (typechecker) | `/johnnymorganz/luau-lsp` | 3,006 | High (72.27) |

---

## 5. Matt Pocock Planning-to-Build Handoff for a 1-Week Roblox MVP

Based on `ask-matt/SKILL.md`, `ask-matt/PHASE-BOUNDARIES.md`, `wayfinder/SKILL.md`, `to-spec/SKILL.md`, `to-tickets/SKILL.md`, `implement/SKILL.md`, `implement-spec/SKILL.md`, `tdd/SKILL.md`, `code-review/SKILL.md`, `retro/SKILL.md`, and `setup-matt-pocock-skills/issue-tracker-local.md`, Matt Pocock's workflow transfers cleanly into `roblox-devkit` once **three Roblox-specific friction points** are addressed explicitly:

### 5.1 Three Structural Bridges Required for Roblox

1. **Right-size Planning (`/grill-with-docs` default; `/wayfinder` only for true fog)**:
   - Per `ask-matt/SKILL.md` (line 52), `/wayfinder` is heavy and strictly for greenfield ideas too foggy for one session. Once `roblox-devkit` and the **Starter Kit** standardize the 10 pillars, most 1-Week MVPs are well-scoped enough to start directly at **`/grill-with-docs`** (writing `GLOSSARY.md` + ADRs) and stay in **one unbroken context window** (inside the ~150k-token smart zone) straight through `/to-spec` and `/to-tickets`.
   - Use `/wayfinder` only when a game introduces genuinely unsettled mechanics/tech fog — and per `ask-matt/SKILL.md` line 54, always collapse a finished map through **`/to-spec`** before building.
2. **Dual-Seam `/tdd` Contract (Lune Unit Seams vs. Studio Playtest Seams)**:
   - `/tdd` (`tdd/SKILL.md` line 22) requires pre-agreed seams and red→green vertical slices. In Roblox, **pure Luau logic** (`src/shared/`) executes instantaneously offline in `lune`, while **3D/Studio/Replication behavior** (`Workspace`, `Terrain`, `Lighting`, `RemoteEvent`, `ScreenGui`, rigs) runs only inside Roblox Studio.
   - Therefore, `/to-spec`'s `## Testing Decisions` section MUST explicitly partition seams into:
     - **Lune Unit Seams** (`src/shared/`): true red→green `/tdd` grouped into 2–3 cohesive behavioral slices (preventing excessive micro-round-trips, per `roblox-game` lessons).
     - **Studio Playtest Seams** (`src/server/`, `src/client/`, `Workspace`): verified via `StudioBridge.expose` + 1–3 batched `execute_luau` scripts + `get_console_output` + `PerfController.runBenchmark()`.
3. **Studio Singleton Lock vs. `/implement-spec` Worktree Concurrency**:
   - `implement-spec/SKILL.md` spawns parallel implementer subagents in separate Git worktrees across the ready ticket frontier. That works safely for **disk-only Luau tickets**, **but fails on Studio-touching tickets** because `game.rbxl` is a binary file locked to a single open Roblox Studio instance and a single `rojo serve` process.
   - **Protocol fix**: Every ticket generated by `/to-tickets` declares a **Concurrency Tag**:
     - `Scope: code-only` → eligible for parallel worktree execution via `/implement-spec` (verified with `scripts/verify.ps1` / `lune`, merged onto integration branch).
     - `Scope: studio-world` (touches `Workspace`/`Terrain`/`Lighting`/`game.rbxl` or requires live Studio playtesting) → **serialized** on the main integration checkout via `/implement <NN>` + Git checkpoint before build + Studio `Ctrl+S` after build.

### 5.2 End-to-End 1-Week MVP Cadence & Phase-Boundary Map

Applying `PHASE-BOUNDARIES.md`'s decision tree (**Continue → `/clear` → `/handoff` → Subagent → `/compact`**) at every phase boundary:

| Sprint Phase | Matt Pocock + Devkit Skills | Phase-Boundary Move | Verification & Sign-Off Gate |
| --- | --- | --- | --- |
| **Day 0: Bootstrap** | Clone **Starter Kit** (pre-wired with `.agents/plugins.json`, local-markdown tracker in `AGENTS.md`, `CODING_STANDARDS.md`, `scripts/verify.ps1`) → `/roblox-kickoff` | `/clear` after environment health check (`SessionStart` hook) | `verify.ps1` green; `roblox-devkit_studio` (and `blender`) connected |
| **Day 1: Scope & Ticket Graph** | `/grill-with-docs` (optional `/handoff` → `/prototype` detour on `prototype/<name>` branch for feel-critical mechanics) → `/to-spec` (Lune vs Studio seams + Protected Visual Invariants) → `/to-tickets` (tracer-bullet vertical slices tagged `code-only` / `studio-world`) | **Continue** in one unbroken session through `/to-tickets` (use `/compact` only if approaching ~150k smart zone), then **`/clear`** once tickets are written | User approves `GLOSSARY.md`, `spec.md` seams, and ticket frontier graph |
| **Days 2–3: Core Loop & Greybox** | Frontier `code-only` tickets via `/implement-spec` or `/implement <NN>`; `studio-world` tickets serialized via `/implement <NN>` + `roblox-dev-loop` + `roblox-world-build` | **`/clear`** between tickets; **Subagent** for `/code-review` (parallel Standards + Spec) & `asset-scrubber` | `verify.ps1` + batched Studio playtest clean + **Human Visual Sign-Off #1** (playable greybox & core loop feel) |
| **Days 4–5: Atmosphere, VFX, Audio, Animation & HUD** | `/implement <NN>` activating focused discipline skills (`roblox-lighting-vfx`, `roblox-animation-rig`, `roblox-audio-sfx`, `roblox-ui-hud`) + Context7 lookups | **`/clear`** between tickets; skip second Studio playtest after `/code-review` if fixes are pure refactor covered by `verify.ps1` | Clean playtest console + **Human Visual Sign-Off #2** (visual mood, readability, animations, audio mix) via `/roblox-signoff` |
| **Day 6: Perf & Automated QA** | `roblox-perf-qa` + `/run-workflow` (parallel static/code audit → serialized `perf-auditor` & `playtest-qa` on desktop + mobile emulation) | **Subagent / Workflow** keeps noisy logs out of main window | All `PerfBudget` gates & desktop/mobile targets green vs `docs/perf/baseline.md`; before/after screenshots approved |
| **Day 7: Polish, Ship & Environment Retro** | Final **Human Visual Sign-Off #3** → run **`/retro`** *before* clearing the final session (incorporating `Workflow Friction` alerts collected during `/implement` runs) | **Continue** into `/retro` before final `/clear` | Repeatable friction promoted into `roblox-devkit` hooks/checks/skills (never auto-run `/learn`) |

---

## 6. Newly Surfaced Risks & Verification Spikes (Fog)

1. **Hook & Subagent Tool-Name Alignment Spike (Windows 11)**: `hooks.md` documents `write_to_file` / `replace_file_content`, whereas Antigravity App 2.0 also uses `write_file` / `edit_file`, and `subagents.md` (line 57) explicitly warns that an unmapped tool name in `agents/<name>.md`'s `tools:` list can **hang** the subagent. Run a 5-minute verification spike during Day 0 of plugin authoring to log live `toolCall.name` payloads on `PreToolUse`/`PostToolUse` and verify whether `agents/*.md` works cleanly with `tools:` omitted + `inheritMcp: false`.
2. **Hook Runner Interpreter Choice**: Because `hooks.json` executes synchronously via `cmd /c` on Windows, PowerShell 5.1 startup latency (~200–400 ms per tool call) will hurt UX on `PreToolUse`/`PostToolUse`. Lock a fast hook interpreter (`node` or `python`, or a tiny compiled helper) during Ticket 13.
3. **`agy` CLI Availability**: `agy plugin validate --strict` is the primary validator for `plugin.json`, `mcp_config.json`, `hooks.json`, and `agents/*.md`, but `agy` is not currently installed on `PATH` on this Windows 11 workstation. Decide in Ticket 13 whether to install Antigravity CLI alongside Antigravity App for automated plugin validation.
4. **Global `Roblox_Studio` Cutover Impact on `roblox-game`**: Removing `Roblox_Studio` from `~/.gemini/config/mcp_config.json` eliminates duplication across all future MVPs; verify that `C:/Users/Ivan/Projects/roblox-game` still connects cleanly through its own `roblox-dev` plugin (or migrate its `.agents/` to `.agents/plugins.json`).
