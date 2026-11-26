# Roblox Devkit

Shared vocabulary for the `roblox-devkit` fast game-development environment, designed to let Antigravity autonomously build and verify polished 3D Roblox MVPs in under 1 week at \$0.

## Language

**1-Week MVP**:
A polished 3D core-loop Roblox vertical slice (atmospheric lighting, custom VFX, responsive animations, and desktop + mobile performance compliance) scoped tightly enough to ship in 5–7 days.
_Avoid_: Prototype, full game, casual loop

**Connector**:
A live protocol bridge that lets Antigravity control or query an external application or platform API (such as Roblox Studio MCP, Blender MCP, Context7, or Roblox Open Cloud).
_Avoid_: Integration, plugin, tool

**Toolchain**:
Local CLI binaries and open-source desktop software installed on the PC and invoked by Antigravity from disk or shell (such as Rokit, Rojo, Lune, Selene, StyLua, Luau-LSP, Wally/Pesde, Asphalt, Blender, Python, and FFmpeg).
_Avoid_: Stack, environment, utilities

**Devkit Plugin**:
A reusable Antigravity customization bundle containing skills, rules, hooks, subagent definitions, and MCP configurations that equips Antigravity with Roblox tools, **Connectors**, and discipline workflows.
_Avoid_: Prompts, config, instructions

**Starter Kit**:
A pre-wired Roblox project template (`default.project.json`, verification scripts, `StudioBridge`, `PerfMonitor`, core Luau packages, and baseline lighting/VFX/UI/audio modules) cloned on Day 0 of every new 1-Week MVP.
_Avoid_: Boilerplate, repo, scaffold

**Modular Kit**:
A grid-snapped collection of reusable 3D architectural prefabs (walls, floors, arches, pillars, cliffs) used to assemble levels programmatically without hand-coded primitive walls.
_Avoid_: Asset pack, model folder, tileset

**Layout Spec**:
A version-controlled data description of rooms, connections, and prefab placements that an idempotent builder turns into a playable level.
_Avoid_: Map script, scene file, level code

**Asset Sanitizer**:
An automated post-import gate that strips unauthorized scripts and package links and enforces anchoring, collision, and triangle budgets on imported 3D assets.
_Avoid_: Import script, cleanup helper

**Lighting Preset**:
A version-controlled data description of global lighting, atmosphere, cloud, and post-processing mood parameters applied and blended across a game world.
_Avoid_: Sky config, mood script, lighting folder

**Audio Sprite**:
A single uploaded audio file packing multiple short sound effects separated by silence and played via timed region slices to conserve upload quota and preload requests.
_Avoid_: Sound sheet, audio atlas, SFX bundle

**UI Story**:
An isolated, parameterized preview wrapper for a HUD component that renders configurable states for both human visual review and automated viewport checks.
_Avoid_: Story file, preview script, UI sandbox

**Benchmark Station**:
A tagged world anchor defining a repeatable camera viewpoint and sampling point for before-and-after visual verification and runtime performance sweeps.
_Avoid_: Camera bookmark, test point, perf marker

**World Audit**:
An automated static inspection of a place or model against structural, lighting, mesh, UI, and budget rules across offline snapshots and live Studio.
_Avoid_: Map lint, scene check, perf script
