# Decide the Coding Toolchain, Core Packages, and UI/HUD framework

Type: grilling
Status: open
Blocked by: 01, 05

## Question

Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research Roblox Luau coding toolchain, core packages, and agent-friendly UI frameworks](./05-coding-toolchain-packages-and-ui-frameworks.md), what exact **Toolchain** upgrades, Starter Kit core packages, and **UI/HUD** framework should every 1-Week MVP start with?

Specifically decide:
1. **Package Manager & Build Pipeline**: Stay on `Wally` or adopt `Pesde`; whether to add `Darklua`, `Blink`/`Zap`, and `Asphalt` to `rokit.toml` / `verify.ps1`; and standardized test runner (`Lune` vs `Frktest`/`Jest-Lua`).
2. **Starter Kit Core Libraries**: Lock the exact default packages for networking, DataStore persistence, lifecycle cleanup, signals, state/ECS, spatial zones, and tweens/springs (replacing `roblox-game`'s empty `wally.toml`).
3. **UI / HUD Stack**: Pick the canonical agent-friendly UI framework (`Vide` vs `Fusion` vs `React-Lua` vs typed Luau builder) plus responsive mobile/desktop layout rules and visual preview workflow.
