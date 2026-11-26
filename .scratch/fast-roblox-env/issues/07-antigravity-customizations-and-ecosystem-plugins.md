# Research Antigravity plugins, skills, subagents, MCPs, and Matt Pocock workflow integration

Type: research
Status: claimed

## Question

How should `roblox-devkit`'s **Devkit Plugin** (skills, rules, hooks, subagents, and MCP connectors) be structured inside Antigravity's customization system to maximize agent autonomy, speed, and token efficiency across every 1-Week MVP?

Investigate against primary sources (`C:/Users/Ivan/.gemini/antigravity/builtin/skills/agy-customizations/SKILL.md`, `C:/Users/Ivan/.gemini/antigravity/builtin/skills/plugin/SKILL.md`, `C:/Users/Ivan/.gemini/config/skills/writing-for-agents/SKILL.md`, `C:/Users/Ivan/Projects/roblox-game/.agents/plugins/roblox-dev/`, and `search_marketplace`):
1. **Plugin packaging & loading priority**: Best architecture for distributing `roblox-devkit` as a reusable Antigravity plugin (global user plugin vs project-linked `.agents/plugins.json`), including MCP server registration (e.g., Roblox Studio MCP + Blender MCP) without colliding with existing user configs (`Roblox_Studio` vs `roblox-dev_studio`).
2. **Context budget & modular skills**: How to keep always-on `rules/` tiny while splitting discipline workflows (map building, lighting, VFX, animation, audio, UI, perf audit, autonomous playtest loop) into focused on-demand skills + hooks (e.g., pre-commit or post-edit verification hooks if supported by Antigravity).
3. **Specialist Subagents & Parallelism**: Whether Antigravity plugins support declarative subagent definitions (e.g., world-builder, perf-auditor, playtest-QA, asset-scrubber) and when `invoke_subagent` / `run_workflow` speeds up 1-week builds.
4. **Marketplace & Existing Plugins**: Check `search_marketplace` for any free official/partner plugins or skills relevant to Roblox, Blender, 3D, audio, or game dev, plus how already-installed plugins (`context7`, `mobbin`, `canva`, `gemini-api`) can contribute at \$0 (remembering strictly \$0 budget — flag any paid API usage).
5. **Matt Pocock Planning-to-Build Handoff**: Clean handoff protocol from `/wayfinder`, `/grill-me`, `/to-spec`, `/to-tickets`, `/tdd`, and `/code-review` into the Roblox Starter Kit and Devkit Plugin loop.
