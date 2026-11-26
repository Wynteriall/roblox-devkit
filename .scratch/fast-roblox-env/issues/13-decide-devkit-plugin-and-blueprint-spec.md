# Lock the Devkit Plugin architecture and final Environment Setup Spec

Type: grilling
Status: open
Blocked by: 07, 08, 09, 10, 11, 12

## Question

Synthesizing [Research Antigravity plugins, skills, subagents, MCPs, and Matt Pocock workflow integration](./07-antigravity-customizations-and-ecosystem-plugins.md) with all settled discipline decisions ([Map & 3D Assets](./08-decide-map-3d-and-asset-pipeline.md), [Lighting, VFX & Audio](./09-decide-lighting-vfx-and-audio-stack.md), [Animation & Rigging](./10-decide-animation-and-rigging-pipeline.md), [Coding, Core Packages & UI](./11-decide-coding-starter-kit-and-ui-stack.md), and [Performance & QA Gates](./12-decide-performance-and-qa-gates.md)), lock the final **Environment Architecture Spec & Setup Plan** for `roblox-devkit`.

Specifically settle:
1. **Connectors manifest**: Final list of MCP servers and Open Cloud / CLI bridges, deduplicating `Roblox_Studio` vs `roblox-dev_studio`.
2. **Toolchain install manifest**: Exact \$0 local binaries and desktop apps to install on this PC with pinned versions where applicable.
3. **Devkit Plugin layout**: Exact always-on rules, lazy on-demand discipline skills, hooks, specialist subagents, and Matt Pocock planning-to-build handoff workflow (superseding `roblox-game/.agents/plugins/roblox-dev`).
4. **Starter Kit blueprint**: Exact directory tree, `rokit.toml`, `wally.toml`/`pesde.toml`, `verify.ps1`, `StudioBridge`, `PerfMonitor`, and baseline modules — plus ordered implementation tickets ready to hand off to build.
