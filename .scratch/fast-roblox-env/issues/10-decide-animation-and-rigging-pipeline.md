# Decide the Animation & Rigging pipeline

Type: grilling
Status: resolved
Blocked by: 01, 04

## Question

Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research $0 Roblox animation, rigging, and procedural motion pipelines](./04-animation-and-rigging-pipelines.md), what is our canonical \$0 **Animation & Rigging** workflow for 1-Week MVPs?

Specifically decide:
1. The priority split between **procedural/IK motion** (`IKControl`, Motor6D springs, viewmodel procedural rigs), **Roblox Studio MCP `generate_animation`**, and **Blender + Mixamo / free mocap `.fbx` retargeting**.
2. The canonical rule for default rig targets (R15 standard vs custom rigs) in a 1-week sprint.
3. The exact workflow for handling the `KeyframeSequence` -> playable `AnimationId` publishing step (local Studio testing via `KeyframeSequenceProvider` vs automated Open Cloud or batched human upload checkpoint).

## Answer

### 1. Default Rig Standard & Character/NPC Rigging Strategy
- **R15 / R15+ (AJU Enabled) Universal Humanoid Default**: All players and humanoid NPCs default to native R15/R15+ with Roblox's **Avatar Joint Upgrade** (`AnimationConstraint` + `BallSocketConstraint`, never disabling AJU or targeting legacy R6).
- **Custom Stylized Humanoid NPCs**: Prefer Studio MCP `generate_avatar(pipelineName="npc")` or Blender mesh → `auto_setup_avatar(setup_type="Development")` (skips Marketplace fees and forced decimation). For pre-rigged Blender/Mixamo humanoids, use Studio's **Adaptive Animation** (`HumanoidRigDescription` + `DigitsRigDescription` + T-pose once) so custom characters play all R15, Catalog, and `generate_animation` clips automatically without per-clip Blender retargeting.
- **Non-Humanoids, Viewmodels & Mechanical Props**: Reserve **R1 single skinned meshes** (`MeshPart` + `Bone` hierarchy, max 4 bone weights/vertex, paired with separate physics colliders since `Bone` deformation is visual-only) or multi-part **`Motor6D`** rigs under `AnimationController` + `Animator` strictly for non-humanoid creatures, mechanical props, and FPS viewmodels.

### 2. Motion Authoring Priority Split & Blender Addons
- **Strict 4-Tier Authoring Hierarchy** (cuts baked clips by 60–80%):
  1. **Tier 1 — 100% Procedural / Native C++ `IKControl` First** *(zero baked clips, zero uploads)*: Interactive props (doors, chests, turrets, pickups), FPS viewmodels (sway, bob, ADS, recoil), active death/knockback ragdolls (`AnimationConstraint.IsKinematic = false`), and character overlays (head/torso `LookAt`, aim pitch, footplanting, two-hand foregrips) via C++ `IKControl` + AJU-safe `.Transform` overlays in `RunService.PreSimulation`.
  2. **Tier 2 — Roblox's 17 Built-In \$0 Catalog Packs** *(zero uploads)*: Default player & NPC locomotion (walk, run, jump, fall, climb, swim, idle).
  3. **Tier 3 — Studio MCP `generate_animation`**: Primary generator for custom R15+ humanoid actions, combat swings, reloads, and emotes (passing `textPrompt` verbatim per tool schema, or upscaling legacy R6 clips via `inputAssetId`).
  4. **Tier 4 — Blender + Commercial-Safe Free Mocap Fallback**: **Adobe Mixamo** (primary) and **CMU Mocap** (secondary) when Catalog + `generate_animation` cannot cover specialized cycles. **Permanently ban Bandai Namco Research Motion Dataset** (`CC BY-NC 4.0`, non-commercial only).
- **Day-0 Blender Rigging/Animation Addons (Quality & Efficiency)**:
  - Install **`rokoko-studio-live-blender`** (LGPL-3.0, \$0, 100% offline bone retargeting with no Rokoko account/hardware) and **RBXMonkey (`Cautioned/Blender-Animations-Plugin` + Studio plugin `16708835782`)** (GPL-3.0, \$0, live Blender↔Studio TCP rig/keyframe sync with lossless easing) in the Day-0 **Toolchain** alongside headless `bpy` scripts (`FBX_SCALE_UNITS`, `add_leaf_bones=False`) and `ahujasid/mcp-for-blender`.
  - **Exclude `Roblox/roblox-blender-plugin`**: Does not upload standalone `Animation` assets and creates `PackageLink` packages that conflict with our locked **Asset Sanitizer** pipeline.

