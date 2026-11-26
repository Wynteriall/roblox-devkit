# Decide the Performance Budgets, Offline Audits, and Automated QA Gates

Type: grilling
Status: open
Blocked by: 01, 06

## Question

**High-priority decision**: Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research Roblox performance profiling, automated benchmarking, and visual QA pipelines](./06-performance-profiling-and-automated-qa.md), what exact **Performance & Automated QA** gates should ship in the Starter Kit and Devkit Plugin?

Specifically decide:
1. **Offline Lune `.rbxl` Static World Audit**: Which world/part/light/MeshPart/triangle/UI checks run locally in milliseconds before touching Studio.
2. **Studio Runtime Benchmark & Budgets**: Exact pass/fail thresholds (FPS, frame time, draw calls, triangles, memory per tag, light/shadow overlap, particle/UI budgets) across Desktop and Mobile/Low-end tiers, building on `roblox-game`'s `PerfMonitor` and `audit_world.luau`.
3. **Autonomous Playtest & Visual QA Loop**: Canonical workflow for `character_navigation`, input simulation, console-log auditing, and reliable visual screenshots/video verification (solving the Play-mode dark viewport issue).
