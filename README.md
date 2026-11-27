# Roblox Devkit

Single-source monorepo for building polished **1-Week MVPs** on Roblox at **$0** using Antigravity, Roblox Studio MCP, Blender MCP, and a strict Luau Starter Kit.

## Quick Start — Setting Up a New Project

> **For Antigravity agents**: If the user points you to `C:/Users/Ivan/Projects/roblox-devkit` to set up a new project, follow **Option A** (preferred) or **Option B** (if the target folder already exists) below.

### Option A: Scaffold a Brand-New Project Folder (Recommended)

Run from `C:\Users\Ivan\Projects\roblox-devkit`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/new-mvp.ps1 -Name my-game-slug
```

Optional parameters:
- `-ParentDir "C:\Path\To\Parent"` (defaults to `C:\Users\Ivan\Projects`)
- `-CreatorId <numeric-roblox-user-id>` (defaults to `4313371825`)
- `-WallyScope <scope>` (defaults to `ivan`)

What `new-mvp.ps1` does automatically:
1. Clones `starter-kit/` into `<ParentDir>\<Name>`.
2. Writes `.agents/plugins.json` with an explicit forward-slash absolute path to `C:/Users/Ivan/Projects/roblox-devkit/plugins` (`"include_only": ["roblox-devkit"]`).
3. Injects `<Name>` into `default.project.json`, `build.project.json`, and `wally.toml`, and `<CreatorId>` into `asphalt.toml`.
4. Runs `git init`, `scripts/sync-packages.ps1`, and `scripts/verify.ps1`.

### Option B: Initialize Inside an Already-Created Empty Folder

If you already created and opened the project folder in Antigravity:
1. Copy everything from `C:\Users\Ivan\Projects\roblox-devkit\starter-kit\` into the target folder (skipping `.git`, `Packages`, `ServerPackages`, `dist`, `.tools`, `sourcemap.json`, `roblox.yml`, `wally.lock`).
2. Update `.agents/plugins.json` with your local forward-slash absolute path to `<roblox-devkit>/plugins` (`scripts/verify.ps1` validates this path):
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
3. Replace `"roblox-mvp"` in `default.project.json`, `build.project.json`, and `wally.toml` with your project slug, and set your Roblox Creator ID in `asphalt.toml`.
4. Run inside the new project folder:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/sync-packages.ps1
   powershell -ExecutionPolicy Bypass -File scripts/verify.ps1
   ```
5. Reload/reopen the workspace in Antigravity so `roblox-devkit` loads under **Settings -> Projects -> Customizations**.

### Per-Project Day-0 Human Step (30 seconds)

Once the project folder is created, complete Stage 3 in Roblox Studio:

```powershell
powershell -ExecutionPolicy Bypass -File C:\Users\Ivan\Projects\roblox-devkit\scripts\setup-human-wizard.ps1 -Stage 3 -UploadFolder "<project-path>\assets\exports"
```

1. Open Roblox Studio and publish the initial place as a **Private Experience** (`File -> Publish to Roblox...`).
2. In Studio **Assistant Settings -> MCP Permissions**, enable `asset:read`, `asset:write`, `asset-permissions:write`, and approve `<project-path>\assets\exports` as an **Upload Folder**.

## Repo Layout

| Path | Purpose |
| --- | --- |
| `plugins/roblox-devkit/` | Antigravity Devkit Plugin (`roblox-devkit_studio` + `roblox-devkit_blender` MCPs, safety hook, core rules, 3 skills, `luau-implementer` subagent). See [plugins/roblox-devkit/README.md](plugins/roblox-devkit/README.md). |
| `starter-kit/` | Lean Core Day-0 Luau/Rojo/Wally/Blink/Vide/Lune/Perf template cloned into each new game. |
| `scripts/new-mvp.ps1` | Scaffolds and verifies a new 1-Week MVP workspace. |
| `scripts/setup-workstation.ps1` | Idempotent Windows 11 Core toolchain installer (plus opt-in `-WithPbrTools`, `-WithAudioTools`, `-WithAnimAddons`, `-All`). |
| `scripts/setup-human-wizard.ps1` | Interactive PowerShell 5.1 wizard for human-only credentials, Studio setup, and MCP cutover. |
| `scripts/check-repo.ps1` | Automated repo guardrail (BOM, JSON, PS1 AST, `__STUDIO_DEV__`, pinning, `validate-plugin.mjs`, offline `starter-kit/` checks); wired into `.githooks/pre-commit`. |
| `scripts/test-starter-kit.ps1` | Fast cached end-to-end verifier for `starter-kit/` edits (`verify.ps1` + `build-release.ps1` + `audit_rbxl.luau`). |
| `scripts/validate-plugin.mjs` | Offline schema and frontmatter validator for `plugins/roblox-devkit`. |
| `docs/architecture/environment-spec.md` | Canonical build spec and architecture reference. |
