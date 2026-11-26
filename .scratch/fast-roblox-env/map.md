# Fast Roblox Game-Dev Environment Map

Labels: `wayfinder:map`

## Destination

Produce a settled, ready-to-execute **Environment Architecture Spec & Setup Plan** for `roblox-devkit` — a strictly \$0, Roblox-only, agent-first Antigravity game-development environment (covering **Connectors**, **Toolchain**, **Devkit Plugin**, and **Starter Kit**) capable of shipping a polished **1-Week MVP** across all 10 production pillars (Map Building, 3D Assets & PBR Materials, Lighting, VFX, Animations, Audio/SFX, UI/HUD, Coding, Core Game Systems & Asset Sync, and Performance & Automated QA).

## Notes

- **Domain & Vocabulary**: Consult [GLOSSARY.md](../../GLOSSARY.md) before every session. Keep the 4-layer model (**Connector**, **Toolchain**, **Devkit Plugin**, **Starter Kit**) sharp across all tickets.
- **Skills**: Consult `grilling` and `domain-modeling` for every `grilling` ticket; consult `research` for every `research` ticket.
- **Local Tracker Convention**: This is a local-only Git repo with no remote. Research tickets write primary-source reports to `docs/research/<NN>-<slug>.md`, resolve their ticket file in `.scratch/fast-roblox-env/issues/`, and record a one-line context pointer in `## Decisions so far` below.
- **Standing Constraints**:
  - **Roblox only**, building on the PC's existing baseline (`Roblox_Studio` MCP, Rokit: `rojo`, `lune`, `selene`, `stylua`, `luau-lsp`, `wally`, plus lessons from `C:/Users/Ivan/Projects/roblox-game`).
  - **Strictly \$0 budget**: free/open-source local tools (including Blender, Python libraries, FFmpeg, Rust CLIs), free built-in Roblox Studio AI generators, free Roblox Open Cloud API keys, and scrubbed free Creator Store assets are all in-bounds; paid tools/APIs/subscriptions/packs are out.
  - **Agent-first, human-sign-off**: Antigravity drives end-to-end execution and automated verification; the user provides creative direction, visual sign-off, and occasional hero tweaks.
  - **High-priority fixes**: **Map Building** (moving beyond slow hand-coded Part-only rooms) and **Performance & Visual QA** (upgrading `roblox-game`'s perf suite and fixing dark Play-mode `screen_capture` verification).
  - **Plan, don't build**: This map resolves research and architectural decisions only; installing tools, authoring the Devkit Plugin, and scaffolding the Starter Kit happen after handoff.

## Decisions so far

<!-- One line per resolved ticket: - [Ticket Title](link): one-line gist -->

## Not yet specified

- **Verification prototypes / spike tasks**: After discipline decisions (Tickets 08–12) narrow the stack, specific high-risk integrations (such as headless Blender MCP `.fbx` -> Studio import, Open Cloud asset upload via Asphalt, or Play-mode visual-capture workarounds) may graduate into concrete `prototype` or `task` tickets to validate feasibility before locking the final Setup Plan.
- **Antigravity skill, rule, and hook granularity**: How to partition discipline knowledge across always-on rules, lazy on-demand skills, automated hooks, and specialist subagents without bloating context — graduates once Ticket 07 and discipline stacks (Tickets 08–12) settle.
- **Starter Kit cross-module contracts**: Exact shared interfaces between reusable modules (`StudioBridge`, `PerfMonitor`, lighting presets, VFX pools, audio banks, UI primitives, and modular map kits) — graduates once Tickets 08–12 lock the underlying packages and frameworks.
- **1-Week Sprint workflow integration**: Mapping the 5–7 day game-ship cadence onto Matt Pocock's planning skills (`/wayfinder`, `/grill-me`, `/to-spec`, `/to-tickets`, `/tdd`, `/code-review`) and human visual sign-off checkpoints — graduates once the full automation speed of the chosen stack is clear.

## Out of scope

- **Non-Roblox engines** (Godot, Unity, Unreal, Web/Three.js): Ruled out in Round 1 to concentrate all tooling depth on shipping Roblox games in under 1 week.
- **Paid tools, APIs, subscriptions, and paid Creator Store packs**: Ruled out by the strictly \$0 budget constraint.
- **Publishing, Monetization, Analytics & Live-Ops** (Roblox.com live publishing, GamePasses/DevProducts, telemetry, localization): Ruled out in Round 2 to stay focused on building and verifying a playable 1-Week MVP.
- **Executing installs, plugin authoring, or Starter Kit scaffolding inside this map**: Wayfinder remains planning-only; execution happens after the Environment Architecture Spec & Setup Plan is locked.
