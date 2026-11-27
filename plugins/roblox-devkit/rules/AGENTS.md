# Roblox Devkit Rules

1. **Rojo-vs-Studio ownership**: Author all Rojo-managed Luau code on disk under `src/` and `tests/`; build and update `Workspace`, `Lighting`, and `Terrain` inside Studio via `execute_luau` driven by Git-versioned **Layout Specs** (keep `"Workspace"` out of `default.project.json`).
2. **Studio singleton serialization**: Run disk-only Luau edits (`luau-implementer` with `workspace: "branch"`) in parallel when useful; serialize all live Roblox Studio MCP mutations (`execute_luau`, `start_stop_play`, `save_place`) and GUI Blender MCP calls strictly one at a time.
3. **Verify-before-report**: Run `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` after code edits, and run batched `execute_luau` playtests plus `get_console_output` (`0` errors) on playtestable changes before reporting done.
4. **Strictly $0, lean kits, and external-action gate**: Use only $0 tools and scrubbed or CC0 assets, install or build only kits needed by the active **1-Week MVP**, and get explicit user approval before cloud publishes, `save_place`, mutating Open Cloud requests, or `asphalt sync cloud` (`.mp4`/`.mov` video uploads are banned).

Use bundled skills `roblox-dev-loop`, `roblox-world-build`, and `roblox-perf-qa` on demand, and consult workspace `CODING_STANDARDS.md` during `/code-review`.
