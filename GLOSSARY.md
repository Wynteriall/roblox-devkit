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
A reusable Antigravity customization bundle containing skills, rules, hooks, subagent definitions, and MCP configurations that teaches Antigravity how to execute each game-development discipline and connect with Matt Pocock's planning workflow.
_Avoid_: Prompts, config, instructions

**Starter Kit**:
A pre-wired Roblox project template (`default.project.json`, verification scripts, `StudioBridge`, `PerfMonitor`, core Luau packages, and baseline lighting/VFX/UI/audio modules) cloned on Day 0 of every new 1-Week MVP.
_Avoid_: Boilerplate, repo, scaffold
