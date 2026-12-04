# Roblox Devkit

Single-source monorepo for building polished **1-Week MVPs** on Roblox at **$0** using Antigravity, Roblox Studio MCP, Blender MCP, and a strict Luau Starter Kit (Windows 11 / PowerShell 5.1).

> **For Antigravity agents pointed at `https://github.com/Wynteriall/roblox-devkit` (or a local clone)**:
> 1. **Fresh Windows 11 device** -> clone this repo to a persistent local folder (e.g. `%USERPROFILE%\Projects\roblox-devkit`), run `scripts/setup-workstation.ps1`, then guide the user through the one-time human-only steps in `scripts/setup-human-wizard.ps1`.
> 2. **New project (brand-new folder)** -> run `scripts/new-mvp.ps1 -Name <slug>`.
> 3. **New project inside an already-open empty folder** -> run `scripts/new-mvp.ps1 -Name <slug> -TargetDir "<workspace-path>" -InPlace`.
> 4. **Existing MVP cloned onto a new device** -> run `scripts/link-plugin.ps1 -ProjectDir "<workspace-path>"`, then inside the MVP run `scripts/sync-packages.ps1` and `scripts/verify.ps1`.
> 5. Tell the user to reload/reopen the project workspace in Antigravity so `roblox-devkit` loads under **Settings -> Projects -> Customizations**, and complete the 30-second Day-0 Studio step (`setup-human-wizard.ps1 -Stage 3`).

---

## 1. Fresh Device Setup (One-Time per Windows 11 PC)

### Step 1A: Clone `roblox-devkit`

Pick a permanent local location (for example `%USERPROFILE%\Projects\roblox-devkit`):

```powershell
git clone https://github.com/Wynteriall/roblox-devkit.git "$env:USERPROFILE\Projects\roblox-devkit"
```

### Step 1B: Automated Toolchain Bootstrap (`setup-workstation.ps1`)

Run from your `roblox-devkit` folder (idempotent — safe to re-run anytime):

```powershell
powershell -ExecutionPolicy Bypass -File scripts/setup-workstation.ps1
```

