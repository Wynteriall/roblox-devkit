# Decide the Animation & Rigging pipeline

Type: grilling
Status: open
Blocked by: 01, 04

## Question

Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research $0 Roblox animation, rigging, and procedural motion pipelines](./04-animation-and-rigging-pipelines.md), what is our canonical \$0 **Animation & Rigging** workflow for 1-Week MVPs?

Specifically decide:
1. The priority split between **procedural/IK motion** (`IKControl`, Motor6D springs, viewmodel procedural rigs), **Roblox Studio MCP `generate_animation`**, and **Blender + Mixamo / free mocap `.fbx` retargeting**.
2. The canonical rule for default rig targets (R15 standard vs custom rigs) in a 1-week sprint.
3. The exact workflow for handling the `KeyframeSequence` -> playable `AnimationId` publishing step (local Studio testing via `KeyframeSequenceProvider` vs automated Open Cloud or batched human upload checkpoint).
