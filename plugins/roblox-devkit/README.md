# Roblox Devkit Plugin (`roblox-devkit`)

Lean Core Antigravity plugin for building polished **1-Week MVPs** on Roblox at **$0**.

## Bundle Contents

- `plugin.json`: Plugin manifest (`name: "roblox-devkit"`).
- `mcp_config.json`: Sole version-controlled owner of `roblox-devkit_studio` (`cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"`) and `roblox-devkit_blender` (`uvx mcp-for-blender==2.3.3`, `DISABLE_TELEMETRY=true`). Only `execute_luau`, `get_studio_state`, `start_stop_play`, and `get_console_output` are eager-loaded; `submit_feedback` is disabled.
- `hooks.json` + `scripts/hooks/safety-gate.mjs`: `PreToolUse` safety guardrail (`call_mcp_tool|run_command|write_file|edit_file`) blocking `.mp4`/`.mov` Roblox video uploads, paid `gemini-api` / Blender AI generator calls, and `"Workspace"` mappings in `default.project.json`, while forcing confirmation on `save_place`, mutating `open_cloud_invoke` calls, `asphalt sync cloud`, and `git push --force`.
- `rules/AGENTS.md`: Always-on 4-invariant core rules (`< 30` lines).
- `skills/`: `roblox-dev-loop`, `roblox-world-build`, and `roblox-perf-qa` (each `< 100` lines, with `references/`).
- `agents/luau-implementer.md`: Disk-only Luau/Lune worker (`inheritMcp: false`, explicit verified `tools:`).

## Linking Into a 1-Week MVP

Because Antigravity does not expand `~` in manifests, every MVP links this plugin through a gitignored `.agents/plugins.json` file generated automatically by `scripts/new-mvp.ps1` or `scripts/link-plugin.ps1`:

```powershell
powershell -ExecutionPolicy Bypass -File "<path-to-roblox-devkit>\scripts\link-plugin.ps1" -ProjectDir "<path-to-mvp>"
```

Generated `.agents/plugins.json` format (forward-slash absolute path):

```json
{
  "entries": [
    {
      "path": "<ABSOLUTE_PATH_TO_ROBLOX_DEVKIT>/plugins",
      "include_only": ["roblox-devkit"]
    }
  ]
}
```

Inspect active components and token budgets inside Antigravity under **Settings -> Projects -> Customizations**.

## Validation

Run from the `roblox-devkit` repository root:

```powershell
node scripts/validate-plugin.mjs
powershell -ExecutionPolicy Bypass -File scripts/check-repo.ps1
```

## Global `Roblox_Studio` Cutover (Stage 5)

On a fresh device, no global `Roblox_Studio` entry is needed — this plugin owns `roblox-devkit_studio`. If you are migrating from an older workstation that has a duplicate global `Roblox_Studio` entry in `%USERPROFILE%\.gemini\config\mcp_config.json`, remove it via:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/setup-human-wizard.ps1 -Stage 5
```

## Windows 11 Troubleshooting

- **`PreToolUse` hook denies everything**: Never return `{}` from a `PreToolUse` hook on Windows 11; non-blocked pass-through calls must emit `{"decision":"ask"}`.
- **Blender MCP connection refused (`localhost:9876`)**: Open Blender 4.5 LTS, confirm the `blender-mcp` addon (`7f31a4623caf`) is enabled, and click **Connect to MCP server** in Blender's sidebar before calling `roblox-devkit_blender` tools.
- **Studio MCP disconnected**: Confirm Roblox Studio is open to a saved/published place, Studio MCP integration is enabled in Assistant Settings, and `%LOCALAPPDATA%\Roblox\mcp.bat` exists.
