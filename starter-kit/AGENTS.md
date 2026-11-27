# Project Instructions

- Edit all Rojo-managed Luau under `src/` and `tests/`; never map `"Workspace"` in `default.project.json`.
- Run `powershell -ExecutionPolicy Bypass -File scripts/sync-packages.ps1` after changing `wally.toml`.
- Run `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` before reporting code edits done.
- Run `powershell -ExecutionPolicy Bypass -File scripts/build-release.ps1` to verify stripped release `.rbxl` builds.
- Consult `CODING_STANDARDS.md` during `/code-review`; follow bundled `roblox-devkit` plugin rules and skills.
