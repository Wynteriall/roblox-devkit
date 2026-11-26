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

- [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](issues/01-roblox-studio-mcp-and-open-cloud-capabilities.md): Keep one deduplicated Studio MCP Connector (40/40 identical tools to `roblox-dev_studio`) + all 9 \$0 built-in Studio AI generators & 13 `rbx-*` skills; fix Play visual QA with Edit `screen_capture` + Client `video_capture`; sync assets via Asphalt v2.0.2 (`sync studio` → `sync cloud`, `bleed = false` for PBR) + `open_cloud_invoke` (banning 2,000-Robux Video uploads).
- [Research \$0 open-source 3D modeling, Blender MCP, and Roblox map-building pipelines](issues/02-open-source-map-building-and-3d-asset-tools.md): Use headless Blender (`blender -b -P`) `.glb` modular kits (optional `ahujasid/mcp-for-blender` with `DISABLE_TELEMETRY=true`) + CC0 AmbientCG/Poly Haven PBR (OpenGL `+Y` normals) + `open_cloud_invoke`/`execute_luau` post-import sanitization & assembly + Cube 3D (`generate_mesh`) for one-off clutter; keep Lune offline-only for validation/linting (`PivotTo`/`WriteVoxels` absent in `lune 0.11.1`).
- [Research \$0 Lighting, VFX, and Audio/SFX pipelines for autonomous Roblox development](issues/03-lighting-vfx-and-audio-pipelines.md): Use build-time Unified Lighting (`LightingStyle`/`PrioritizeLightingQuality`) + Luau mood presets, Python (`Pillow`/`NumPy`) + headless Blender Cycles (not EEVEE on Windows) + Material Maker flipbooks with `Ripple`/`spr`/`sleitnick/shake`/`ObjectCache`, and Roblox's modern Audio API (`AudioPlayer`/`Wire`/`AudioEmitter` + `AudioTextToSpeech`) fed by CC0/`rfxgen`/FFmpeg DSP + `asphalt sync studio` and 100–2,000/30d free uploads.
- [Research \$0 Roblox animation, rigging, and procedural motion pipelines](issues/04-animation-and-rigging-pipelines.md): Publish `.rbxm`/`.rbxmx` animations headlessly at \$0 via Open Cloud Assets API v1 (`Asphalt` / `open_cloud_invoke`, `assetType: "Animation"`), iterate locally with `AnimationClipProvider:RegisterAnimationClip`, pair Catalog packs + `generate_animation` + `auto_setup_avatar` + Mixamo/CMU/Rokoko Blender addon (banning non-commercial Bandai Namco), and cut 60–80% of baked clips with AJU-safe `AnimationConstraint`/`Motor6D` `.Transform` (`PreSimulation`), C++ `IKControl`, and MIT springs.
- [Research Roblox Luau coding toolchain, core packages, and agent-friendly UI frameworks](issues/05-coding-toolchain-packages-and-ui-frameworks.md): Add `wally-package-types@1.7.0`, `blink@0.18.9` (`zap@0.6.29` fallback), release-only `darklua@0.19.0`, and `asphalt@2.0.2` to Rokit; standardize Starter Kit on `ProfileStore`, `Trove`, `LemonSignal`, `Charm` + `Charm-Sync`, native IAS, vendored `frktest` (Lune), and **Vide 0.4.1** + `vide-charm` with shared `*.story.luau` files mounted via `UiStoryMounter` for MCP `screen_capture` and **UI Labs** for humans.
- [Research Roblox performance profiling, automated benchmarking, and visual QA pipelines](issues/06-performance-profiling-and-automated-qa.md): Upgrade `roblox-game`'s reusable perf core (`PerfMonitor`, `PerfBudget`, `StudioBridge`, `LightingCullMath`, fixing `HeartbeatTime`/`PhysicsStepTime` seconds-to-ms & non-recursive hot-loop check bugs) into a 4-tier \$0 QA pipeline: millisecond Lune offline audits (`~18 ms`/2k parts, working around `lune 0.11.1` `Position`/`CollisionFidelity` traps + `dm:Destroy()`), Studio Edit `WorldAudit` + `screen_capture` diffs, Studio MCP playtests, and Open Cloud soak tests.
- [Research Antigravity plugins, skills, subagents, MCPs, and Matt Pocock workflow integration](issues/07-antigravity-customizations-and-ecosystem-plugins.md): Link one canonical Devkit Plugin per Starter Kit via `.agents/plugins.json` (absolute path; no `~`) owning deduplicated Studio (4 eager / ~28 lazy tools) + Blender MCPs, `<30`-line `rules/AGENTS.md` + glob rules + ~8 lazy discipline skills + root `hooks.json` + declarative `agents/*.md`; keep \$0 `context7` (indexes Vide/Fusion/Blink/ProfileStore/Lune/Rojo), disable paid `mobbin`/billing-risk `gemini-api`, and hand off Matt Pocock's `/grill-with-docs` → `/to-spec` → `/to-tickets` with serialized `studio-world` locks.

