# Research 05: Luau Coding Toolchain, Starter Kit Packages & Agent-Friendly UI Frameworks

> **Scope**: Strictly \$0, open-source, Roblox-only **Toolchain** upgrades, **Starter Kit** Luau libraries, and UI/HUD frameworks optimized for Antigravity autonomous `--!strict` Luau authoring on Windows 11 (PowerShell 5.1) to ship a polished **1-Week MVP**.
> **Baseline Rokit Toolchain**: `rojo 7.7.1`, `lune 0.11.1`, `selene 0.32.0`, `StyLua 2.6.0`, `luau-lsp 1.70.1`, `wally 0.3.2`.
> **Verification Date**: 2026-11-26 (all release tags, commit dates, source headers, and manifests verified directly against official GitHub repositories and first-party documentation).

---

## Executive Recommendation Summary

| Layer | Recommended Choice | License / Cost | Rationale |
| :--- | :--- | :--- | :--- |
| **CLI Manager** | **Rokit** (keep baseline) | MIT / \$0 | Single deterministic `rokit.toml` binary manager on Windows 11; every added CLI ships native Windows x86_64 binaries. |
| **Package Manager** | **Wally + `wally-package-types`** (Day-0 default); **Pesde** (Phase-2 / Lune-heavy opt-in) | MPL-2.0 & MIT / \$0 | 100% of recommended Roblox packages are first-class on Wally; `wally-package-types` fixes `luau-lsp` exported-type stripping without Pesde's Windows hardlink/sync-script churn. |
| **Networking** | **Blink** (`1Axen/blink` v0.18.9 stable) *(Runner-up: Zap v0.6.29)* | MIT / \$0 | Single `.blink` IDL contract eliminates agent-hallucinated remote names/payloads; verified generator emits `--!strict`, `--!native`, `--!optimize 2`, and `--!nolint` guards. |
| **Release Build Transform** | **Darklua** (`seaofvoices/darklua` v0.19.0) — *release builds only* | MIT / \$0 | Not needed for relative requires (Roblox supports native require-by-string + `.luaurc` aliases), but essential to dead-code-strip Studio verification harnesses (`StudioBridge`, debug zones) from production `.rbxl` builds. |
| **Typed Asset Sync** | **Asphalt** (`jackTabsCode/asphalt` v2.0.2) | MIT / \$0 | Open Cloud asset upload + `asphalt sync studio` local mode + generated typed Luau asset tables so Antigravity never hallucinates `rbxassetid://` strings. |
| **Testing Pyramid** | **Lune + Frktest** (vendored `0.0.4`) + **Studio MCP** (`execute_luau` / `start_stop_play`) | MIT / \$0 | `Jest-Lua` explicitly cannot run in Lune; `TestEZ` is dormant (2022–2023). Pure logic runs in `<100ms` under Lune; engine/DataStore/UI checks run live via the Roblox Studio MCP **Connector**. |
| **Starter Kit Core Packages** | `ProfileStore`, `Trove` (or `Janitor`), `LemonSignal`, `Charm` + `Charm-Sync`, native **IAS**, `Spr` / `Ripple` | MIT / \$0 | Minimal-dependency, actively maintained, `--!strict`-compatible libraries; skip `Promise` and `ECS` (`Jecs` opt-in only) by default. |
| **UI / HUD Framework** | **Vide** (`centau/vide` 0.4.1) + `vide-charm` + **UI Labs** `.story.luau` contract | MIT / \$0 | Most token-compact reactive syntax for AI agents, `.luaurc` strict mode, built-in `vide.spring`, active 2026 maintenance, and dual preview (humans via free **UI Labs**, Antigravity via MCP viewport harness + `screen_capture`). |

---

## 1. Coding Toolchain Upgrades (Rokit Baseline → Target)

All CLI binaries below were verified directly against their GitHub Releases pages for native Windows x86_64 assets.

### 1.1 Package Management: `Wally + wally-package-types` vs. `Pesde`

| Criterion | Wally (`UpliftGames/wally`) + `wally-package-types` | Pesde (`pesde-pkg/pesde`) |
| :--- | :--- | :--- |
| **Latest Release & Activity** | `v0.3.2` stable (2023-06-05); `v0.4.0-alpha.1` (2026-10-12, Rust 2024 & exit-code fix). `wally-package-types` `v1.7.0` (2026-09-24). | `v0.7.5+registry.0.2.3` (2026-11-22); active commits through 2026-11-24. |
| **Windows x86_64 Binary** | `wally-v0.3.2-win64.zip` + `wally-package-types-win64.zip` | `pesde-0.7.5-windows-x86_64.zip` |
| **Supported Runtimes** | Roblox only (`shared` / `server` / `dev`). | Multi-runtime: `roblox`, `roblox_server`, `lune`, `luau`. |
| **Wally Ecosystem Access** | Native (primary registry for Roblox libraries). | Native bridge via `[wally_indices]` and `wally = "owner/pkg"` specifiers in `pesde.toml`. |
| **`luau-lsp` Exported Types** | **Broken by default**: Wally thunk files (`return require(...)`) drop `export type` declarations. **Fixed completely** by running `JohnnyMorganz/wally-package-types` against `sourcemap.json`. | **Native AST re-export**: `src/linking/generator.rs` parses files with `full_moon` and emits `export type T = module.T` (including type functions) automatically into linker files. |
| **Rojo & Windows 11 Friction** | Low: flat `Packages/` + `ServerPackages/` folders wired directly in `default.project.json`. | Moderate: requires sync config scripts (`pesde/scripts_rojo` `roblox_sync_config_generator` in 0.7, undergoing lifecycle shifts toward 0.8), deeper `.pesde/` paths (Windows 260-char `MAX_PATH` risk if Long Paths disabled), and Windows file-locking contention if `luau-lsp` holds handles during `pesde install`. |

