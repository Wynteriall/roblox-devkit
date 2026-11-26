# Day-0 Private Experience and Git-Versioned Layout Specs

Status: accepted

Every new Roblox project starts by publishing a **Private Experience on Day 0** instead of living solely in a local `.rbxl` file (as `roblox-game` did), while storing level layouts in Git as data-driven **Layout Specs** plus idempotent `execute_luau` builders and taking local `.rbxl` snapshots at milestone checkpoints.

## Considered Options

- **Published Private Experience + Git Layout Specs + checkpoint `.rbxl` snapshots (chosen)**: Unlocks Studio MCP's managed `open_cloud_invoke` (`.glb`/`.fbx` uploads, `.rbxm` animations, asset permissions, live quota queries, free TTS), official `rbx-import-asset`, cloud `save_place` version history, and mobile device testing; keeps maps reproducible in Git; runs Lune layout-graph checks on every verify and `.rbxl` static audits on checkpoint snapshots.
- **Local `.rbxl` primary**: Lets offline Lune `.rbxl` audits run automatically on every `verify.ps1`, but Roblox hard-blocks Studio MCP `open_cloud_invoke` on unpublished local places because MCP Permissions only attach to a published experience.
- **Cloud-only place + manual Studio kitbashing**: Loses reproducible map generation and Git diffs for level geometry.

## Consequences

- Requires ~60 seconds of one-time human setup per new game: publish as a Private Experience, approve the repo's `assets/exports/` Upload Folder, and grant `asset:read`/`asset:write` scopes in Studio MCP Permissions.
- Live Studio `WorldAudit` (via `execute_luau`) and offline Lune Layout Spec checks cover fast iteration; full offline `.rbxl` static audits run whenever a checkpoint snapshot is exported (`File -> Save to File`).
