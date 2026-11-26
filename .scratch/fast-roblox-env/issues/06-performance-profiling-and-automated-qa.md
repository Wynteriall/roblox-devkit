# Research Roblox performance profiling, automated benchmarking, and visual QA pipelines

Type: research
Status: claimed

## Question

**High-priority pillar**: How can we upgrade `roblox-game`'s existing perf foundation (`C:/Users/Ivan/Projects/roblox-game/scripts/perf/audit_world.luau`, `check_hotloops.ps1`, `docs/specs/performance-v1.md`) into a reusable, studio-grade **Performance & Automated QA** system that keeps desktop + mobile 60 FPS without stripping visual quality?

Investigate against primary sources (existing `roblox-game` perf files, official Roblox Creator Docs, Lune docs, Studio MCP schemas):
1. **Offline `.rbxl` Static World Audits via Lune (`@lune/roblox`)**: What world/performance regressions can be audited in milliseconds on disk without opening Studio (part/MeshPart counts, triangle/collision-fidelity flags, `CastShadow`/`CanQuery`/`CanTouch` waste, CSG `UnionOperation` leaks, overlapping dynamic lights & shadow-casting lights, SurfaceGui `MaxDistance`, Texture/Decal/ParticleEmitter density, Studio-only zone leaks)?
2. **Runtime Performance & Memory Instrumentation**: Official Roblox Luau APIs available during automated Studio playtests (`Stats`, `Stats:GetMemoryUsageMbForTag`, `Stats.ContactsCount`, `Stats.PrimitivesCount`, `Stats.Drawcalls`, `Stats.Triangles`, `Workspace:GetRealPhysicsFPS`, `debug.profilebegin/end`, `ScriptProfiler`, `StreamingEnabled` & `ModelStreamingMode`, Roblox Occlusion Culling requirements, `RenderFidelity`/`CollisionFidelity` best practices, UI & Particle overdraw mitigation).
3. **Mobile & Low-End Emulation + Automated Playtest QA**: How Antigravity can automate realistic playtesting and regression checks using `Roblox_Studio` MCP (`start_stop_play`, `character_navigation`, `user_mouse_input`, `user_keyboard_input`, `video_capture`, `screen_capture`, `get_console_output`), Roblox Studio Device Emulator / Graphics Quality settings, and Open Cloud Luau Execution API.
4. **Baseline audit of `roblox-game`**: Inspect `C:/Users/Ivan/Projects/roblox-game/scripts/perf/` and `docs/specs/performance-v1.md` to identify what is directly reusable in the Starter Kit vs what gaps remain.