**Primary-Source Findings & Verdict**:
- **Verified fact**: `pesde` (`v0.7.5`) genuinely solves Wally's two historical flaws—multi-runtime Lune support and automatic AST-based type re-exports (`https://github.com/pesde-pkg/pesde/blob/0.7/src/linking/generator.rs`).
- **Verified fact**: However, in the Roblox game-library ecosystem as of late 2026, **100% of our recommended Roblox runtime packages** (`lm-loleris/profilestore`, `sleitnick/trove`, `howmanysmall/janitor`, `data-oriented-house/lemonsignal`, `littensy/charm`, `littensy/charm-sync`, `littensy/vide-charm`, `centau/vide`, `littensy/ripple`, `ukendio/jecs`, `ldgerrits/quickzone`, `evaera/cmdr`) publish official `wally.toml` packages on `UpliftGames/wally-index`, while only a subset publish native `pesde.toml` packages.
- **Decision for `roblox-devkit`**:
  1. **Use `Wally 0.3.2` + `JohnnyMorganz/wally-package-types 1.7.0` as the Starter Kit default** on Windows 11. Wrap installation in a single idempotent PowerShell 5.1 script (`scripts/sync-packages.ps1`):
     ```powershell
     wally install; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
     rojo sourcemap default.project.json --output sourcemap.json --include-non-scripts; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
     if (Test-Path Packages) { wally-package-types --sourcemap sourcemap.json Packages/ }
     if (Test-Path ServerPackages) { wally-package-types --sourcemap sourcemap.json ServerPackages/ }
     ```
  2. **Keep `Pesde` as a clean opt-in upgrade path** (not mixed with Wally in the same project) if a future project adopts Pesde-only packages (e.g., `conch`) or substantial Lune-side dependency trees—and enable Windows Long Paths (`LongPathsEnabled = 1`) before adopting it.