What `setup-workstation.ps1` installs and verifies automatically:
1. Missing Core system prerequisites via `winget`: **Git**, **Node.js LTS**, **Python 3.12** (rejecting Windows 11's `WindowsApps\python.exe` stub), **uv / uvx**, and **FFmpeg** (pass `-SkipPrereqInstall` to skip `winget` installs).
2. PATH hygiene: unshadows stale `~/.local/bin/{rojo,lune}.exe`, orders `~/.rokit/bin` ahead of `~/.local/bin`, and activates `.githooks/pre-commit` for this repo.
3. Pinned **Rokit `v1.2.0`** (SHA-256 verified) + all **10 pinned Rokit CLIs** (`rojo`, `lune`, `selene`, `stylua`, `luau-lsp`, `wally`, `wally-package-types`, `blink`, `darklua`, `asphalt`), plus `rojo plugin install` when Roblox Studio is installed.
4. **Blender 4.5 LTS** (via `winget`) + pinned `ahujasid/blender-mcp` addon (`7f31a4623caf`, SHA-256 verified).
5. Optional Lean Kit pillar switches (install only when a game needs them): `-WithPbrTools` (Material Maker 1.8), `-WithAudioTools` (`rfxgen 5.0`), `-WithAnimAddons` (Rokoko + RBXMonkey), or `-All`.

Re-open your terminal after the first run so updated User `PATH` entries take effect.

### Step 1C: One-Time Human Steps (`setup-human-wizard.ps1`)

Run the guided wizard for the steps that require browser logins, Roblox Studio UI clicks, or credentials:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/setup-human-wizard.ps1
```

It walks through:
- **Stage 1**: Installing Roblox Studio (if needed), verifying `rojo plugin install`, enabling Studio's built-in MCP server (`%LOCALAPPDATA%\Roblox\mcp.bat`), and installing free **UI Labs v1.6.1** (plus optional RBXMonkey).
- **Stage 2**: Saving your creator-scoped Open Cloud API key to Windows User env var `ASPHALT_API_KEY` (never `.env`), plus optional `ROBLOX_CREATOR_ID` and `ROBLOX_WALLY_SCOPE` defaults for `new-mvp.ps1`.
- **Stage 3**: Publishing a Day-0 **Private Experience** & approving `assets\exports` as an MCP Upload Folder.
- **Stage 4**: Confirming `mobbin` and `gemini-api` are disabled in Antigravity while `context7` and `swarm` stay enabled.
- **Stage 5**: Removing any legacy global `Roblox_Studio` entry from `%USERPROFILE%\.gemini\config\mcp_config.json` (cleanly skipped on fresh machines).

---

## 2. Starting or Onboarding a Project

### Option A: Scaffold a Brand-New Project Folder (Recommended)

Run from your `roblox-devkit` folder:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/new-mvp.ps1 -Name my-game-slug
```

Optional parameters:
- `-ParentDir "C:\Path\To\Parent"` (defaults to the parent folder of `roblox-devkit`)
- `-CreatorId <numeric-roblox-user-id>` (defaults to User env `ROBLOX_CREATOR_ID`, or `0` placeholder)
- `-WallyScope <scope>` (defaults to User env `ROBLOX_WALLY_SCOPE`, or sanitized Windows username)

What `new-mvp.ps1` does automatically:
1. Copies `starter-kit/` into `<ParentDir>\<Name>`.
2. Calls `scripts/link-plugin.ps1` to write gitignored `.agents/plugins.json` with your machine's forward-slash absolute path to `<roblox-devkit>/plugins`.
3. Injects `<Name>` into `default.project.json`, `build.project.json`, and `wally.toml`, and `<CreatorId>` into `asphalt.toml`.
4. Initializes Git (with a `.git/hooks/pre-commit` gate), runs `scripts/sync-packages.ps1`, and verifies green with `scripts/verify.ps1`.

### Option B: Initialize Inside an Already-Created Empty Folder

If you already created and opened the project folder in Antigravity:

```powershell
powershell -ExecutionPolicy Bypass -File "<path-to-roblox-devkit>\scripts\new-mvp.ps1" -Name my-game-slug -TargetDir "<path-to-your-empty-folder>" -InPlace
```

Then reload/reopen the workspace in Antigravity so `roblox-devkit` loads under **Settings -> Projects -> Customizations**.

### Option C: Clone an Existing MVP onto Another Device

Because `.agents/plugins.json` is gitignored (it holds a machine-local absolute path), onboarding an existing MVP clone on a second PC takes 3 commands:

```powershell
powershell -ExecutionPolicy Bypass -File "<path-to-roblox-devkit>\scripts\link-plugin.ps1" -ProjectDir "<path-to-mvp>"
cd "<path-to-mvp>"
powershell -ExecutionPolicy Bypass -File scripts/sync-packages.ps1
powershell -ExecutionPolicy Bypass -File scripts/verify.ps1
```

Then reopen the workspace in Antigravity.

### Per-Project Day-0 Human Step (30 seconds)

For each new game, complete Stage 3 in Roblox Studio:

```powershell
powershell -ExecutionPolicy Bypass -File "<path-to-roblox-devkit>\scripts\setup-human-wizard.ps1" -Stage 3 -UploadFolder "<project-path>\assets\exports"
```

1. Open Roblox Studio and publish the initial place as a **Private Experience** (`File -> Publish to Roblox...`).
2. In Studio **Assistant Settings -> MCP Permissions**, enable `asset:read`, `asset:write`, `asset-permissions:write`, and approve `<project-path>\assets\exports` as an **Upload Folder**.

---

## Repo Layout

| Path | Purpose |
| --- | --- |
| `plugins/roblox-devkit/` | Antigravity Devkit Plugin (`roblox-devkit_studio` + `roblox-devkit_blender` MCPs, safety hook, core rules, 3 skills, `luau-implementer` subagent). See [plugins/roblox-devkit/README.md](plugins/roblox-devkit/README.md). |
| `starter-kit/` | Lean Core Day-0 Luau/Rojo/Wally/Blink/Vide/Lune/Perf template cloned into each new game. |
| `scripts/setup-workstation.ps1` | Idempotent Windows 11 fresh-device Core toolchain installer (plus opt-in `-WithPbrTools`, `-WithAudioTools`, `-WithAnimAddons`, `-All`). |
| `scripts/setup-human-wizard.ps1` | Interactive PowerShell 5.1 wizard for human-only Studio, MCP, credential, and default-env steps. |
| `scripts/new-mvp.ps1` | Scaffolds and verifies a new 1-Week MVP workspace (new folder or `-TargetDir ... -InPlace`). |
| `scripts/link-plugin.ps1` | Links `<roblox-devkit>/plugins` into any new or cloned MVP's `.agents/plugins.json`. |
| `scripts/check-repo.ps1` | Automated repo guardrail (BOM, JSON, PS1 AST/ASCII, `__STUDIO_DEV__`, pinning, `validate-plugin.mjs`, offline `starter-kit/` checks); wired into `.githooks/pre-commit`. |
| `scripts/test-starter-kit.ps1` | Fast cached end-to-end verifier for `starter-kit/` edits (`verify.ps1` + `build-release.ps1` + `audit_rbxl.luau`). |
| `scripts/validate-plugin.mjs` | Offline schema and frontmatter validator for `plugins/roblox-devkit`. |
| `docs/architecture/environment-spec.md` | Canonical build spec and architecture reference. |