### 3. Local Studio Iteration & Headless Cloud Publishing ([ADR 0004](../../../docs/adr/0004-aju-procedural-rigging-and-open-cloud-animation-sync.md))
- **Zero-Upload Local Studio Preview**: Use **`AnimationClipProvider:RegisterAnimationClip(clip)`** (banning deprecated `KeyframeSequenceProvider`, which rejects `CurveAnimation`), mirroring dev `KeyframeSequence`/`CurveAnimation` clips into `ReplicatedStorage` so Studio Client and Server playtests preview instantly.
- **Automated Headless Publishing**: Save finalized clips as **`.rbxm`** (or `.rbxmx`) into an Asphalt `[inputs.animations]` folder and publish via **`asphalt sync cloud`** (Open Cloud Assets API v1 `assetType = "Animation"`, `model/x-rbxm`, \$0, up to 20 MB). Asphalt's content-hashed lockfile + typed Luau `Assets.Animations` codegen automatically manages Roblox's *no-in-place-overwrite* rule for animations and uses our personal `userId` default (with one-line `groupId` override for group games where animations default to Restricted).
- **External `.fbx`/`.glb` Clips & Explicit Bans**: Import raw `.fbx`/`.glb` animations once via Studio's 3D Importer → export `.rbxm` into `[inputs.animations]` → let Asphalt publish and generate IDs. Keep Studio MCP `open_cloud_invoke` as ad-hoc fallback; **ban** attempting custom `AssetService:CreateAssetAsync` animation uploaders (`Enum.AssetType.Animation` is unsupported).

### 4. Starter Kit Modules, State Machines & Phase-1 Smoke Tests
- **Pre-Wired Starter Kit Animation Stack**:
  - Bundle **Nevermore `Spring`** (MIT, single-file lazy `os.clock()` analytical spring for `number`/`Vector2`/`Vector3` recoil/sway/lean impulses) alongside already-locked `Fraktality/spr` (Instance properties) and `sleitnick/shake`.
  - Pre-wire **`AnimBridge`** (dual Asphalt prod IDs + Studio-only `AnimationClipProvider:RegisterAnimationClip` dev preview + `Animator:GetTrackByAnimationId()` track caching + server-created `Animator` enforcement) and **`ProceduralRig`** (AJU-safe `AnimationConstraint` → `Motor6D` → `Bone` lookup, single `RunService.PreSimulation` loop guarded by `not animator.EvaluationThrottled`, `IKControl` helpers enforcing `Enabled = false` disable discipline, `AnimationConstraint.IsKinematic = false` ragdoll helper, and Attribute / `UnreliableRemoteEvent` sync of look-pitch/lean scalars).
  - Keep **`ViewmodelRig`** (FPS camera-attached arms/weapon), **`AnimNation`**, and **custom Luau FABRIK/CCDIK** opt-in per genre.
- **Animation State Machines**: Default to **pure Luau animation state machines** (`Animator` + `AdjustWeight`/`AdjustSpeed`/`AnimationPriority`, fully Rojo-synced, agent-authorable, and Lune-testable), keeping Studio's GUI **Animation Graph Editor** opt-in strictly for human-sculpted 2D directional locomotion blend trees.
- **Phase-1 Verification Smoke Tests (No Mid-Map Spike)**:
  1. Live Studio MCP `generate_animation` call confirming exact output location/shape (unpublished `KeyframeSequence`/`CurveAnimation` vs auto-published `AnimationId`) and duration/rate behavior.
  2. Live smoke test verifying `@lune/roblox` `serializeModel` `.rbxm` `KeyframeSequence` upload via Asphalt / Open Cloud `assetType: "Animation"` (falling back to Studio-saved `.rbxm` if Roblox rejects externally edited binaries).
  3. Live Blender `.fbx` facing test resolving the official doc polarity discrepancy (`-Z` in `auto-setup-requirements.md` vs `+Z` in `art/blender.md`) to lock one verified `bpy` export preset.
- **Domain artifacts recorded**: Created [ADR 0004](../../../docs/adr/0004-aju-procedural-rigging-and-open-cloud-animation-sync.md) (no new `GLOSSARY.md` terms required).
