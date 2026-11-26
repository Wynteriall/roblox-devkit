# Lock the Devkit Plugin architecture and final Environment Setup Spec

Type: grilling
Status: resolved
Blocked by: 07, 08, 09, 10, 11, 12

## Question

Synthesizing [Research Antigravity plugins, skills, subagents, MCPs, and Matt Pocock workflow integration](./07-antigravity-customizations-and-ecosystem-plugins.md) with all settled discipline decisions ([Map & 3D Assets](./08-decide-map-3d-and-asset-pipeline.md), [Lighting, VFX & Audio](./09-decide-lighting-vfx-and-audio-stack.md), [Animation & Rigging](./10-decide-animation-and-rigging-pipeline.md), [Coding, Core Packages & UI](./11-decide-coding-starter-kit-and-ui-stack.md), and [Performance & QA Gates](./12-decide-performance-and-qa-gates.md)), lock the final **Environment Architecture Spec & Setup Plan** for `roblox-devkit`.

Specifically settle:
1. **Connectors manifest**: Final list of MCP servers and Open Cloud / CLI bridges, deduplicating `Roblox_Studio` vs `roblox-dev_studio`.
2. **Toolchain install manifest**: Exact \$0 local binaries and desktop apps to install on this PC with pinned versions where applicable.
3. **Devkit Plugin layout**: Exact always-on rules, lazy on-demand discipline skills, hooks, specialist subagents, and Matt Pocock planning-to-build handoff workflow (superseding `roblox-game/.agents/plugins/roblox-dev`).
4. **Starter Kit blueprint**: Exact directory tree, `rokit.toml`, `wally.toml`/`pesde.toml`, `verify.ps1`, `StudioBridge`, `PerfMonitor`, and baseline modules — plus ordered implementation tickets ready to hand off to build.

## Answer

Locked the final consolidated **[Environment Architecture Spec & Setup Plan](../../../docs/architecture/environment-spec.md)** and recorded [ADR 0007](../../../docs/adr/0007-plugin-owned-connectors-and-decoupled-devkit-plugin.md) (updating `Devkit Plugin` in [GLOSSARY.md](../../../GLOSSARY.md)):

1. **Connectors Manifest**: Remove global `Roblox_Studio` from `~/.gemini/config/mcp_config.json` so `plugins/roblox-devkit/mcp_config.json` is the sole version-controlled owner of `roblox-devkit_studio` (only 4 hot tools `"eager": true`, `submit_feedback` disabled, `timeoutSeconds: 600`) and `roblox-devkit_blender` (`uvx blender-mcp`, `DISABLE_TELEMETRY=true`). Keep global `context7` (\$0) + `swarm` enabled; disable paid `mobbin` and billing-risk `gemini-api`.
2. **Repository Layout & Cutover**: Single-source monorepo (`plugins/roblox-devkit/`, `starter-kit/`, `scripts/`, `docs/`) linked into every new **1-Week MVP** via absolute-path `.agents/plugins.json`; leave legacy `C:/Users/Ivan/Projects/roblox-game` untouched on its own `roblox-dev_studio` plugin.
3. **Toolchain Install Strategy (Windows 11)**: Fix Rokit PATH precedence (unshadow `~/.local/bin/{rojo,lune}.exe`), pin all 10 Rokit CLIs in `rokit.toml`, automate desktop/CLI/Blender-addon installs (`Blender LTS`, `Material Maker`, `rfxgen`, `rokoko-studio-live-blender`, `RBXMonkey`) via `scripts/setup-workstation.ps1`, run Python asset utilities via PEP 723 `uv run`, and isolate human-only GUI/credential steps (Studio plugins, `ASPHALT_API_KEY` + `/asset-quotas`, Day-0 Private Experience + Upload Folder) into `/wizard`.
4. **Devkit Plugin (Strictly Roblox-Only — No Matt Pocock Planning Integration)**: Excluded Matt Pocock planning-to-build workflows from `roblox-devkit` so the **Devkit Plugin** and **Starter Kit** stay strictly scoped to Roblox tools, **Connectors**, skills, rules, hooks, and subagents:
   - 1 always-on `<30`-line `rules/AGENTS.md` + 2 glob rules (`luau-standards.md`, `rojo-config.md`).
   - 8 model-invoked discipline skills (delegating Studio-native flows to Roblox's 13 built-in `rbx-*` skills via `get_roblox_skill`) + 2 user-only Roblox ceremony skills (`roblox-kickoff`, `roblox-signoff`).
   - 4 `<40 ms` Node.js hooks in `<plugin-root>/hooks.json` (`env-probe`, `safety-gate`, `luau-post-edit`, `verify-before-stop`) + offline `scripts/validate-plugin.mjs` (plus optional `agy plugin validate --strict`).
   - 5 declarative plugin subagents in `agents/*.md` (`luau-implementer` with `inheritMcp: false`, `asset-scrubber` on `flash`, `perf-auditor`, `playtest-qa`, `blender-artist`), omitting `tools:` until Phase 1 verifies safe allowlists.
5. **Starter Kit Blueprint & 4-Phase Build Plan**: Isolated reusable infrastructure under `src/{shared,server,client}/Devkit/` with unified `Init()`→`Start()`, `debug.setmemorycategory`, `PerfMonitor` wrapping, and `__STUDIO_DEV__` Darklua release stripping; documented the exact directory tree, manifests, `verify.ps1` order, and ordered 4-phase execution plan (bundling all 6 live Windows 11 / Studio / hook verification spikes into Phase 1) ready for build handoff.
