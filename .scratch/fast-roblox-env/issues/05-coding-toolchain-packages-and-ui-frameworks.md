# Research Roblox Luau coding toolchain, core packages, and agent-friendly UI frameworks

Type: research
Status: resolved

## Question

Starting from the existing Rokit baseline (`rojo`, `lune`, `selene`, `stylua`, `luau-lsp`, `wally` with empty `wally.toml`), which strictly \$0 open-source Toolchain upgrades, Starter Kit Luau libraries, and UI frameworks give Antigravity maximum 1-week coding speed and reliability?

Investigate against primary sources (official GitHub repos, docs, and benchmarks):
1. **Toolchain upgrades**: Comparing `Wally` vs `Pesde` (current ecosystem adoption, Rokit integration, `luau-lsp` type compatibility, `lune` compatibility), `Darklua` (require-by-string bundling, dead-code/Studio-only zone stripping), `Blink` vs `Zap` (IDL-generated zero-overhead typed networking), `Asphalt` (typed asset sync), and headless testing frameworks (`Lune` custom runner vs `Jest-Lua` / `TestEZ` / `Frktest`).
2. **High-leverage Starter Kit packages** (all free/open-source, strict-Luau friendly, actively maintained):
   - Networking (`Blink`, `Zap`, `ByteNet`)
   - DataStore & Persistence (`ProfileStore`, `Lyr`, `ProfileService`)
   - Lifecycle & Cleanup (`Trove`, `Janitor`)
   - Signals & Promises (`LemonSignal`, `GoodSignal`, `Promise`)
   - State / ECS (`Charm`, `Jecs`, `Matter`, `Reflex`)
   - Spatial / Gameplay helpers (`ZonePlus`, `Cmdr`, `Spr`/`Ripple`, input & camera modules)
3. **Agent-friendly UI / HUD authoring**: Comparing **Vide**, **Fusion**, **React-Lua**, and thin typed Luau builders specifically for AI-agent authoring (token density, strict Luau typing, responsive desktop + mobile `UIScale`/`UIListLayout`/`UIFlexItem`, animation/juice integration, and visual previewing with tools like `UI Labs` or Studio MCP `screen_capture`).

## Answer

- **Package manager (`Wally + wally-package-types` over `Pesde` on Day 0)**: Keep Rokit + `wally 0.3.2` paired with `JohnnyMorganz/wally-package-types@1.7.0` (fixes Wally's dropped `export type` thunks for `luau-lsp`). Every recommended Roblox runtime library publishes first-class on Wally, avoiding `Pesde`'s Windows hardlink/locking friction and 0.7→0.8 sync-script churn; keep `Pesde@0.7.5` as an opt-in upgrade if a project later needs Lune-heavy third-party packages.
- **Typed buffer networking (`Blink` stable; `Zap` runner-up; skip `ByteNet`)**: Add `1Axen/blink@0.18.9` (pin stable, not `1.0.0-pre.*`) via Rokit. Its generator emits `--!strict`, `--!native`, `--!optimize 2`, and `--!nolint` guards from a single `.blink` IDL contract (`Yield: Coroutine`, `TypesOutput`), preventing agent remote-name/payload mismatches; fall back to Rust-based `red-blox/zap@0.6.29` (`.zip` Windows asset) if Rokit hits any `.tar.gz` caveat.
- **Release transforms & asset sync (`Darklua` + `Asphalt`)**: Add `seaofvoices/darklua@0.19.0` strictly for *release* builds (`src/` → `dist/`) to dead-code-strip `StudioBridge` and debug zones (not needed in dev because Roblox + `luau-lsp` natively resolve require-by-string and `.luaurc` aliases). Add `jackTabsCode/asphalt@2.0.2` (free Open Cloud upload + `asphalt sync studio` local mode) to generate typed Luau asset tables so Antigravity never hallucinates `rbxassetid://` strings.
- **Two-tier testing (`Lune + Frktest` + Studio MCP)**: `Jest-Lua` explicitly cannot run in Lune and `TestEZ` is dormant (2022–2023). Vendor `itsfrank/frktest@0.0.4` for sub-100ms pure-Luau unit tests and `@lune/roblox` static `.rbxl` audits, and run engine/DataStore/UI integration tests live via the Roblox Studio MCP **Connector** (`execute_luau`, `start_stop_play`, `screen_capture`).
- **Core Starter Kit packages**: Bundle `lm-loleris/profilestore@1.0.3` (zero deps, exported `Profile<T>` types, built-in `ProfileStore.Mock`; `ProfileService` is discontinued and `Lyra` pulls untyped `Promise`), `sleitnick/trove@1.8.0` (or `howmanysmall/janitor@1.18.3`), `data-oriented-house/lemonsignal@2.0` (strict `Signal<T...>`), `littensy/charm@0.11.1` + `charm-sync@0.4.1`, and Roblox's native **Input Action System (IAS)**. Skip `evaera/promise` (untyped Lua) and `ZonePlus` (stale since 2021/2024; use typed `OverlapParams` or `ldgerrits/quickzone@1.5.1`), and keep `ukendio/jecs@0.11.0` and `evaera/cmdr@1.13.1` opt-in per game (never `Matter` or `Reflex`).
- **UI / HUD framework (`Vide` + `vide-charm` + dual `UI Labs` / MCP preview)**: Standardize on `centau/vide@0.4.1` (active 2026 maintenance, `.luaurc` strict mode, lowest token verbosity, built-in `vide.spring`, native `vide-charm`) over `Fusion 0.3` (still tagged `v0.3-beta`, heavier `scope` threading boilerplate) and `React-Lua` (dormant since Dec 2024, high token/GC cost). Pair native `CoreUISafeInsets` + `UIListLayout`/`UIFlexItem` + viewport `UIScale` with shared `*.story.luau` files previewable by humans in free **UI Labs** (`v1.6.1`) and by Antigravity via a thin viewport `UiStoryMounter` + MCP `screen_capture`.

[Full research report](../../../docs/research/05-coding-toolchain-packages-and-ui-frameworks.md)
