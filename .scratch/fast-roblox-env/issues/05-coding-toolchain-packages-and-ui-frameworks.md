# Research Roblox Luau coding toolchain, core packages, and agent-friendly UI frameworks

Type: research
Status: claimed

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
