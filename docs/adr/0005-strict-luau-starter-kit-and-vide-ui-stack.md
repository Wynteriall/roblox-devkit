# Strict Luau Starter Kit, Release-Only Darklua, and Vide + Charm UI Stack

Status: accepted

We standardize every **Starter Kit** on **`Wally 0.3.2` + `wally-package-types 1.7.0`** (with `Pesde` opt-in), **`Blink 0.18.9`** typed IDL networking (`Zap 0.6.29` fallback, `Yield: Coroutine`), **native Roblox require-by-string** in the inner dev loop paired with **release-only `Darklua 0.19.0`** (`src/` → `dist/` stripping `__STUDIO_DEV__` harnesses), vendored **`Frktest 0.0.4`** in Lune, a lean `--!strict` core (`ProfileStore`, `Trove`, `LemonSignal`, `Charm` + `Charm-Sync`, native IAS, plain `Init()`/`Start()` modules — no `Promise` or Knit), and **`Vide 0.4.1` + `vide-charm`** using typed `Theme.luau` tokens and dual-mounted **UI Stories** (**UI Labs** for humans, **`UiStoryMounter`** for Antigravity `screen_capture`).

## Considered Options

- **`Wally + wally-package-types`, `Blink`, release-only `Darklua`, `Vide + Charm` (chosen)**: 100% of our target Roblox packages publish first-class on Wally while `wally-package-types` fixes `luau-lsp` exported-type stripping without Pesde's Windows `MAX_PATH`/sync-script friction; `.blink` contracts eliminate client/server payload mismatches at compile time; keeping Darklua strictly out of `src/` preserves instant `rojo serve` and exact `luau-lsp` line numbers while still removing dev harnesses from shipped `.rbxl` files; `Vide 0.4.1` gives the shortest token footprint for AI authoring with built-in `vide.spring`, `vide.strict` purity checks, and direct `Charm` binding.
- **`Pesde 0.7.5` as Day-0 package manager**: Adds multi-runtime Lune package management and native AST type re-exporting, but introduces Windows Long Paths requirements, file-locking contention with `luau-lsp`, and `scripts_rojo` lifecycle churn across Pesde's 0.7 → 0.8 transition when every required runtime package already ships on Wally.
- **`Fusion 0.3`, `React-Lua 17.2.1`, or raw `Instance.new` UI**: `Fusion 0.3` adds ~35–50% more boilerplate (`scope` threading, `use()`, symbol keys) and has slower release velocity; `React-Lua` has been dormant since Dec 2024 with highest token cost and VDOM GC overhead; raw `Instance.new` becomes repetitive and error-prone for reactive HUDs.
- **Dev-loop `Darklua` or skipping `Darklua` entirely**: Running Darklua over `src/` breaks live `luau-lsp` line diagnostics and Rojo hot-sync; skipping it ships `StudioBridge`, `UiStoryMounter`, and debug zones inside release place files behind runtime `IsStudio()` guards.
- **Bundling `Promise`, `Knit`, `Jecs`, `QuickZone`, `Cmdr`, or `Lyra` by default**: `evaera/promise` is untyped plain Lua that degrades `--!strict` inference, Knit is archived/deprecated, and heavy/niche libraries bloat every 1-Week MVP when most games never need them.

## Consequences

- Package updates must run through `scripts/sync-packages.ps1` (`wally install` → `rojo sourcemap --include-non-scripts` → `wally-package-types`) while `Packages/` and `ServerPackages/` remain gitignored; generated `Blink` (`Net/`) and `Asphalt` (`Assets/`) Luau modules are committed to Git (excluded from Selene/StyLua lints) so `luau-lsp`, `Lune`, and Rojo work cleanly on fresh clone.
- Release `.rbxl` builds run `darklua process src/ dist/` with a separate `build.project.json` pointing at `dist/`, injecting `__STUDIO_DEV__ = false` to strip `StudioBridge`, `UiStoryMounter`, debug zones, and assertions.
- Every HUD component ships a companion `*.story.luau` (**UI Story**) in standard UI Labs Vide format, enforces `ScreenInsets.CoreUISafeInsets`, flexbox (`UIListLayout` + `UIFlexItem`), root viewport `UIScale`, and `≥ 48×48` logical-pixel touch targets, and stays flat/explicitly typed to avoid Luau New Type Solver V2 edge cases.
- `ProfileStore` auto-switches to `ProfileStore.Mock` during automated Studio tests; `Pesde`, `Jecs`, `QuickZone`, `Cmdr`, `Lyra`, and `Ripple` remain clean per-project opt-ins (never mixing Wally and Pesde in one repo).
