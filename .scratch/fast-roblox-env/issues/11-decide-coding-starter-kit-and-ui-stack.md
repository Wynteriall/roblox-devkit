# Decide the Coding Toolchain, Core Packages, and UI/HUD framework

Type: grilling
Status: resolved
Blocked by: 01, 05

## Question

Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research Roblox Luau coding toolchain, core packages, and agent-friendly UI frameworks](./05-coding-toolchain-packages-and-ui-frameworks.md), what exact **Toolchain** upgrades, Starter Kit core packages, and **UI/HUD** framework should every 1-Week MVP start with?

Specifically decide:
1. **Package Manager & Build Pipeline**: Stay on `Wally` or adopt `Pesde`; whether to add `Darklua`, `Blink`/`Zap`, and `Asphalt` to `rokit.toml` / `verify.ps1`; and standardized test runner (`Lune` vs `Frktest`/`Jest-Lua`).
2. **Starter Kit Core Libraries**: Lock the exact default packages for networking, DataStore persistence, lifecycle cleanup, signals, state/ECS, spatial zones, and tweens/springs (replacing `roblox-game`'s empty `wally.toml`).
3. **UI / HUD Stack**: Pick the canonical agent-friendly UI framework (`Vide` vs `Fusion` vs `React-Lua` vs typed Luau builder) plus responsive mobile/desktop layout rules and visual preview workflow.

## Answer

### 1. Coding Toolchain, Package Manager & Build Pipeline
- **Package Manager**: Standardize on **`Wally 0.3.2` + `JohnnyMorganz/wally-package-types@1.7.0`** wrapped in an idempotent `scripts/sync-packages.ps1` (`wally install` → `rojo sourcemap default.project.json --output sourcemap.json --include-non-scripts` → `wally-package-types` on `Packages/` and `ServerPackages/`). Keep **`Pesde`** strictly as a clean per-project opt-in (never mixed with Wally in the same repo).
- **Target `rokit.toml` Additions** (extending PC baseline `rojo@7.7.1`, `lune@0.11.1`, `selene@0.32.0`, `StyLua@2.6.0`, `luau-lsp@1.70.1`, `wally@0.3.2`):
  - `wally-package-types = "JohnnyMorganz/wally-package-types@1.7.0"`
  - `blink = "1Axen/blink@0.18.9"` *(stable — avoid `v1.0.0-pre.*`; `Yield: Coroutine`, shared `TypesOutput`; **`red-blox/zap@0.6.29`** pre-approved as automatic Windows drop-in fallback if Rokit hits any `.tar.gz` extraction quirk)*
  - `darklua = "seaofvoices/darklua@0.19.0"` *(release builds only)*
  - `asphalt = "jackTabsCode/asphalt@2.0.2"` *(already locked across Map/VFX/Audio/Animation)*
- **Require Style & Release-Only `Darklua`**: Use native Roblox require-by-string (`./`, `../`, `@self/`, `@game/`) + `.luaurc` aliases with **zero `Darklua` in the inner dev loop** so `rojo serve` and `luau-lsp` run directly on `src/`. Use `darklua.release.json` (`darklua process src/ dist/` + separate `build.project.json`) strictly for release `.rbxl` builds to inject `__STUDIO_DEV__ = false` and dead-code-strip `StudioBridge`, `UiStoryMounter`, debug zones, and assertions.
- **Headless Test Runner**: Vendor **`itsfrank/frktest@0.0.4`** (MIT) in `tests/vendor/frktest` for `<100 ms` Tier 1 headless Lune unit tests (`Jest-Lua` does not run in Lune; `TestEZ` is dormant), paired with Studio MCP `execute_luau` / `start_stop_play` for Tier 2 engine/DataStore/UI checks.
- **Generated Code & `verify.ps1` Order**: Commit generated `Blink` (`Net/`) and `Asphalt` (`Assets/`) Luau modules to Git (excluded from Selene/StyLua lints) while keeping Wally's `Packages/` and `ServerPackages/` gitignored. Run `verify.ps1` in order: `blink` codegen check → `rojo sourcemap --include-non-scripts` → `selene src` → `stylua --check src tests` → `luau-lsp analyze` → `lune` `frktest` unit tests *(plus performance/world gates finalized in the next ticket)*.

### 2. Starter Kit Core Packages & Architecture
- **Day-0 Default Runtime Packages** (`wally.toml` + vendored single-file modules):
  - **Networking**: `Blink 0.18.9` generated typed buffer remotes (`Zap 0.6.29` fallback).
  - **Persistence (server)**: `lm-loleris/profilestore@1.0.3` (zero deps, `--!strict` exports, auto-switching to **`ProfileStore.Mock`** in automated Studio test contexts so playtests never fail with API Services off or corrupt saves).
  - **Lifecycle Cleanup**: `sleitnick/trove@1.8.0` (`--!strict`; do not bundle `Janitor` alongside it).
  - **Signals**: `data-oriented-house/lemonsignal@2.0` (strict variadic generics `Signal<T...>`).
  - **State & Replication**: `littensy/charm@0.11.1` + `littensy/charm-sync@0.4.1` (atomic signals + automatic server→client diff sync).
  - **UI Binding**: `centau/vide@0.4.1` + `littensy/vide-charm@0.4.1`.
  - **Input**: Roblox native **Input Action System (IAS)** (`InputContext`/`InputAction`/`InputBinding`) exclusively — zero third-party input package.
  - **Spatial Triggers**: Thin ~40-LOC `--!strict` `OverlapParams` helper for `<50` trigger volumes.
  - **Juice, Motion & Pooling (previously locked)**: `Fraktality/spr` (vendored single-file), Nevermore `Spring` (vendored single-file), `sleitnick/shake`, `pyseph/objectcache`.
- **Modular Bootstrapping**: Plain typed Server Services and Client Controllers booted via a lightweight ~40-LOC `Init()` → `Start()` loader (no archived/deprecated frameworks like Knit).
- **Opt-In Per Game / Explicitly Excluded**:
  - **Opt-in**: `ukendio/jecs@0.11.0` (high-entity ECS), `ldgerrits/quickzone@1.5.1` (100+ dense zones), `evaera/cmdr@1.13.1` (live-server human admin console), `paradoxum-games/lyra@0.6.1` (cross-player atomic trades / `>4 MB` sharding), `littensy/ripple@0.10.2` (already opt-in from Lighting/VFX).
  - **Excluded / Banned**: `evaera/promise` (plain untyped Lua; use native `task` + Blink `Yield: Coroutine`), `ProfileService`, `Reflex`, `Matter`, `ZonePlus`, and `Knit`.

### 3. Canonical UI / HUD Stack & Dual Preview Workflow
- **Framework**: **`Vide 0.4.1`** (`centau/vide@0.4.1`) + **`vide-charm@0.4.1`** (`vide.spring` for UI motion, `vide.strict = true` dev purity checks, compact flat sub-components to keep `luau-lsp` inference fast; `Fusion 0.3` and dormant `React-Lua` rejected).
- **Styling & Responsive Mobile/Desktop Contract**:
  - Typed **`Theme.luau`** design-token module (colors, typography, corner radii, spacing) instead of `.rbxmx`-heavy `StyleSheet`/`StyleRule` instances.
  - Every interactive HUD enforces `ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets` (`None` strictly for full-bleed backdrops/vignettes), flexbox layouts (`UIListLayout` + `UIFlexItem`), single root viewport-aware `UIScale` (`math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.65, 1.25)`), and `UISizeConstraint` keeping mobile touch targets `≥ 48×48` logical pixels.
- **Single-File Dual Preview (`*.story.luau` UI Stories)**:
  - Author every HUD panel with a companion `ComponentName.story.luau` in standard **UI Labs** Vide format.
  - **Human sign-off**: Free **UI Labs v1.6.1** Studio plugin (`asset/14293316215`, MIT, \$0) for live hot-reload + interactive sliders.
  - **Antigravity autonomous QA**: Thin ~30-LOC Starter Kit **`UiStoryMounter`** (stripped by Darklua on release) invoked via Studio MCP `execute_luau` to mount any **UI Story** into the 3D viewport, capture desktop & mobile `screen_capture` checks, and unmount cleanly.

### 4. Phase-1 Verification Smoke Tests & Domain Artifacts
- **Phase-1 Setup Plan smoke tests (no mid-map spike)**:
  1. `rokit add 1Axen/blink@0.18.9 && rokit install` on Windows 11 (auto-falling back to `red-blox/zap@0.6.29` if `.tar.gz` extraction fails).
  2. `scripts/sync-packages.ps1` (`wally` → `rojo sourcemap --include-non-scripts` → `wally-package-types`) + `luau-lsp 1.70.1` strict check on a sample `Vide 0.4.1` + `vide-charm` + `Blink` component (recording exact solver flag in `verify.ps1`).
  3. `lune` running a sample `frktest` unit test + `darklua process` release build confirming `__STUDIO_DEV__ = false` strips `StudioBridge` and `UiStoryMounter`.
  4. Studio MCP `execute_luau` mounting a sample **UI Story** via `UiStoryMounter` + `screen_capture` verification.
- **Domain artifacts recorded**: Added **UI Story** to [GLOSSARY.md](../../../GLOSSARY.md); created [ADR 0005](../../../docs/adr/0005-strict-luau-starter-kit-and-vide-ui-stack.md).
