# Plugin-Owned Connectors, Node.js Hooks, and Decoupled Roblox-Only Devkit Plugin

Status: accepted

We package the **Devkit Plugin** once in `plugins/roblox-devkit/`, make it the sole version-controlled owner of Roblox-specific **Connectors** (`roblox-devkit_studio` and `roblox-devkit_blender`, removing global `Roblox_Studio`), link it into each new **1-Week MVP** via an absolute-path `.agents/plugins.json`, run lifecycle hooks in Node.js (`<40 ms`), omit `tools:` allowlists on declarative plugin subagents until verified on Windows 11, and keep the **Devkit Plugin** and **Starter Kit** strictly scoped to Roblox tools, **Connectors**, and discipline skills with zero coupling to external planning frameworks.

## Considered Options

- **Plugin-owned Connectors + absolute `.agents/plugins.json` + Node.js hooks + Roblox-only scope (chosen)**:
  - Eliminates `Roblox_Studio` vs `roblox-dev_studio` duplication (cutting ~39 redundant tool schemas per turn) and prevents Studio/Blender MCP servers from spawning in non-Roblox repos.
  - Keeps `"eager": true` tuning (4 hot Studio tools), `"disabledTools": ["submit_feedback"]`, and `"timeoutSeconds": 600` version-controlled inside `plugins/roblox-devkit/mcp_config.json`.
  - Uses explicit absolute paths in `.agents/plugins.json` because Antigravity does not expand `~` in manifests, giving single-source updates across MVPs while leaving legacy `C:/Users/Ivan/Projects/roblox-game` untouched on its own `roblox-dev_studio` server.
  - Uses Node.js for synchronous `hooks.json` runners (`<40 ms` vs `200–400 ms` PowerShell 5.1 startup per tool call) and omits `tools:` in `agents/*.md` to avoid Antigravity's documented hang bug on unmapped tool names.
  - Keeps the **Devkit Plugin** and **Starter Kit** strictly focused on Roblox tools, **Connectors**, skills, rules, hooks, and subagents, leaving any project planning methodology external and optional.
- **Keep global `Roblox_Studio` in `~/.gemini/config/mcp_config.json` and put only `blender` in the plugin**: Preserves Studio Quick Connect's default global name, but loads 39 Studio tools into non-Roblox projects and splits MCP tuning outside version control.
- **Install `roblox-devkit` globally or copy it per game**: Global installation fires Roblox rules/hooks/MCPs in every workspace; per-game copying causes immediate configuration drift across MVPs.
- **Bake Matt Pocock planning workflows into the Devkit Plugin and Starter Kit**: Tightly couples reusable Roblox tooling to one planning methodology and adds non-Roblox ceremony files and rules into every game workspace.

## Consequences

- Removing `Roblox_Studio` from `C:/Users/Ivan/.gemini/config/mcp_config.json` binds Studio MCP lifecycle to workspaces that link `plugins/roblox-devkit` (legacy `roblox-game` continues working independently via its own `roblox-dev_studio` plugin server).
- Because `.agents/plugins.json` stores a machine-local absolute path (`C:/Users/Ivan/Projects/roblox-devkit/plugins`), moving to a second workstation requires updating that one path line in `new-mvp.ps1` / `.agents/plugins.json`.
- `hooks.json` must live at `<plugin-root>/hooks.json`, every hook script must exit `0` with camelCase JSON, and `PostToolUse` cannot inject messages directly to the model (state flows through `${PLUGIN_DATA}` dirty markers checked by the `Stop` hook).
- Antigravity built-in/global planning skills remain usable independently whenever desired, while `roblox-devkit` stays clean, portable, and 100% focused on Roblox production execution.
