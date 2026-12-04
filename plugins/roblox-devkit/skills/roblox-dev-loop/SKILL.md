---
name: roblox-dev-loop
description: End-to-end Roblox Luau implementation loop. Use when writing or refactoring --!strict Luau under src/, updating Blink IDLs or Vide/Charm UI, running Wally package syncs, writing Frktest Lune unit tests, verifying Rojo sync, or running batched Studio playtests and console error auto-fixes.
---

# Roblox Dev Loop

Execute Luau implementation, static/Lune verification, Rojo sync, and batched Studio playtests autonomously until green.

## 1. Checkpoint & Author on Disk (`src/`, `tests/`)

1. Check `git status` and create a checkpoint commit before large refactors.
2. Author `--!strict` Luau on disk (`src/shared/`, `src/server/`, `src/client/`) using native require-by-string (`./`, `../`, `@shared/`, `@packages/`, `@serverpackages/`).
3. Export `Init(registry)` and `Start()` on Services and Controllers, tag allocations with `debug.setmemorycategory(moduleName)` inside `Init()`, and manage cleanup with `Trove`.
4. Wrap dev-only hooks (`StudioBridge.expose`, `UiStoryMounter`, debug triggers) with `if __STUDIO_DEV__ ~= false and RunService:IsStudio() then`.
5. Place pure game logic in `src/shared/` and group `Frktest` (`0.0.4`) Lune unit tests into 2–3 cohesive behavioral slices under `tests/unit/`.

Consult [luau-stack-and-ui.md](./references/luau-stack-and-ui.md) for Wally/Blink/Vide/Darklua/luau-lsp traps and [context7-ids.md](./references/context7-ids.md) for pinned Context7 library IDs.

## 2. Tier 1 Static & Unit Verification (Zero Studio Calls)

1. After adding dependencies in `wally.toml`, run `powershell -ExecutionPolicy Bypass -File scripts/sync-packages.ps1`.
2. Run `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` (auto-fixes none; checks BOM, Blink freshness, Rojo sourcemap, Selene, StyLua, `luau-lsp --flag:LuauSolverV2=false`, Frktest, hot-loops, and `.rbxl` audits).
3. If formatting fails, run `stylua src tests scripts` and re-run `scripts/verify.ps1` until it prints `PASS`.

## 3. Sync & Pre-Playtest Studio Check

1. Call `get_studio_state`; if Studio is in Play mode, call `start_stop_play` with `is_start: false` first.
2. Confirm Rojo synced updated `src/` modules into Studio via a quick `Edit` `execute_luau` check before playtesting. If Rojo is disconnected, ask the user to connect Rojo in Studio rather than editing scripts inside Studio.

## 4. Batched Playtest & Console Gate

1. Start Play mode (`start_stop_play` with `is_start: true`).
2. Run **1–3 batched** `Server` / `Client` `execute_luau` scripts (combining `task.wait()` steps and assertions internally; see [studio-bridge-and-playtest.md](./references/studio-bridge-and-playtest.md)).
3. Inspect `get_console_output` (`0` errors, `0` unexpected warnings), then stop Play mode (`start_stop_play` with `is_start: false`).
4. Fix any failures in `src/` and loop from Step 2. After `/code-review` fixes that only refactor pure logic covered by `verify.ps1`, skip a redundant second playtest unless Studio wiring, UI layout, or replication changed.

## Studio `rbx-*` Skill Delegation

For Studio-native procedures, load the matching built-in skill via `get_roblox_skill`:
- `rbx-debug` (breakpoints, call stacks, runtime inspection)
- `rbx-unit-test` (Studio-side TestService / runtime tests)
- `rbx-docs-search` (live Roblox API lookup when Context7 is insufficient)
- `rbx-device-simulator-lua` (Studio Device Simulator resolution & safe-area testing)
