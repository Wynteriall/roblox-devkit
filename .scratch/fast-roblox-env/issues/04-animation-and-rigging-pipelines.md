# Research $0 Roblox animation, rigging, and procedural motion pipelines

Type: research
Status: resolved

## Question

What is the fastest strictly \$0 workflow for Antigravity to create, import, test, and wire polished character, NPC, viewmodel, and prop animations in Roblox with minimal manual timeline clicking?

Investigate against primary sources (Roblox Creator Docs, local MCP schemas, Blender/Mixamo docs, open-source Luau animation repos):
1. **Studio MCP `generate_animation` & `auto_setup_avatar`**: Exact capabilities, rig compatibility (R15 vs custom rigs), outputs, and practical limits.
2. **The `KeyframeSequence` -> Playable `AnimationId` bottleneck**: How `KeyframeSequence` authoring in Luau/Lune works, how `KeyframeSequenceProvider:RegisterKeyframeSequence` behaves for local Studio playtests vs live Roblox servers, and whether Roblox Open Cloud or Studio MCP provides any automated path to publish animations (or whether a single human upload checkpoint is unavoidable).
3. **Blender + Free Mocap / Procedural Rigging**: Automated Blender (`bpy` / Blender MCP) pipelines for rigging custom meshes, retargeting free \$0 animations (Mixamo, CMU/Bandai mocap, Rokoko Studio free library, Blender Rigify -> Roblox R15/custom bone hierarchies), and exporting `.fbx` cleanly into Roblox Studio.
4. **Runtime Procedural Animation & IK**: Current Roblox `IKControl`, `AnimationController`/`Animator`, `Motor6D`/`Bone` spring-driven animation, and open-source Luau procedural animation / viewmodel / locomotion libraries that cut baked-animation count dramatically in a 1-week sprint.

## Answer

- **No manual Studio publish bottleneck for `.rbxm`/`.rbxmx` animations**: Roblox Open Cloud Assets API v1 (`POST /assets/v1/assets`) natively supports `assetType: "Animation"` (`model/x-rbxm`, up to 20 MB, \$0), automated end-to-end via **Asphalt** (`asphalt sync cloud`, auto-generating typed Luau `rbxassetid://` maps) or Studio MCP `open_cloud_invoke` (set `groupId` for group-owned experiences because animations default to Restricted creator ownership). Note that `AssetService:CreateAssetAsync` does **not** list `Enum.AssetType.Animation` in official `AssetService.yaml` — use Open Cloud instead.
- **Zero-upload local Studio iteration**: Use `AnimationClipProvider:RegisterAnimationClip` (replaces deprecated `KeyframeSequenceProvider:RegisterKeyframeSequence`, supports both `KeyframeSequence` and `CurveAnimation`); temporary IDs work strictly in Studio playtests (mirror clips into `ReplicatedStorage` for client preview) and never in live servers.
- **Fastest \$0 humanoid sourcing**: Combine Roblox's 17 built-in **\$0 Catalog animation packs**, Studio MCP `generate_animation` (R15+ text-to-animation & R6->R15 upscaling, 1–30s), `generate_avatar` (`pipelineName: "npc"`), and `auto_setup_avatar` with **`setup_type: "Development"`** (humanoids only, 3–5 min, avoids Marketplace upload fees and forced decimation).
- **Adaptive Animation eliminates most Blender retargeting**: Import custom bipedal Blender/Mixamo rigs via 3D Importer (`Rig Type = Custom`) and attach `HumanoidRigDescription` (+ `DigitsRigDescription`) + T-pose so they play all R15, Catalog, and `generate_animation` clips automatically.
- **\$0 commercial mocap license verdict**: **Adobe Mixamo** (royalty-free commercial games, no raw resale) and **CMU Mocap** (commercial products allowed, no raw resale, noisy hands/toes) are cleared; **Rokoko's LGPL-3.0 Blender addon** provides free offline armature retargeting (Studio Free Starter exports `.fbx` only). **Do NOT use Bandai Namco Research Motion Dataset** — both datasets are **`CC BY-NC 4.0`** (non-commercial only).
- **Critical platform shift — Avatar Joint Upgrade (AJU)**: New Roblox experiences spawn R15 avatars with **`AnimationConstraint` + `BallSocketConstraint`** instead of `Motor6D` (`StarterPlayer.AvatarJointUpgrade` defaults enabled). All **Starter Kit** procedural joint scripts must look up `AnimationConstraint` first (falling back to `Motor6D` for props/viewmodels), write `.Transform` in `RunService.PreSimulation` guarded by `not animator.EvaluationThrottled`, and leverage `AnimationConstraint.IsKinematic = false` for \$0 physics ragdolls.
- **Cut baked animations 60–80% with native `IKControl` + MIT Luau springs**: Use C++ `IKControl` (`Transform`, `Position`, `Rotation`, `LookAt`, built-in `SmoothTime` spring + `HingeConstraint`/`BallSocketConstraint` support) for footplanting, aim look-at, and two-hand grips, paired with **Nevermore `Spring`** (FPS viewmodels/recoil) and **`Fraktality/spr`** / **`littensy/ripple`** (props/UI), replicating procedural state via Attributes or `UnreliableRemoteEvent`.

[Full research report](../../../docs/research/04-animation-and-rigging-pipelines.md)