## Not yet specified

- **Live Windows 11 / Studio verification spikes**: Once discipline decisions (Tickets 08–12) narrow the stack, specific empirical checks will graduate into `prototype`/`task` tickets before finalizing the Setup Plan:
  - Live Studio test of `video_capture(datamodel_type: "Client")` + `subagent("screen_capture")` (including unfocused window rendering), `execute_luau` `PluginSecurity` access to `EnableFRM = false` / `ScriptProfilerService`, and `generate_animation` output shape/quota.
  - Headless Blender `.glb` (`1 unit = 1 stud`, embedded PBR) → `open_cloud_invoke` (`Model`) → `insert_asset` scale, `SurfaceAppearance`, `PackageLink` unpacking, and FBX `+Z`/`-Z` facing check; plus Lune `serializeModel` `.rbxm` → Open Cloud `Animation` upload smoke test.
  - Windows 11 `rokit add 1Axen/blink@0.18.9` check (vs `zap@0.6.29`), `luau-lsp 1.70.1` solver flags with `Vide 0.4.1`, and Antigravity `hooks.json` / `agents/*.md` tool-name alignment + `<40 ms` Node/Python hook runner choice.
- **Day-0 Experience & Open Cloud onboarding**: Because `open_cloud_invoke` requires a published Private Experience on Day 0 and Open Cloud/Asphalt asset ownership (`groupId` vs `userId`, irreversible restricted asset grants, live quota check at `/cloud/v2/users/{user_id}/asset-quotas`) requires one-time human setup, exact onboarding steps (and whether to emit a `/wizard` script) will sharpen after Tickets 08–11.
- **World persistence model (local `.rbxl`/`.rbxm` vs cloud-persisted Studio places)**: Determines whether Tier 1 Lune offline `.rbxl` world audits run automatically on every `verify.ps1` or require a pre-commit Studio export step; settles across Tickets 08 and 12.
- **Antigravity skill, rule, hook & built-in `rbx-*` delegation boundaries**: Which disciplines become lazy skills vs glob rules vs specialist subagents (delegating to Studio's 13 built-in `rbx-*` skills via `get_roblox_skill`), whether to add `agy` CLI to PATH, and how to cut over legacy `C:/Users/Ivan/Projects/roblox-game` — graduates in Ticket 13 once Tickets 08–12 settle.
- **Starter Kit cross-module contracts & 1-Week Sprint cadence**: Exact shared interfaces between Starter Kit modules (`StudioBridge`, `PerfMonitor`, `WorldAuditCore`, `UiStoryMounter`, lighting/VFX/audio/animation helpers) and the 5–7 day Matt Pocock → Roblox build cadence — graduates once Tickets 08–12 lock the discipline stacks.

## Out of scope

- **Non-Roblox engines** (Godot, Unity, Unreal, Web/Three.js): Ruled out in Round 1 to concentrate all tooling depth on shipping Roblox games in under 1 week.
- **Paid tools, APIs, subscriptions, and paid Creator Store packs**: Ruled out by the strictly \$0 budget constraint.
- **Publishing, Monetization, Analytics & Live-Ops** (Roblox.com live publishing, GamePasses/DevProducts, telemetry, localization): Ruled out in Round 2 to stay focused on building and verifying a playable 1-Week MVP.
- **Executing installs, plugin authoring, or Starter Kit scaffolding inside this map**: Wayfinder remains planning-only; execution happens after the Environment Architecture Spec & Setup Plan is locked.