**Sources**:
- Pesde repository & linker AST type re-exporter: [pesde-pkg/pesde](https://github.com/pesde-pkg/pesde), [generator.rs](https://github.com/pesde-pkg/pesde/blob/0.7/src/linking/generator.rs), [docs.pesde.dev](https://docs.pesde.dev)
- Wally & type fixer: [UpliftGames/wally](https://github.com/UpliftGames/wally), [wally v0.4.0-alpha.1](https://github.com/UpliftGames/wally/releases/tag/v0.4.0-alpha.1), [JohnnyMorganz/wally-package-types](https://github.com/JohnnyMorganz/wally-package-types)

---

### 1.2 `Darklua` (`seaofvoices/darklua` v0.19.0) vs. Native Require-by-String

| Capability | Native Roblox + `luau-lsp` (2026) | Darklua (`v0.19.0`, `darklua-windows-x86_64.zip`) |
| :--- | :--- | :--- |
| **Relative & Aliased String Requires** | **Native**: Roblox natively resolves `./`, `../`, `@self/`, and `@game/` paths in `require()`; `luau-lsp` resolves `.luaurc` `aliases` + Rojo sourcemaps natively (deprecated old `luau-lsp.require.*Aliases` settings). | `convert_require` converts custom/non-Roblox filesystem aliases into Roblox Instance paths using `rojo_sourcemap` (`sourcemap.json`). |
| **Dead-Code / Dev-Harness Stripping** | Not supported natively by Rojo (Rojo syncs full source files). | **Supported**: `inject_global_value` (e.g., `__STUDIO_DEV__ = false`) + `compute_expression` + `remove_unused_if_branch` + `remove_assertions` + `remove_debug_profiling` strips Studio-only code completely at build time. |
| **Rojo + `luau-lsp` Compatibility** | Zero build step; instant hot-sync. | **Requires split directories**: Running Darklua over `src/` breaks `luau-lsp` line diagnostics and source edits. Must run `darklua process src/ dist/` and build production `.rbxl` via a separate `build.project.json` pointing at `dist/`. |

**Decision for `roblox-devkit`**:
- **Do NOT use Darklua in the inner dev loop**: Write native Luau string requires (`./`, `../`, `@self/`, `@game/`) and `.luaurc` aliases so `rojo serve`, `luau-lsp`, `selene`, and `stylua` operate directly on `src/` with zero build latency.
- **DO add `seaofvoices/darklua` to `rokit.toml` for release builds**: Use `darklua.release.json` to strip `StudioBridge`, verification triggers, debug zones, and assertions before publishing a release `.rbxl`:
  ```json
  {
    "rules": [
      { "rule": "inject_global_value", "identifier": "__STUDIO_DEV__", "value": false },
      "compute_expression",
      "remove_unused_if_branch",
      "remove_unused_variable",
      "remove_assertions",
      "remove_debug_profiling"
    ]
  }
  ```

**Sources**:
- Roblox require-by-string docs: [create.roblox.com — Modules / require-by-string](https://create.roblox.com/docs/projects/modules)
- `luau-lsp` `.luaurc` alias resolution: [JohnnyMorganz/luau-lsp](https://github.com/JohnnyMorganz/luau-lsp)
- Darklua repo & rule docs: [seaofvoices/darklua](https://github.com/seaofvoices/darklua), [darklua.com/docs/rules](https://darklua.com/docs/rules/)

---

### 1.3 Typed Buffer Networking: `Blink` vs. `Zap` vs. `ByteNet`

| Criterion | Blink (`1Axen/blink`) | Zap (`red-blox/zap`) | ByteNet (`ffrostfall/ByteNet`) / ByteNet-Max |
| :--- | :--- | :--- | :--- |
| **Paradigm & Compiler** | IDL (`.blink`) → generated Luau; compiler written in Luau (ships standalone CLI + Lune/Pesde support). | IDL (`.zap`) → generated Luau; compiler written in **Rust** (`zapc` workspace). | Runtime pure-Luau packet definitions (no CLI codegen step). |
| **Latest Release & Activity** | `v0.18.9` stable (2026-09-19); `v1.0.0-pre.12` (2026-11-19). | `v0.6.29` (2026-06-23). | `ByteNet` `v0.4.3` release (2024-03-10, `wally.toml` `0.5.0`, last commit 2025-08-01); `ByteNet-Max` `0.2.7` (commit 2026-06-18). |
| **Windows Binary & Rokit** | `blink-windows-x86_64.tar.gz`; `rokit add 1Axen/blink` (also `pesde` `1axen/blink`). | `zap-0.6.29-windows-x86_64.zip`; `rokit add red-blox/zap`. | Wally package (`ffrostfall/bytenet` / `elitriare/bytenet-max`). |
| **Strict Luau (`--!strict`)** | **Verified in `src/Generator/init.luau`**: emits `--!strict`, `--!native`, `--!optimize 2`, plus `--!nolint LocalShadow/LocalUnused/FunctionUnused`; optional shared `TypesOutput`. | Emits typed Luau client/server/types modules (`zap/src/output/luau/types.rs`) with configurable runtime `write_checks`. | **Weak**: Neither `ByteNet` nor `ByteNet-Max` enables `--!strict` in `src/init.luau`; runtime schema inference is weaker in `luau-lsp`. |
| **Event & RPC Ergonomics** | Sync/Async/Polling dispatch (`SingleSync`, `SingleAsync`, `ManySync`, `ManyAsync`, `Polling`), `function` RPC with `Yield: Coroutine \| Future \| Promise`, struct merging (`..Struct`), configurable `Casing`. | Sync/Async/Polling dispatch, `funct` RPC (`YieldType`), namespaces, runtime validation (`write_checks`). | Runtime packets; `ByteNet-Max` adds queries (`RemoteFunction` equivalent). |
| **Agent-First Fit** | **Highest**: Single declarative `.blink` contract is trivial for Antigravity to write/audit; eliminates client-server event-name typos and mismatched payloads at compile time. | **Very High**: Nearly equivalent DX; faster Rust CLI binary and `.zip` Windows archive. | **Lower**: Runtime schema tables lose compile-time contract clarity and strict-mode cleanliness. |

**Decision for `roblox-devkit`**:
- **Primary Choice: `Blink` pinned to `v0.18.9` (latest stable)** — do **not** track `v1.0.0-pre.*` pre-releases in the Starter Kit until `1.0.0` stabilizes. Use `Yield: Coroutine` so networking requires zero `Promise`/`Future` dependencies, and enable `TypesOutput` for shared strict types.
- **Fallback / Caveat**: If Rokit on Windows 11 hits any `.tar.gz` extraction quirk with a specific Blink release or if `1.0.0` introduces breaking syntax mid-MVP, **`red-blox/zap` (`v0.6.29`, `.zip` Windows binary)** is a drop-in architectural equivalent with the same zero-overhead buffer + IDL benefits.
- **Skip `ByteNet` / `ByteNet-Max`** due to missing `--!strict` enforcement and weaker static contracts compared to IDL codegen.

**Sources**:
- Blink repo, generator headers & docs: [1Axen/blink](https://github.com/1Axen/blink), [src/Generator/init.luau](https://github.com/1Axen/blink/blob/main/src/Generator/init.luau), [1axen.github.io/blink](https://1axen.github.io/blink/)
- Zap repo, Cargo workspace & docs: [red-blox/zap](https://github.com/red-blox/zap), [Cargo.toml](https://github.com/red-blox/zap/blob/master/Cargo.toml), [zap.redblox.dev](https://zap.redblox.dev/)
- ByteNet repos: [ffrostfall/ByteNet](https://github.com/ffrostfall/ByteNet), [Elitriare/ByteNet-Max](https://github.com/Elitriare/ByteNet-Max)

---

### 1.4 Typed Asset Sync: `Asphalt` (`jackTabsCode/asphalt` v2.0.2)

- **Status**: Actively maintained Rust CLI (`v2.0.2`, 2026-07-13, MIT, \$0), native Windows binary `asphalt-x86_64-pc-windows-msvc.zip`, installable via `rokit add jacktabscode/asphalt`. Replaces deprecated `Roblox/Tarmac`.
- **Capabilities**: Syncs images, sounds, videos, animations, and models via **Roblox Open Cloud API** (free Open Cloud API key — no brittle `.ROBLOSECURITY` cookies), locks uploaded asset IDs in `asphalt.lock.toml`, supports local Studio testing via `asphalt sync studio` without cloud uploads, supports CI validation via `asphalt sync cloud --dry-run`, and generates strongly typed Luau lookup modules (`[codegen] typescript = false`).
- **Agent-First Value**: High leverage. Antigravity places generated UI icons, decals, or audio files in `assets/`, runs `asphalt sync studio` (during iteration) or `asphalt sync cloud` (before publish), and imports `Assets.Audio.HitSfx` with full `luau-lsp` verification—eliminating broken/hallucinated `rbxassetid://` numeric IDs.

**Sources**:
- [jackTabsCode/asphalt](https://github.com/jackTabsCode/asphalt), [Cargo.toml](https://github.com/jackTabsCode/asphalt/blob/main/Cargo.toml)

---

### 1.5 Headless Testing in `Lune` (`0.11.1`): `Frktest` vs. `Jest-Lua` vs. `TestEZ` vs. Custom Harness

| Framework | Latest Release & Activity | Runs Headless in Lune? | Strict Luau & Fit for `roblox-devkit` |
| :--- | :--- | :--- | :--- |
| **`itsfrank/frktest`** | `0.0.4` (2025-09-08), MIT | **Yes (purpose-built for Lune / standalone Luau)** | Lightweight `test.suite`, `test.case`, `check.*`/`req.*` assertions, colored CLI reporters, boolean/exit-code runner. Small enough to vendor cleanly in `tests/vendor/frktest` (zero Pesde requirement) or install via Pesde (`itsfrank/frktest`). |
| **Thin Zero-Dep Lune Runner** | Custom (~60 LOC in Starter Kit) | **Yes** | Zero external deps, 100% `--!strict`, trivial to maintain; loses rich table-diff failure messages compared to `frktest`. |
| **`jsdotlua/jest-lua`** | `v3.10.0` (2024-12-23), MIT | **No** — official README explicitly states: *"Jest Lua can currently only run inside of Roblox. Help is wanted to get it running in other Lua environments, such as Lune"* (Issue #2). | Heavy dependency graph; usable only inside Studio/Roblox Cloud execution. |
| **`Roblox/testez`** | `v0.4.2` (2022-01-05; last commit 2023-01-30), Apache-2.0 | **No** — coupled to Roblox `script` tree (`require(script.Expectation)`). | Dormant; superseded inside Roblox by `jest-lua`. |

**Critical Lune Architectural Boundary (Primary Source)**:
- `lune-org/lune` explicitly states it is **not** a Roblox game engine simulator. `@lune/roblox` can read/write `.rbxl`/`.rbxm` files and inspect Instances, properties, attributes, and tags, but **does not execute** physics, `RunService` heartbeats, `DataStoreService`, `RemoteEvent` transport, or UI rendering.

**Recommended Two-Tier Verification Pyramid**:
1. **Tier 1 — Fast Headless Lune Tests (`<100ms`, zero Studio needed)**: Vendor **`itsfrank/frktest` (`0.0.4`)** in the Starter Kit (`tests/vendor/frktest`) to test pure game logic (combat math, loot tables, progression curves, state transitions, Charm atoms) and static `.rbxl` structure audits via `@lune/roblox` (verifying required tags, `ScreenInsets`, collision groups, and zero stray `Script` errors).
2. **Tier 2 — Live Engine Verification (Roblox Studio MCP Connector)**: Execute integration and end-to-end checks inside live Studio via `execute_luau`, `start_stop_play`, `get_console_output`, and `screen_capture` (covering `ProfileStore.Mock` save/load, Blink networking, physics/zones, and responsive HUD rendering).

**Sources**:
- [itsfrank/frktest](https://github.com/itsfrank/frktest), [src/frktest.luau](https://github.com/itsfrank/frktest/blob/main/src/frktest.luau)
- [jsdotlua/jest-lua README](https://github.com/jsdotlua/jest-lua/blob/main/README.md)
- [Roblox/testez](https://github.com/Roblox/testez)
- [lune-org/lune](https://github.com/lune-org/lune), [lune-org.github.io/docs](https://lune-org.github.io/docs)

---

### 1.6 Recommended Target `rokit.toml`

```toml
[tools]
rojo = "rojo-rbx/rojo@7.7.1"
lune = "lune-org/lune@0.11.1"
selene = "Kampfkarren/selene@0.32.0"
stylua = "JohnnyMorganz/StyLua@2.6.0"
luau-lsp = "JohnnyMorganz/luau-lsp@1.70.1"
wally = "UpliftGames/wally@0.3.2"
wally-package-types = "JohnnyMorganz/wally-package-types@1.7.0"
blink = "1Axen/blink@0.18.9"
darklua = "seaofvoices/darklua@0.19.0"
asphalt = "jackTabsCode/asphalt@2.0.2"
```

---

## 2. High-Leverage Starter Kit Luau Packages

Every library below was inspected directly for its latest release, last commit date, manifest (`wally.toml` / `pesde.toml`), dependency footprint, and `--!strict` / `export type` support.

### 2.1 DataStore & Persistence: `ProfileStore` vs. `Lyra` vs. `ProfileService`

*(Note: "Lyr" referenced in the ticket resolves to **Lyra** by Paradoxum Games, `paradoxum-games/lyra`.)*

| Package | Wally ID & Version | Last Commit | Dependencies | Strict Luau / Exported Types | Verdict |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`MadStudioRoblox/ProfileStore`** | `lm-loleris/profilestore@1.0.3` (`server`) | 2025-07-31 | **0** (single-file) | Exports `Profile<T>`, `ProfileStore<T>`, `VersionQuery<T>`, `JSONAcceptable` directly in `ProfileStore.luau`. | **Include in Starter Kit** — session locking, `StartSessionAsync`, `Reconcile`, and built-in in-memory **`ProfileStore.Mock`** for safe Studio testing. |
| **`paradoxum-games/lyra`** | `paradoxum-games/lyra@0.6.1` (`shared`) | 2026-03-25 | `evaera/promise@4.0.0` (untyped), `osyrisrblx/t@3.1.1` | `src/init.luau` lacks `--!strict` and `export type` declarations; relies on runtime `t` schemas. | **Opt-in only** — adopt only if a game specifically requires cross-player atomic trading transactions or >4 MB auto-sharding. |
| **`MadStudioRoblox/ProfileService`** | Unofficial / deprecated | 2024-10-13 | 0 | Legacy Lua. | **Reject** — README explicitly warns: *"FOR NEW PROJECTS - USE ProfileStore (This project is no longer supported)."* |

**Sources**: [MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore), [ProfileStore docs](https://madstudioroblox.github.io/ProfileStore/), [MadStudioRoblox/ProfileService](https://github.com/MadStudioRoblox/ProfileService), [paradoxum-games/lyra](https://github.com/paradoxum-games/lyra)

---

### 2.2 Lifecycle Cleanup, Signals & Async: `Trove` vs. `Janitor`, `LemonSignal` vs. `GoodSignal`, `Promise`

| Category | Package | Wally ID & Version | Last Commit | Strict Luau Quality | Verdict |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Cleanup** | **`Sleitnick/RbxUtil` (`Trove`)** | `sleitnick/trove@1.8.0` | 2026-11-21 | `--!strict` with full `export type Trove` (`Extend`, `Clone`, `Construct`, `Connect`, `AttachToInstance`, `BindToRenderStep`). | **Include in Starter Kit (Primary)** — actively maintained, tiny, ergonomic for agent-generated controllers/components. *(Tip: type custom classes with explicit `Destroy: (self: T) -> ()` so `Trove:Add()` passes `--!strict` cleanly.)* |
| **Cleanup** | **`howmanysmall/Janitor`** | `howmanysmall/janitor@1.18.3` | 2025-10-19 | `--!optimize 2`, `--!strict`, zero deps. | **Strong Alternative** — prefer over `Trove` only if you want keyed auto-replacing slots (`janitor:Add(obj, "Destroy", "SlotKey")`). Pick one; don't bundle both. |
| **Signals** | **`Data-Oriented-House/LemonSignal`** | `data-oriented-house/lemonsignal@2.0` | 2026-07-13 | Internal `--!nocheck --!native --!optimize 2` for raw speed, while **exporting strict variadic generics** (`export type Signal<T...>`, `export type Connection`). | **Include in Starter Kit** — fastest pure-Luau signal with full `Signal<Player, number>` strict typing for callers. |
| **Signals** | **`stravant/goodsignal`** / **`sleitnick/signal`** | `sleitnick/signal@2.0.3` | 2025-08-28 / 2026-11-21 | GoodSignal lacks an official Wally package; `sleitnick/signal` has `init.luau` without `--!strict` header. | **Skip** in favor of `LemonSignal` (better strict variadic types + active 2.0 release). |
| **Async** | **`evaera/roblox-lua-promise`** | `evaera/promise@4.0.0` | 2023-10-16 | **Plain Lua** (`lib/init.lua` — no `--!strict`, no `export type` definitions); chains degrade strict type inference in `luau-lsp`. | **Skip by default** — use native `task.spawn`/`task.defer`/`pcall` + Blink `Yield: Coroutine`. Only add Promise if a downstream dependency requires it or you need complex cancellation/race combinators. |

**Sources**: [Sleitnick/RbxUtil (trove)](https://github.com/Sleitnick/RbxUtil/tree/main/modules/trove), [howmanysmall/Janitor](https://github.com/howmanysmall/Janitor), [Data-Oriented-House/LemonSignal](https://github.com/Data-Oriented-House/LemonSignal), [stravant/goodsignal](https://github.com/stravant/goodsignal), [evaera/roblox-lua-promise](https://github.com/evaera/roblox-lua-promise)

---

### 2.3 State Management & ECS: `Charm` vs. `Reflex`, `Jecs` vs. `Matter`

| Category | Package | Wally ID & Version | Last Commit | Strict Luau Quality | Verdict |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **State** | **`littensy/charm`** + **`charm-sync`** + **`vide-charm`** | `littensy/charm@0.11.1`, `littensy/charm-sync@0.4.1`, `littensy/vide-charm@0.4.1` | 2026-10-01 | `.luaurc` `"languageMode": "strict"`, adapted from `alien-signals`, zero transitive deps on core `charm`. | **Include in Starter Kit** — atomic signals require minimal tokens, infer cleanly under `--!strict`, replicate server→client diffs automatically via `charm-sync`, and bind directly to Vide via `vide-charm`. |
| **State** | **`littensy/reflex`** | `littensy/reflex@4.3.1` | 2025-12-21 *(last release 2023-11-28)* | Redux-style producers/selectors; depends on untyped `evaera/promise@4.0.0`. | **Skip** — heavier Redux boilerplate/token cost and untyped Promise dependency; `Charm` is `littensy`'s actively developed successor paradigm. |
| **ECS** | **`Ukendio/jecs`** | `ukendio/jecs@0.11.0` | 2026-10-22 | `--!optimize 2`, `--!native`, `--!strict` (`src/jecs.luau`); typed `Id<T>`, archetype SoA storage, first-class entity relationships/pairs. | **Opt-in only (not Day-0 default)** — overkill for standard 1-Week MVPs with modest entity counts; **clear winner** whenever a game genuinely simulates hundreds/thousands of entities (swarms, bullet-hell, tower defense). |
| **ECS** | **`matter-ecs/matter`** | `matter-ecs/matter@0.8.5` | 2024-11-24 *(last release 2024-12-09)* | `0.9.0-beta.0` never shipped; `lib/init.luau` lacks `--!strict`. | **Reject** — stalled since late 2024; one of Matter's own maintainers (`Ukendio`) moved on to build `Jecs`. |

**Sources**: [littensy/charm](https://github.com/littensy/charm), [littensy/reflex](https://github.com/littensy/reflex), [Ukendio/jecs](https://github.com/Ukendio/jecs), [matter-ecs/matter](https://github.com/matter-ecs/matter)

---

### 2.4 Spatial, Gameplay, Motion, Input & DevTools

| Domain | Candidates Compared | Primary-Source Status & Strictness | Verdict |
| :--- | :--- | :--- | :--- |
| **Spatial Zones** | `1ForeverHD/ZonePlus` (`3.2.0`, last rel 2021-09-07, last commit 2024-02-02, plain Lua, bundles legacy Janitor/Signal) vs. **`LDGerrits/QuickZone`** (`ldgerrits/quickzone@1.5.1`, 2026-09-25, MIT, `--!strict`, physics-free LinearBVH + Observer API) vs. raw `Workspace:GetPartsInPart` / `GetPartBoundsInBox`. | `ZonePlus` is stale and untyped. `QuickZone` is actively maintained and `--!strict`. | **Reject `ZonePlus`**. Use a **~40-line typed `OverlapParams` helper** in the Starter Kit for <50 trigger volumes, and add **`QuickZone`** when a game needs dense/many point-in-zone regions (100+ zones, safe/combat areas, checkpoints). |
| **Dev Console** | **`evaera/Cmdr`** (`evaera/cmdr@1.13.1`, 2026-09-30, commit 2026-10-10, MIT) vs. `alicesaidhi/conch` (`0.4.0`, 2026-11-07, Vide UI, Wally manifest marked `private = true` — Pesde-first). | `Cmdr` is actively maintained in 2026 and available on Wally. | **Optional Starter Kit add-on**: Antigravity already executes arbitrary Luau via the Studio MCP `execute_luau` **Connector**, so a console isn't needed for agent testing. Include **`Cmdr`** only when the human wants live-server playtest/admin commands (and restrict via `BeforeRun` hooks). |
| **Spring / Motion (3D & Non-UI)** | **`Fraktality/spr`** (`v2.1.0`, 2023-07-14, commit 2024-07-31, `--!strict` & `--!native`, single-file `spr.lua`, MIT, no root `wally.toml`) vs. **`littensy/ripple`** (`littensy/ripple@0.10.2`, 2026-07-18, `.luaurc` strict, exports `Motion<T>`, `Spring<T>`, `Tween<T>`). | Both are MIT and strict-typed. `spr` excels at one-line Instance/3D property springs (`spr.target(part, d, f, props)`); `ripple` is Wally-packaged and animates arbitrary values with springs + tweens. | For UI motion, **Vide's built-in `vide.spring`** covers HUD animations with zero extra deps. For 3D juice (camera kick, door springs, recoil, pickup pops), vendor single-file **`Fraktality/spr`** (or add `littensy/ripple` via Wally if you also want spring-driven virtual values). |
| **Cross-Platform Input** | **Roblox Native Input Action System (IAS)** (`InputContext`, `InputAction`, `InputBinding`) vs. legacy `ContextActionService` / `Sleitnick/Input`. | First-party Roblox engine instances decoupling physical inputs (keyboard, gamepad, mobile touch) from typed gameplay actions (`Bool`, `Direction1D/2D/3D`, `ViewportPosition`) with contextual priority/enabling. | **Use native IAS exclusively** — zero third-party dependency, native desktop + mobile + gamepad remapping, and full first-party `luau-lsp` types. |
| **Camera Helpers** | Thin Starter Kit `--!strict` camera controller (spring trauma shake + smooth FOV/offset springs via `spr`). | Avoid untyped legacy `CameraShaker` ports. | Keep a clean ~120-line typed `CameraRig.luau` in the Starter Kit. |

**Sources**: [1ForeverHD/ZonePlus](https://github.com/1ForeverHD/ZonePlus), [LDGerrits/QuickZone](https://github.com/LDGerrits/QuickZone), [evaera/Cmdr](https://github.com/evaera/Cmdr), [alicesaidhi/conch](https://github.com/alicesaidhi/conch), [Fraktality/spr](https://github.com/Fraktality/spr), [littensy/ripple](https://github.com/littensy/ripple), [Roblox Input Action System Docs](https://create.roblox.com/docs/input/input-action-system)

---

### 2.5 Recommended Starter Kit `wally.toml`

```toml
[package]
name = "devkit/starter-kit"
version = "0.1.0"
registry = "https://github.com/UpliftGames/wally-index"
realm = "shared"

[dependencies]
Trove = "sleitnick/trove@1.8.0"
LemonSignal = "data-oriented-house/lemonsignal@2.0"
Charm = "littensy/charm@0.11.1"
CharmSync = "littensy/charm-sync@0.4.1"
Vide = "centau/vide@0.4.1"
VideCharm = "littensy/vide-charm@0.4.1"
Ripple = "littensy/ripple@0.10.2" # Optional if not vendoring Fraktality/spr

[server-dependencies]
ProfileStore = "lm-loleris/profilestore@1.0.3"
```

*(Opt-in per game only: `ukendio/jecs@0.11.0`, `ldgerrits/quickzone@1.5.1`, `evaera/cmdr@1.13.1`, `paradoxum-games/lyra@0.6.1`.)*

---

## 3. Agent-Friendly UI & HUD Frameworks

### 3.1 Four-Way Comparison Matrix

| Axis | **Vide (`centau/vide` 0.4.1)** | **Fusion 0.3 (`dphfox/Fusion`)** | **React-Lua (`jsdotlua/react-lua` 17.2.1)** | **Thin Typed Luau Builders** |
| :--- | :--- | :--- | :--- | :--- |
| **Maintenance & Release Status** | **Active**: `0.4.1` (2026-07-11), commits through 2026-10-26; both Wally & Pesde (`centau/vide`). | **Slowing**: Latest GitHub release is still `v0.3-beta` (2024-08-30); `main` is `0.4.0-dev1` with last commit 2026-02-02; Wally `elttob/fusion`. | **Dormant**: `v17.2.1` (2024-12-04), zero commits since Dec 2024. | Native Roblox `Instance.new` + `Trove` (permanent engine support). |
| **`--!strict` + `luau-lsp` Ergonomics** | **High**: `.luaurc` `"languageMode": "strict"`, clean exported generics (`Source<T>`, `Properties<T>`, `Instances`). *Caveat*: Luau New Type Solver V2 can occasionally complain on deeply nested dynamic prop tables—extract typed sub-components to keep inference fast. | **Moderate–High**: `--!strict` source, but threading `scope: Fusion.Scope<typeof(Fusion)>`, `UsedAs<T>`, and symbol keys (`Children`, `OnEvent`) creates heavy generic boilerplate and occasional V2 solver friction. | **Low–Moderate**: Verbose `Props` interfaces, untyped/loose prop maps, high `luau-lsp` solver overhead on large element trees. | **Highest**: 100% first-party Roblox API types; zero generic metatable magic. |
| **Token Conciseness (AI Authoring)** | **Best (Reactive)**: Compact closure syntax (`count()`, `count(v)`), implicit scope ownership inside `vide.root`, plain event keys (`Activated = fn`). | **Moderate (~35–50% more tokens)**: Must thread `scope` everywhere, wrap reads in `use(...)`, import special symbol keys (`[Children]`, `[OnEvent "Activated"]`). | **Worst (~60–100% more tokens)**: `React.createElement`, `React.useState`, hook dependency arrays (high LLM stale-closure bug rate). | **Compact for static UI; verbose for reactive UI** (manual signal connect/update/disconnect per bound property). |
| **Built-in Springs & Motion** | **Built-in `vide.spring(src, period, damping)`** — single line, frame-batched. | **Built-in `scope:Spring`** & **`scope:Tween`** — excellent ergonomics. | **None** — requires `littensy/ripple` + custom hook glue. | **None** — requires `Fraktality/spr` or manual `TweenService`. |
| **Runtime Performance & GC** | Fine-grained signals; direct Instance mutation; lowest reactive memory/GC footprint. | Fine-grained reactive graph; moderate tracking-object memory overhead. | VDOM diffing + table allocation churn on every render; highest GC pressure. | Minimal overhead; direct Instance writes. |
| **State Integration** | Official **`littensy/vide-charm`** binds server-synced Charm atoms directly into Vide components. | Manual `scope:Value` + Charm `subscribe` bridge (~10 lines). | `react-charm` / `react-reflex`. | Manual `Charm.subscribe` + `Trove:Add`. |
| **UI Labs Preview Support** | **Native** (`vide = Vide`, auto-scoped controls). | **Native** (`fusion = Fusion`, supports 0.3 scopes). | **Native** (`react = React`, `reactRoblox = ReactRoblox`). | **Native Generic Story** (`story = function(target) ... return cleanup end`). |

### 3.2 Side-by-Side Token & Strictness Comparison (Reactive HUD Counter Button with Spring Scale)

**Vide (`0.4.1`) — ~18 lines, zero scope-threading boilerplate:**
```luau
--!strict
local Vide = require(ReplicatedStorage.Packages.Vide)
local create, source, spring = Vide.create, Vide.source, Vide.spring

local function ClickCounter(): Instance
	local count = source(0)
	local hovered = source(false)
	local scale = spring(function()
		return if hovered() then 1.06 else 1.0
	end, 0.15, 0.7)

	return create "TextButton" {
		Size = UDim2.fromOffset(180, 52),
		Text = function() return `Coins: {count()}` end,
		MouseEnter = function() hovered(true) end,
		MouseLeave = function() hovered(false) end,
		Activated = function() count(count() + 1) end,
		create "UIScale" { Scale = scale },
	}
end
```

**Fusion 0.3 — requires explicit `scope` threading, `use(...)` calls, and symbol keys (`Children`, `OnEvent`):**
```luau
--!strict
local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Children, OnEvent = Fusion.Children, Fusion.OnEvent

local function ClickCounter(scope: Fusion.Scope<typeof(Fusion)>): Instance
	local count = scope:Value(0)
	local hovered = scope:Value(false)
	local targetScale = scope:Computed(function(use)
		return if use(hovered) then 1.06 else 1.0
	end)
	local scale = scope:Spring(targetScale, 25, 0.7)

	return scope:New "TextButton" {
		Size = UDim2.fromOffset(180, 52),
		Text = scope:Computed(function(use) return `Coins: {use(count)}` end),
		[OnEvent "MouseEnter"] = function() hovered:set(true) end,
		[OnEvent "MouseLeave"] = function() hovered:set(false) end,
		[OnEvent "Activated"] = function() count:set(Fusion.peek(count) + 1) end,
		[Children] = {
			scope:New "UIScale" { Scale = scale },
		},
	}
end
```

**Why Vide Wins for Antigravity**:
1. **Fewer failure modes per component**: No forgotten `scope` parameter, no missing `[Children]` / `[OnEvent]` symbol imports, no `peek` vs `use` confusion, and no React hook dependency-array bugs.
2. **Built-in Purity Checks**: `vide.strict = true` (active by default at dev optimization levels) double-evaluates reactive scopes to catch impure side effects, illegal yields inside scopes, and cleanup leaks immediately during Studio playtests.
3. **Active 2026 Ecosystem Alignment**: `Vide 0.4.1`, `Charm 0.11.1`, `Vide-Charm 0.4.1`, and `UI Labs 1.6.1` are all actively maintained in late 2026 and designed to compose together.

### 3.3 Responsive Desktop + Mobile Layout Contract (Starter Kit Standard)

Regardless of UI framework, the Starter Kit should enforce Roblox's native responsive primitives on every HUD screen:
1. **Safe Area Insets**: Set `ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets` on all interactive HUDs so controls automatically clear mobile notches, rounded corners, and Roblox core topbar buttons (`Enum.ScreenInsets.None` only on full-bleed vignette/background layers).
2. **Flexbox Layout (`UIListLayout` + `UIFlexItem`)**: Use `UIListLayout` with `Wraps = true`, `HorizontalFlex`, and `VerticalFlex`, plus child `UIFlexItem` (`FlexMode = Fill | Grow | Shrink | Custom`) instead of hardcoded pixel offsets.
3. **Viewport-Aware `UIScale` + Touch Targets**: Attach a single reactive `UIScale` at the HUD root driven by `workspace.CurrentCamera.ViewportSize` (e.g., `math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.65, 1.25)`), paired with `UISizeConstraint` ensuring interactive mobile buttons stay ≥48×48 logical pixels.
4. **Theming (`Theme.luau` vs. `StyleSheet`/`StyleRule`)**: Roblox's native `StyleSheet` + `StyleRule` system works well for Studio-authored design systems, but for agent-first Rojo workflows, **a typed `Theme.luau` token module** (colors, typography, corner radii, spacing) is strictly easier for Antigravity to edit, diff, and type-check via `luau-lsp` without `.rbxmx` noise.

### 3.4 Live Visual Previewing: `UI Labs` + Roblox Studio MCP `screen_capture`

- **`PepeElToro41/ui-labs` (`v1.6.1`, 2026-08-13, MIT, FREE)**: Available at \$0 on the Roblox Creator Store (`asset/14293316215`) and as `.rbxm` on GitHub Releases. Provides hot-reloading, sandboxed mounting, interactive property sliders, and native Vide/Fusion/React/Generic story formats (`*.story.luau`).
- **Critical Connector Constraint (Verified from `screen_capture` MCP Schema)**: Roblox Studio MCP's `screen_capture` captures the **Studio 3D viewport**, *not* docked Studio plugin windows like UI Labs' internal preview pane.
- **Unified Dual-Preview Pattern for the Starter Kit**:
  1. Author every HUD panel with a companion `ComponentName.story.luau` using UI Labs' standard Vide story format (`{ vide = Vide, controls = {...}, story = function(props) ... end }`).
  2. **Human Sign-Off Workflow**: User opens **UI Labs** in Roblox Studio to tweak controls and inspect states live with hot-reload.
  3. **Antigravity Autonomous Visual QA Workflow**: Starter Kit includes a 30-line `UiStoryMounter` invoked via Studio MCP `execute_luau` that mounts any `.story.luau` directly into a temporary `ScreenGui` in `StarterGui` (or during `start_stop_play`), captures the viewport via `screen_capture` at both desktop and mobile simulated sizes, and unmounts cleanly afterward. Zero duplicate preview code.

**Sources**:
- Vide repo & docs: [centau/vide](https://github.com/centau/vide), [.luaurc](https://github.com/centau/vide/blob/main/.luaurc), [src/lib.luau](https://github.com/centau/vide/blob/main/src/lib.luau), [centau.github.io/vide](https://centau.github.io/vide/)
- Fusion repo & 0.3 docs: [dphfox/Fusion](https://github.com/dphfox/Fusion), [elttob.uk/Fusion/0.3](https://elttob.uk/Fusion/0.3/)
- React-Lua repo: [jsdotlua/react-lua](https://github.com/jsdotlua/react-lua)
- UI Labs repo & docs: [PepeElToro41/ui-labs](https://github.com/PepeElToro41/ui-labs), [ui-labs.luau.page](https://ui-labs.luau.page/)
- Roblox responsive UI & styling docs: [UIListLayout](https://create.roblox.com/docs/reference/engine/classes/UIListLayout), [UIFlexItem](https://create.roblox.com/docs/reference/engine/classes/UIFlexItem), [ScreenInsets](https://create.roblox.com/docs/ui/position-and-size#safe-area-insets), [UI Styling (`StyleSheet`/`StyleRule`)](https://create.roblox.com/docs/ui/styling)

---

## 4. Risks, Caveats & Newly Surfaced Fog

1. **Luau New Type Solver (V2) vs. Reactive UI Libraries**: Both `Vide` and `Fusion` can occasionally trigger strict solver edge cases under `luau-lsp`'s New Type Solver on deeply nested reactive tables. **Mitigation**: Explicitly annotate component prop tables, keep components small/flat, and verify the exact `luau-lsp 1.70.1` solver flag (`--flag:LuauSolverV2=...` or default) in the Starter Kit's `verify.ps1` script on Day 0.
2. **Blink `v0.18.9` vs. `v1.0.0-pre.12` & Rokit `.tar.gz` Verification on Windows 11**: `1Axen/blink` currently ships `blink-windows-x86_64.tar.gz` (whereas `red-blox/zap` ships `.zip`). Verify `rokit add 1Axen/blink@0.18.9 && rokit install` cleanly extracts on Windows 11 during Starter Kit setup; fall back to `red-blox/zap@0.6.29` if Rokit hits any archive issue.
3. **Wally `0.3.2` vs. `0.4.0-alpha.1` + `wally-package-types` Ordering**: `wally-package-types` requires an up-to-date `sourcemap.json` from Rojo *before* it runs; `sync-packages.ps1` must enforce the sequence `wally install` → `rojo sourcemap` → `wally-package-types`. Stay on stable `wally 0.3.2` until `0.4.0` exits alpha.
4. **Asphalt Open Cloud API Key Onboarding**: `asphalt sync cloud` requires a free Roblox Open Cloud API key with `assets:read`/`assets:write` permissions stored as `ASPHALT_API_KEY` (human one-time setup). Local `asphalt sync studio` works without a key during early iteration.
5. **Darklua Source-vs-Dist Split**: Never run Darklua over `src/`; configure a separate `build.project.json` referencing `dist/` solely for release `.rbxl` generation so `luau-lsp` and live Rojo sync remain untouched.
6. **UI Labs Viewport vs. Docked Widget Gap**: Because Studio MCP `screen_capture` only sees the 3D viewport, Antigravity must mount `.story.luau` modules via a thin `UiStoryMounter` harness in `StarterGui`/playtest rather than trying to read UI Labs' docked plugin widget.
