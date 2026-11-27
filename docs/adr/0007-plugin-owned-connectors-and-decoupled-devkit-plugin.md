# Plugin-Owned Connectors, Node.js Hooks, and Lean Core Roblox-Only Devkit Plugin

Status: accepted (updated post-Phase 1 & Lean Core retro)

We package the **Devkit Plugin** once in `plugins/roblox-devkit/`, make it the sole version-controlled owner of Roblox-specific **Connectors** (`roblox-devkit_studio` and `roblox-devkit_blender`, removing global `Roblox_Studio` at Phase 2 cutover), link it into each new **1-Week MVP** via an absolute-path `.agents/plugins.json`, start with a **Lean Core** surface (`mcp_config.json`, `<30`-line `rules/AGENTS.md`, `safety-gate.mjs` `PreToolUse` hook, 3 core skills, 1 disk-only `luau-implementer` subagent with explicit verified `tools:`), and keep the **Devkit Plugin** and **Starter Kit** strictly scoped to Roblox tools, **Connectors**, and proven discipline skills with zero coupling to external planning frameworks.

## Considered Options

- **Plugin-owned Connectors + absolute `.agents/plugins.json` + Lean Core surface + Phase 1 verified hooks/subagents (chosen)**:
  - Eliminates `Roblox_Studio` vs `roblox-dev_studio` duplication (halving Studio tool listings per turn) and prevents Studio/Blender MCP servers from spawning in non-Roblox repos.
  - Keeps `"tools": { "<name>": { "eager": true } }` tuning (4 hot Studio tools; all remaining tools lazy-loaded), `"disabledTools": ["submit_feedback"]`, `"timeoutSeconds": 600`, and pinned `uvx mcp-for-blender==2.3.3` (`DISABLE_TELEMETRY=true`) version-controlled inside `plugins/roblox-devkit/mcp_config.json`.
  - Uses explicit absolute paths in `.agents/plugins.json` because Antigravity does not expand `~` in manifests, giving single-source updates across MVPs while leaving legacy `C:/Users/Ivan/Projects/roblox-game` untouched on its own `roblox-dev_studio` server.
  - Uses Node.js for synchronous `PreToolUse` safety gating (`~111 ms` wall-clock via `cmd /c node` on Windows 11 vs `~395 ms` PowerShell 5.1) with a **narrow tool matcher** (`call_mcp_tool|run_command|write_file|edit_file`), mandatory `{"decision": "ask"}` pass-through (never `{}`), `payload.cwd` workspace resolution, and `os.tmpdir()` fallback if `PLUGIN_DATA` is unset on local plugins.
  - Explicitly declares verified Antigravity 2.0 tool names (`tools: [read_file, write_file, edit_file, run_command]`) on write-capable declarative subagents (`agents/luau-implementer.md` with `inheritMcp: false`), because Phase 1 empirically proved omitting `tools:` produces a read-only subagent while verified tool names execute with zero hangs.
  - Starts with 3 core skills (`roblox-dev-loop`, `roblox-world-build`, `roblox-perf-qa`) and 1 subagent, graduating lighting/VFX/audio/animation skills, extra subagents, glob rules, and PostToolUse/Stop hooks only after a real game proves they earn their context load.
- **Ship all 10 skills, 5 subagents, 4 hooks, and 28 modules before Game #1**: Front-loads comprehensive coverage, but turns the devkit itself into a multi-week project before validating abstractions against a real 1-Week MVP and spends context/maintenance budget on speculative kits.
- **Keep global `Roblox_Studio` in `~/.gemini/config/mcp_config.json` and put only `blender` in the plugin**: Preserves Studio Quick Connect's default global name, but loads Studio tools into non-Roblox projects and splits MCP tuning outside version control.
- **Install `roblox-devkit` globally or copy it per game**: Global installation fires Roblox rules/hooks/MCPs in every workspace; per-game copying causes immediate configuration drift across MVPs.
- **Bake Matt Pocock planning workflows into the Devkit Plugin and Starter Kit**: Tightly couples reusable Roblox tooling to one planning methodology and adds non-Roblox ceremony files into every game workspace.

## Consequences

- Removing `Roblox_Studio` from `C:/Users/Ivan/.gemini/config/mcp_config.json` (Stage 5 of `scripts/setup-human-wizard.ps1`, run after Phase 2 builds `plugins/roblox-devkit/mcp_config.json`) binds Studio MCP lifecycle to workspaces that link `plugins/roblox-devkit` (legacy `roblox-game` continues working independently via its own `roblox-dev_studio` plugin server).
- Because `.agents/plugins.json` stores a machine-local absolute path (`C:/Users/Ivan/Projects/roblox-devkit/plugins`), moving to a second workstation requires updating that one path line in `new-mvp.ps1` / `.agents/plugins.json`.
- `hooks.json` must live at `<plugin-root>/hooks.json`; `PreToolUse` scripts must exit `0`, emit camelCase JSON (`{"decision": "ask"}` on pass-through, never `{}`), keep matchers narrow (never `"*"`), resolve paths from `payload.cwd`, and fall back to `os.tmpdir()` whenever `process.env.PLUGIN_DATA` is empty.
- Judgement-call coding standards (including the Roblox Reuse Ladder) live in `starter-kit/CODING_STANDARDS.md` (loaded only during `/code-review`), while mechanical checks live in `scripts/verify.ps1`, `safety-gate.mjs`, and `scripts/check-repo.ps1`.
- Antigravity built-in/global planning skills remain usable independently whenever desired, while `roblox-devkit` stays lean, portable, and 100% focused on Roblox production execution.
