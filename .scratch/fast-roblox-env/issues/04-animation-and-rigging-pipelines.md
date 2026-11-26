# Research $0 Roblox animation, rigging, and procedural motion pipelines

Type: research
Status: claimed

## Question

What is the fastest strictly \$0 workflow for Antigravity to create, import, test, and wire polished character, NPC, viewmodel, and prop animations in Roblox with minimal manual timeline clicking?

Investigate against primary sources (Roblox Creator Docs, local MCP schemas, Blender/Mixamo docs, open-source Luau animation repos):
1. **Studio MCP `generate_animation` & `auto_setup_avatar`**: Exact capabilities, rig compatibility (R15 vs custom rigs), outputs, and practical limits.
2. **The `KeyframeSequence` -> Playable `AnimationId` bottleneck**: How `KeyframeSequence` authoring in Luau/Lune works, how `KeyframeSequenceProvider:RegisterKeyframeSequence` behaves for local Studio playtests vs live Roblox servers, and whether Roblox Open Cloud or Studio MCP provides any automated path to publish animations (or whether a single human upload checkpoint is unavoidable).
3. **Blender + Free Mocap / Procedural Rigging**: Automated Blender (`bpy` / Blender MCP) pipelines for rigging custom meshes, retargeting free \$0 animations (Mixamo, CMU/Bandai mocap, Rokoko Studio free library, Blender Rigify -> Roblox R15/custom bone hierarchies), and exporting `.fbx` cleanly into Roblox Studio.
4. **Runtime Procedural Animation & IK**: Current Roblox `IKControl`, `AnimationController`/`Animator`, `Motor6D`/`Bone` spring-driven animation, and open-source Luau procedural animation / viewmodel / locomotion libraries that cut baked-animation count dramatically in a 1-week sprint.
