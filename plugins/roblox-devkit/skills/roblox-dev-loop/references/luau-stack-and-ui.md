# Luau Stack, Networking, Darklua & Vide UI Traps

## 1. Wally & `sync-packages.ps1`

- **Day-0 Lean Core `wally.toml`**: `sleitnick/trove@1.8.0`, `data-oriented-house/lemonsignal@2.0.0`, `littensy/charm@0.11.1`, `littensy/charm-sync@0.4.1`, `centau/vide@0.4.1`, `littensy/vide-charm@0.4.1`, and server `lm-loleris/profilestore@1.0.3`. Use native Roblox IAS (`InputContext`/`InputAction`/`InputBinding`) for input and vendored `itsfrank/frktest@0.0.4` (GitHub tag `0.0.4`, no `v` prefix) for Lune tests.
- **Per-game opt-ins only**: Add `shake`, `objectcache`, `spr`, `Spring`, `ripple`, `jecs`, `quickzone`, `cmdr`, or `lyra` only when the active **1-Week MVP** actually needs them. Never adopt `evaera/promise`, `ProfileService`, `Reflex`, `Matter`, `ZonePlus`, or `Knit`, and never mix Wally and Pesde in the same repo.
- **PowerShell 5.1 stderr pitfall**: `wally` writes `[INFO ]` lines to stderr. Always run native CLIs with `$ErrorActionPreference = 'Continue'` and check `$LASTEXITCODE` explicitly. `scripts/sync-packages.ps1` runs `wally install` -> `rojo sourcemap default.project.json --output sourcemap.json --include-non-scripts` -> `wally-package-types` on `Packages/` and `ServerPackages/`.

## 2. Blink `0.18.9` & `luau-lsp 1.70.1`

- **Blink IDL (`blink.blink`)**: Configure `Yield: Coroutine` and `TypesOutput` targeting `src/shared/Generated/Net/`. Commit generated `Client.luau`, `Server.luau`, and `Types.luau` to Git.
- **Solver flag lock**: Always run `luau-lsp analyze` with `--flag:LuauSolverV2=false`. Phase 1 verified `--flag:LuauSolverV2=true` fails on `Vide.create("UIScale")`.
- **String-literal union narrowing (`LuauSolverV2=false`)**: Explicitly annotate locals assigned from `if`/`elseif`/`else` string-literal branches (`local verdict: BudgetVerdict = if ... then "FAIL" else "PASS"` — unannotated branches widen to `string | string`). Return typed tables rather than multi-return tuples, prefer `if`/`elseif` over dictionary lookups for union keys, and bind narrowed values to non-optional typed locals inside `if x ~= nil` branches.
- **Lune `0.11.1` & `frktest 0.0.4` tests**: Use `reporters/console_reporter` (`lune_console_reporter` is deprecated). Lune does not expose Roblox datatype globals (`Color3`, `Enum`, `UDim`) to `require`d modules; load Roblox-datatype modules like `Theme.luau` via `luau.load(fs.readFile(...), { environment = { Color3 = roblox.Color3, Enum = roblox.Enum, UDim = roblox.UDim } })`.
- **UTF-8 BOM hazard**: PowerShell 5.1 `Set-Content -Encoding UTF8` writes a BOM (`0xEF 0xBB 0xBF`) that breaks Lune and `luau-lsp`. Write text files with `[System.Text.UTF8Encoding]::new($false)`.

## 3. Release-Only Darklua (`0.19.0`) & `__STUDIO_DEV__`

- Keep Darklua strictly out of `src/` so `rojo serve` and `luau-lsp` line numbers stay exact.
- Guard every dev-only block with:
  ```luau
  if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
      ...
  end
  ```
- `darklua.release.json` injects `__STUDIO_DEV__ = false` and runs `compute_expression`, `remove_unused_if_branch`, `remove_unused_while`, `remove_empty_do`, `remove_assertions`, `remove_debug_profiling`, and `remove_unused_variable`. Keep `remove_if_expression` **excluded** so native Luau `if/then/else` expressions never rewrite into table allocations.

## 4. `Vide 0.4.1` + `vide-charm` + UI Stories

- Use `Theme.luau` typed design tokens rather than hardcoded colors, fonts, radii, or spacing.
- Use `ScreenInsets.CoreUISafeInsets`, flexbox layouts (`UIListLayout` + `UIFlexItem`), root viewport `UIScale`, and `>= 48x48` logical-pixel touch targets on interactive buttons.
- Pair every HUD component with a companion `*.story.luau` **UI Story** compatible with both **UI Labs** (human preview) and `UiStoryMounter` (headless MCP Edit `screen_capture` verification).
