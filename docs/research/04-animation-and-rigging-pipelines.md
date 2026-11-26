# Roblox $0 Animation, Rigging, and Procedural Motion Pipelines

> **Scope**: Primary-source architectural research for `roblox-devkit` (Windows 11, Roblox-only, strictly \$0, agent-first with minimal human checkpoints, targeting a polished **1-Week MVP**).
> **Date verified**: 2026-11-26 (verified against `Roblox/creator-docs` `main`, local Roblox Studio MCP schemas, Open Cloud Assets API v1 OpenAPI spec, and primary open-source repositories).

---

## Executive Summary & Recommended 1-Week MVP Pipeline

Antigravity can deliver polished character, NPC, viewmodel, and prop motion at **\$0** with **zero manual Studio timeline keyframing** by combining four verified layers:

1. **Zero-upload base locomotion & AI hero clips**: Use Roblox's 17 built-in **\$0 Catalog animation packs** for standard locomotion, Studio MCP **`generate_animation`** for custom R15+ action/emote clips, and **`generate_avatar`** / **`auto_setup_avatar(setup_type="Development")`** for humanoid NPCs.
2. **Eliminate baked animations for viewmodels, props, and secondary motion**: Drive FPS viewmodels, props, doors, camera/weapon recoil, and hit reactions purely with analytical Luau springs (**Nevermore `Spring`** / **`Fraktality/spr`**), native C++ **`IKControl`** (footplanting, aiming, two-hand grips, head look-at), and **`AnimationConstraint`** physical ragdolls (`IsKinematic = false`).
3. **Automated `AnimationId` publishing via Open Cloud (no manual Studio upload dialog per clip)**: Roblox's Open Cloud Assets API v1 natively supports `assetType: "Animation"` for `.rbxm`/`.rbxmx` files (`model/x-rbxm`). Iterate locally in Studio with `AnimationClipProvider:RegisterAnimationClip`, then batch-publish to live servers via **Asphalt** (`asphalt sync cloud`) or Studio MCP **`open_cloud_invoke`**.
4. **Future-proof against the Avatar Joint Upgrade (AJU)**: New Roblox experiences spawn R15 avatars with **`AnimationConstraint` + `BallSocketConstraint`**, not `Motor6D`. All **Starter Kit** procedural joint scripts must target `AnimationConstraint` (falling back to `Motor6D` for custom mechanical rigs/viewmodels), write to `.Transform` during `RunService.PreSimulation`, and guard against `Animator.EvaluationThrottled`.

### End-to-End Pipeline by Asset Category

| Category | Authoring / Sourcing (\$0) | Rigging Strategy | Testing -> Publishing Path | Manual Human Checkpoints |
| --- | --- | --- | --- | --- |
| **Player Locomotion** | 17 built-in Roblox Catalog packs + `Animation Graph Editor` | Native R15 (`AnimationConstraint` via AJU) | Direct `rbxassetid://` (already public on Roblox) | Optional Graph Editor review |
| **Custom Humanoid Actions / Emotes** | Studio MCP `generate_animation` (text prompt or R6->R15 upscale) or Mixamo/CMU mocap | Native R15 / R15+ (`HumanoidRigDescription`) | Local `AnimationClipProvider:RegisterAnimationClip` -> **Asphalt** / `open_cloud_invoke` (`Animation`, `.rbxm`) | One-time MCP folder & API key setup; visual QA |
| **Custom Stylized NPCs** | `generate_avatar` (`pipelineName="npc"`) or Blender mesh -> `auto_setup_avatar(setup_type="Development")` or Blender rig + **Adaptive Animation** | R15 / R15+ or Custom skinned mesh mapped via `HumanoidRigDescription` | Reuses all R15 / Catalog / `generate_animation` clips automatically | 1 Studio 3D Importer + Adaptive Animation T-pose check for custom non-R15 meshes |
| **Non-Humanoid Creatures (spiders, mechs, drones)** | Blender `bpy` R1 skinned mesh (`Bone` hierarchy) or multi-part `Motor6D` rig | `AnimationController` + `Animator` + `IKControl` (`Bone` or `Motor6D`) | Procedural `IKControl` + springs (zero baked clips) or `.fbx`/`.glb` -> Studio -> `.rbxm` -> Asphalt | 1 Studio 3D Importer pass if importing `.fbx`/`.glb` clips |
| **FPS Viewmodels** | Blender R1 skinned arms/weapon or `Motor6D` viewmodel | Local client-only `Camera` child (`Motor6D` / `Bone`) | 100% procedural (Nevermore `Spring` sway/bob/ADS/recoil + `IKControl` left-hand grip) | None (zero animation uploads needed) |
| **Interactive Props (doors, chests, turrets, pickups)** | Static segmented meshes (`/segment_mesh` or Blender) | `Motor6D` or `CFrame`/`PivotTo` | 100% procedural (`Fraktality/spr` or `AnimNation` springs/splines) | None |

---

## 1. Roblox Studio MCP Animation & Avatar Tools

### 1.1 `generate_animation` (Studio MCP Connector)

Verified against the local MCP tool schema (`C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_animation.json`):

- **Capabilities**:
  1. **Text-to-Animation**: Pass `textPrompt` (schema rule: *pass the prompt verbatim without paraphrasing, summarizing, or adding detail*) to generate a new **R15+** animation clip.
  2. **R6-to-R15 Upscaling**: Pass `inputAssetId` of an existing R6 animation clip to rebuild/upscale it for R15.
- **Parameters**:
  - `studio_id` (required): Target Roblox Studio instance from `list_roblox_studios`.
  - `textPrompt` (optional string) / `inputAssetId` (optional string).
  - `duration` (optional number, **1 to 30 seconds**): Omit unless an exact duration is requested so the model chooses automatically.
  - `instance_path` (optional string, e.g., `"Workspace.Rig1"`): Omit to animate the currently selected rig or auto-insert a default rig.
- **Rig Compatibility**: Targets **R15 / R15+** bipedal rigs (and custom bipedal rigs configured with `HumanoidRigDescription` + `DigitsRigDescription` under [Adaptive Animation](https://create.roblox.com/docs/characters/adaptive-animation)). It does **not** generate animations for non-humanoid skeletons (quadrupeds, insects, turrets, viewmodels).
- **Unverified / Newly Surfaced Fog**: The local MCP schema does not specify whether `generate_animation` writes an unpublished `KeyframeSequence`/`CurveAnimation` into `ServerStorage` / rig `AnimSaves` or returns an auto-published `AnimationId`, nor does it state a daily quota (unlike `/generate_procedural_model`, which is documented at 50/24h in [`assistant/guide.md`](https://create.roblox.com/docs/assistant/guide)). Run a single live MCP smoke test during **Starter Kit** bring-up to lock down its exact return payload.

### 1.2 `auto_setup_avatar` & `generate_avatar` (Studio MCP Connectors)

Verified against local schemas (`C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/auto_setup_avatar.json`, `C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/generate_avatar.json`) and official docs ([Avatar Setup](https://create.roblox.com/docs/avatar-setup), [Avatar Setup Specifications](https://create.roblox.com/docs/avatar-setup/auto-setup-requirements)):

| Tool | Input | Runtime | Output | 1-Week MVP Guidance |
| --- | --- | --- | --- | --- |
| **`generate_avatar`** | `textPrompt`, optional `avatarName`, `dynamicHead`, `pipelineName` (`"npc"` baked clothing vs `"modesty"` body only), `r15Plus` (`HumanoidRigDescription` + `DigitsRigDescriptions`) | Several minutes (prefer async + `wait_job_finished`) | Fully rigged, animatable R15/R15+ avatar uploaded as persistent asset & inserted into `Workspace` | Fastest \$0 path to generate rigged humanoid NPCs from scratch (`pipelineName: "npc"`). |
| **`auto_setup_avatar`** | Static `Workspace` `Model` (`instance_path`), `setup_type` (`"Platform"` vs `"Development"`), `classifications` (`Body`, `Layered`, `EyeLayered`, `Rigid`), `r15_plus`, `decal_to_dynamic_head`, `align_front_angle`, `reduce_triangles` | 3–5 minutes | Rigged, skinned, caged, 15-part partitioned R15/R15+ avatar placed beside the input model | **Always set `setup_type: "Development"`** for in-experience NPCs/characters (`reduce_triangles` defaults to `false`, skips strict Marketplace validation, and incurs **\$0** unlike Marketplace publishing fees). |

**Hard Input Requirements for `auto_setup_avatar`** ([`auto-setup-requirements.md`](https://create.roblox.com/docs/avatar-setup/auto-setup-requirements)):
- **Humanoid topology only**: 2 arms, 2 legs, torso, head, distinct unmerged neck, contiguous watertight body (except eyes/mouth). Fails on non-humanoids, extreme asymmetry, missing necks, or wildly non-proportional limbs.
- **Pose & Facing**: Upright **A-pose** or **T-pose** (avoid I-pose); front facing **-Z** (pass `align_front_angle: true` if already facing `-Z` to prevent mis-inference).
- **Dynamic head vs 2D decal**: Generating a full dynamic head requires 5 unmerged head components (2 eyeballs, upper teeth, lower teeth, tongue sharing zero vertices with the head mesh). For stylized low-poly NPCs with flat painted faces, pass `decal_to_dynamic_head: true` (requires full body + head, `SurfaceAppearance` preferred over `MeshPart.TextureID`, and deleting any pre-existing `FaceControls`).
- **Triangle budgets**: Platform preset enforces **10,742 tris max** (Head 4,000, Torso 1,750, each Arm/Leg 1,248; note limb capping adds triangles). Development preset (`reduce_triangles: false`) avoids destructive auto-decimation.
- **Pre-rigged partial inputs**: Accepts unrigged single/multi-mesh bodies, pre-partitioned 15-part meshes named to R15 convention, or standard/advanced R15 armatures (preserves custom rig if it matches [Character Body Specifications](https://create.roblox.com/docs/avatar/character-bodies/specifications#rigging)).

### 1.3 Built-In Studio Alternatives (Human-Assisted, \$0)

- **17 Built-in Catalog Animation Packs** ([`animation/using.md#catalog-animations`](https://create.roblox.com/docs/animation/using#catalog-animations)): Astronaut, Bubbly, Cartoony, Elder, Knight, Levitation, Mage, Ninja, Pirate, Robot, Rthro, Stylish, Superhero, Toy, Vampire, Werewolf, and Zombie — all verified public `AnimationId`s (Run, Walk, Jump, 3 Idles, Fall, Swim, SwimIdle, Climb) ready to assign at \$0 with zero uploads.
- **Animation Capture — Body & Face** ([`animation/capture.md`](https://create.roblox.com/docs/animation/capture)): Beta `Live Animation Creator` converts a single-person `.mp4`/`.mov` (< 15s, single continuous shot, well-lit) into R15 keyframes in ~1 minute inside Studio; beta `Face Capture` records up to 60s of webcam FACS animation. Useful fallback if text-to-animation and Mixamo lack a niche gesture, though it requires Studio GUI interaction.

---

## 2. The `KeyframeSequence` / `CurveAnimation` -> Playable `AnimationId` Pipeline

### 2.1 `KeyframeSequence` vs `CurveAnimation`

Verified against [`KeyframeSequence.yaml`](https://create.roblox.com/docs/reference/engine/classes/KeyframeSequence), [`CurveAnimation.yaml`](https://create.roblox.com/docs/reference/engine/classes/CurveAnimation), and [`animation/curve-editor.md`](https://create.roblox.com/docs/animation/curve-editor):

| Dimension | `KeyframeSequence` | `CurveAnimation` |
| --- | --- | --- |
| **Inheritance** | Subclass of `AnimationClip` | Subclass of `AnimationClip` |
| **Data Model** | Chronological `Keyframe` children containing nested `Pose` instances (quaternion-based; supports `Linear`, `Constant`, `CubicV2`, `Elastic`, `Bounce` easing) | Hierarchy of `Folder`s mirroring joint names containing independent `Vector3Curve` (`Position`), `EulerRotationCurve`/`RotationCurve` (`Rotation`), and `FloatCurve` (e.g., `FaceControls` FACS) |
| **Programmatic Authoring (Luau / Lune)** | **Best choice** — trivial hierarchy (`KeyframeSequence -> Keyframe -> Pose`) | More verbose curve key construction, supports partial/relative hierarchy matching |
| **External DCC Imports (FBX / glTF)** | Legacy; Studio Curve Editor promotes `KeyframeSequence` -> `CurveAnimation` one-way | Standard modern output for 3D Importer & Curve Editor; supports independent channel tangents & FACS |
| **Default-Animation Quirk** | Final keyframe must be named `"End"` (case-sensitive) when replacing default `Animate` clips ([`animation/editor.md`](https://create.roblox.com/docs/animation/editor#export-an-animation)) | Converting Quaternion -> Euler in Curve Editor is irreversible; verify rotation mode before converting |

### 2.2 Local Studio Playtest Loop (`AnimationClipProvider`)

Verified against [`KeyframeSequenceProvider.yaml`](https://create.roblox.com/docs/reference/engine/classes/KeyframeSequenceProvider) and [`AnimationClipProvider.yaml`](https://create.roblox.com/docs/reference/engine/classes/AnimationClipProvider):

- **`KeyframeSequenceProvider` is officially deprecated** (does not support `CurveAnimation`). Use **`AnimationClipProvider`** instead.
- **`AnimationClipProvider:RegisterAnimationClip(clip)`** (returns a temporary hash `ContentId`) and **`RegisterActiveAnimationClip(clip)`** (returns a temporary `active://` URL) register any local `KeyframeSequence` or `CurveAnimation` for immediate playback via `Animation.AnimationId` with **zero upload latency**:

```luau
local AnimationClipProvider = game:GetService("AnimationClipProvider")

local function loadLocalClip(animator: Animator, clip: AnimationClip): AnimationTrack
	local tempId = AnimationClipProvider:RegisterAnimationClip(clip)
	local anim = Instance.new("Animation")
	anim.AnimationId = tempId
	return animator:LoadAnimation(anim)
end
```

- **Hard Live-Server Boundary (verbatim from official API reference)**:
  > *"The asset ID generated by this function is temporary and cannot be used outside of Studio. Developers wishing to generate an asset ID that can be used online should upload the `Class.AnimationClip` to Roblox."*
- **Studio Client/Server Replication Pitfall** ([`animation/editor.md`](https://create.roblox.com/docs/animation/editor#save-an-animation)): Studio saves local animation clips under `ServerStorage` (referenced via `rig.AnimSaves` `ObjectValue`), which does **not** replicate to clients. If local `LocalScript`s register preview clips during Studio Playtests, mirror the `KeyframeSequence`/`CurveAnimation` folder into `ReplicatedStorage` in dev mode (or register on the server for NPC rigs).
- **Direct Pose Sampling (`ClipEvaluator`)**: `AnimationClipProvider:GetClipEvaluatorAsync(assetId)` yields and returns a `ClipEvaluator` to sample a published clip's pose at any arbitrary timestamp without running an `Animator` ([`AnimationClipProvider.yaml`](https://create.roblox.com/docs/reference/engine/classes/AnimationClipProvider#GetClipEvaluatorAsync)).

### 2.3 Automated Cloud Publishing — Solving the Bottleneck

**Verdict: A human Studio GUI "Publish to Roblox" step is NO LONGER required for `.rbxm`/`.rbxmx` animations.**

Verified across three independent primary sources:
1. **Open Cloud Assets API v1 (`POST /assets/v1/assets`)** ([`cloud/guides/usage-assets.md`](https://create.roblox.com/docs/cloud/guides/usage-assets#supported-asset-types-and-limits), [`reference/cloud/assets/v1.json`](https://create.roblox.com/docs/reference/cloud/assets/v1)):
   - Explicitly supports **`assetType: "Animation"`** with `.rbxm` or `.rbxmx` files (`Content-Type: model/x-rbxm`), up to **20 MB per call**, at **\$0**.
   - Requires `x-api-key` (or OAuth2 Bearer token) with **`asset:read`** and **`asset:write`** scopes. Returns an async `operations/{operationId}` polled via `GET /assets/v1/operations/{operationId}` until `done == true`, yielding the persistent numeric `assetId`.
2. **Asphalt CLI (`jackTabsCode/asphalt`)** (MIT, installable via Rokit: `rokit add jacktabscode/asphalt`; verified verbatim in [`src/asset.rs`](https://github.com/jackTabsCode/asphalt/blob/main/src/asset.rs#L31-L46) and [`README.md`](https://github.com/jackTabsCode/asphalt/blob/main/README.md#supported-asset-types)):
   - Automatically parses `.rbxm`/`.rbxmx` files via `rbx_binary`/`rbx_xml`, checks whether the root instance class is `KeyframeSequence` or `CurveAnimation`, uploads with `assetType = "Animation"` and MIME `model/x-rbxm`, records hashes/IDs in `asphalt.lock.toml`, and **auto-generates typed Luau modules** with `rbxassetid://...` strings (or `Content`).
   - Supports `asphalt sync studio` for local testing and `asphalt sync cloud --dry-run` for CI checks.
3. **Roblox Studio MCP `open_cloud_invoke`** (`C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/open_cloud_invoke.json`):
   - Directly supports multipart file uploads for `.rbxm` and `.rbxmx` (up to 5 files of 20 MB each) to `POST /assets/v1/assets` using `scopes: ["asset:read", "asset:write"]`, with authentication handled automatically by Studio Assistant (requires one-time human approval of the local asset directory + scopes in *Assistant Settings -> MCP Permissions*).

### 2.4 Critical Publishing Caveats & Traps (Primary-Source Verified)

- **`AssetService:CreateAssetAsync` does NOT support `Animation`**: Contrary to outdated or hallucinated forum snippets, the official [`AssetService.yaml`](https://create.roblox.com/docs/reference/engine/classes/AssetService#CreateAssetAsync) restricts `CreateAssetAsync` to **locally loaded plugins only** and lists only five supported `Enum.AssetType` values: `Model`, `Plugin`, `Mesh` (`EditableMesh`), `Image` (`EditableImage`), and `Audio` (`AudioTextToSpeech`). Do **not** build an in-Studio plugin uploader around `CreateAssetAsync` for animations; use **Open Cloud Assets API (`Asphalt` / `open_cloud_invoke`)**.
- **External `.rbxm` Serialization Caveat** ([`usage-assets.md`](https://create.roblox.com/docs/cloud/guides/usage-assets#supported-asset-types-and-limits)): Official docs warn that *".rbxm or .rbxmx files edited outside of Roblox Studio might not upload or function."* While **Lune** (`@lune/roblox`'s `roblox.serializeModel({ keyframeSeq })`, [`lune-org/lune`](https://github.com/lune-org/lune)) can author `.rbxm` `KeyframeSequence` files headlessly, validate Lune-emitted `.rbxm` uploads with a live smoke test before automating bulk procedural keyframe baking; if Open Cloud rejects a specific field, generate or re-save the `.rbxm` inside Studio first.
- **No In-Place Content Overwrite for Animations**: Open Cloud `PATCH /v1/assets/{assetId}` only updates content bodies for **Models** (`.fbx`), not Animations ([`v1.json`](https://create.roblox.com/docs/reference/cloud/assets/v1), [`usage-assets.md`](https://create.roblox.com/docs/cloud/guides/usage-assets#update-an-existing-asset)). Every animation revision creates a new `assetId` — **Asphalt's** content-hashed lockfile + Luau codegen handles this transparently without manual ID copy-pasting.
- **Creator Ownership & Permissions Trap** ([`animation/editor.md`](https://create.roblox.com/docs/animation/editor#export-an-animation), [`projects/assets/privacy.md`](https://create.roblox.com/docs/projects/assets/privacy)): Animations are **Restricted** to their uploader by default (they are *not* controlled by the Image/Decal/Mesh Asset Privacy toggle). If your experience is **Group-owned**, you MUST upload with `creationContext.creator.groupId` (or `type = "group"` in `asphalt.toml`); user-owned animations fail silently in live group servers until explicitly granted per-experience in Creator Dashboard or bulk-granted in the Revamped Asset Manager.
- **Raw `.fbx`/`.gltf` Animations Cannot Target `assetType: "Animation"`**: Open Cloud `Animation` only accepts `.rbxm`/`.rbxmx`. Uploading `.fbx`/`.gltf` to `assetType: "Model"` creates a Package with no access to 3D Importer flags (`Rig Type`, `Scale Unit`, `Keep Zero Influence Bones`) — [Asphalt's README](https://github.com/jackTabsCode/asphalt/blob/main/README.md#supported-asset-types) explicitly advises importing `.fbx`/`.gltf` via Studio's 3D Importer first, then saving `.rbxm` for Asphalt.

---

## 3. Blender + Free \$0 Mocap & Procedural Rigging Pipeline

### 3.1 Commercial License Audit for \$0 Motion Capture Libraries

| Library / Source | Cost | Commercial Roblox Game Use? | License / Terms Summary (Primary Source) | Technical Notes |
| --- | --- | --- | --- | --- |
| **Adobe Mixamo** | **\$0** | **YES (Royalty-free)** | Free for personal, commercial, and non-profit video games; no attribution required; cannot redistribute/sell raw `.fbx` files standalone (must be baked into finished game); no ML training ([Adobe Mixamo FAQ](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html)). | Best \$0 source for clean humanoid combat, locomotion, and idle cycles + instant auto-rigging. Requires standard Adobe ID (not Enterprise/Federated or China country code). |
| **CMU Graphics Lab Motion Capture Database** | **\$0** | **YES (Free for all uses)** | Verbatim from [mocap.cs.cmu.edu](http://mocap.cs.cmu.edu/): *"You may include this data in commercially-sold products, but you may not resell this data directly, even in converted form."* Requests citation of NSF Grant `#0196217`. | 2,605 trials across 6 categories; prefer higher-numbered subjects; hand/toe joints are noisy and fingers/thumbs are not captured. BVH conversions available via cgspeed. |
| **Rokoko Studio Starter + `rokoko-studio-live-blender`** | **\$0** | **YES (Free packs & own captures)** | Blender plugin is **LGPL-3.0** ([`Rokoko/rokoko-studio-live-blender`](https://github.com/Rokoko/rokoko-studio-live-blender), 526 stars). Rokoko Studio Free Starter allows unlimited `.fbx` exports; `.bvh` export & live streaming require paid plans. Free Rokoko mocap packs allow commercial project use (no raw resale). | **Highest value for our Toolchain**: The Blender add-on's built-in **Retargeting** panel works 100% offline/free inside Blender (T-pose -> Build Bone List -> Auto Scale -> Retarget) with zero Rokoko account/hardware needed! |
| **Bandai Namco Research Motion Dataset** | \$0 | **NO — DO NOT USE** | Explicitly **`CC BY-NC 4.0`** (NonCommercial) for both Dataset-1 and Dataset-2 ([`BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset`](https://github.com/BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset#license)). Only the Blender viewer scripts are MIT. | **Hard legal exclusion** for any monetized Roblox experience (Game Passes, Dev Products, Premium Payouts). |

### 3.2 Blender-to-Roblox Connectors & Tools (\$0)

1. **Adaptive Animation Shortcut (Prefer First for Custom Humanoids!)** ([`characters/adaptive-animation.md`](https://create.roblox.com/docs/characters/adaptive-animation)):
   - Instead of retargeting every Mixamo/Rigify animation to R15 bone names in Blender, import your custom rigged humanoid `.fbx`/`.gltf` into Studio with **`Rig Type = Custom`**, open **Avatar -> Adaptive Animation -> Create**, map at least the 15 core joints to `HumanoidRigDescription` (plus optional `DigitsRigDescription` for fingers), and click **Enforce T-pose**.
   - Once configured, the custom character plays **all standard R15, Catalog, and `generate_animation` clips** directly with automatic proportion retargeting.
2. **Official `Roblox/roblox-blender-plugin`** (MIT, 262 stars, [`github.com/Roblox/roblox-blender-plugin`](https://github.com/Roblox/roblox-blender-plugin), [`art/modeling/roblox-blender-plugin.md`](https://create.roblox.com/docs/art/modeling/roblox-blender-plugin)):
   - Uses Open Cloud OAuth to upload selected Blender meshes/collections directly as **Roblox Packages** (`Model`) with `PackageLink.AutoUpdate` versioning. Great for fast rigged-mesh iteration; does **not** upload standalone `Animation` assets.
3. **RBXMonkey (`Cautioned/Blender-Animations-Plugin`)** (GPL-3.0, 126 stars, [`github.com/Cautioned/Blender-Animations-Plugin`](https://github.com/Cautioned/Blender-Animations-Plugin), Studio plugin `16708835782`):
   - Actively maintained modern successor (Blender 4.x/5.x compatible) to Den_S's Blender Rig Exporter/Importer. Provides local TCP sync (`localhost:31337`), live animation sync, `Motor6D` bone creation, camera-track viewport animation, and lossless easing transfer. (GPL-3.0 applies to derivative plugin code, not authored animations.)
4. **Headless `bpy` Batch Pipeline (Agent-First)**:
   - Antigravity can run `blender --background --python <script.py>` (or a Blender MCP Connector) to automate:
     - Simple R1 prop/creature auto-skinning (`bpy.ops.object.parent_set(type='ARMATURE_AUTO')`) and enforcing Roblox's **max 4 bone weights per vertex** (`bpy.ops.object.vertex_group_limit_total(limit=4)` + `vertex_group_normalize_all()`).
     - Automated bone-constraint retargeting (Mixamo/CMU/Rigify -> R15 bone names) + baking via `bpy.ops.nla.bake(frame_start=..., frame_end=..., only_selected=False, visual_keying=True, clear_constraints=True, bake_types={'POSE'})`.
     - Deterministic `.fbx` / `.glb` export.

### 3.3 Official Roblox Rigging & Blender Export Specs (Verified Verbatim)

Verified against [`avatar/character-bodies/specifications.md`](https://create.roblox.com/docs/avatar/character-bodies/specifications), [`avatar/character-bodies/export.md`](https://create.roblox.com/docs/avatar/character-bodies/export), [`art/blender.md`](https://create.roblox.com/docs/art/blender), [`art/modeling/export-requirements.md`](https://create.roblox.com/docs/art/modeling/export-requirements), and [`studio/importer.md`](https://create.roblox.com/docs/studio/importer):

- **Standard R15 Skeleton Hierarchy**:
  `Root -> HumanoidRootNode -> LowerTorso -> { UpperTorso -> { Head, LeftUpperArm -> LeftLowerArm -> LeftHand, RightUpperArm -> RightLowerArm -> RightHand }, LeftUpperLeg -> LeftLowerLeg -> LeftFoot, RightUpperLeg -> RightLowerLeg -> RightFoot }`.
  - `LowerTorso` and `Root` at `(0, 0, 0)`. **Zero skinning influences on `Root` or `HumanoidRootNode`** (dropped on import). Max **4 bone influences/vertex**.
- **Advanced R15+ Optional Bones** (up to 37 extra bones, mapped via `HumanoidRigDescription` + `DigitsRigDescription`):
  - Torso/Neck/Shoulders: `UpperTorso -> Spine -> Chest -> { Head -> HeadBase, LeftClavicle -> LeftUpperArm, RightClavicle -> RightUpperArm }`.
  - Hands: `{Left|Right}Hand{Thumb|Index|Middle|Ring|Pinky}{1|2|3}` (15/hand).
  - Feet: `{Left|Right}ToeBase`.
- **R1 Single Skinned Meshes** ([`art/modeling/rigging.md`](https://create.roblox.com/docs/art/modeling/rigging)): Best for props, non-humanoid creatures, foliage, and viewmodels. Imports as a `MeshPart` with nested `Bone` instances. **Physics caveat**: `Bone` deformation is purely visual and does **not** move physical collision geometry!
- **Canonical Blender Scene & `bpy` FBX Export Settings** (avoids the classic 100x scale bug and leaf-bone breakage):
  - Scene: `Unit System = None` (1 Blender unit = 1 stud), `Rotation = Degrees`, freeze all transforms (`Ctrl+A`).
  - Headless `bpy` FBX call matching official docs:

```python
import bpy

bpy.ops.export_scene.fbx(
    filepath=out_fbx,
    use_selection=True,
    path_mode='COPY',
    embed_textures=True,
    use_custom_props=True,
    apply_scale_options='FBX_SCALE_UNITS',  # Recommended over 0.01 scale hack
    axis_forward='Z',
    axis_up='Y',
    add_leaf_bones=False,                   # Crucial: leaf bones break Roblox rigs
    bake_anim=include_animation,            # False for static rigs, True for animated exports
    bake_anim_use_nla_strips=False,
    bake_anim_use_all_actions=False,
    bake_anim_force_startend_keying=False,
    bake_anim_simplify_factor=0.0,
)
```

- **glTF 2.0 (`.gltf`/`.glb`) Trade-Off** ([`art/blender.md`](https://create.roblox.com/docs/art/blender#adjust-scale-fbx), [`studio/importer.md`](https://create.roblox.com/docs/studio/importer#gltf-import-hierarchy)): Avoids FBX scaling issues entirely and natively carries PBR + multiple animation tracks (`CurveAnimation`), **but** Studio wraps each glTF mesh primitive in an extra nested `Model` (plus extra cage `Model`s and `_Node` suffixes on name collisions). Prefer **`.fbx`** for R15 character rigs/templates and **`.glb`** for clean self-contained static/R1 skinned props.

---

## 4. Runtime Procedural Animation, `IKControl`, AJU, & Open-Source Luau Libraries

### 4.1 Critical Platform Shift: Avatar Joint Upgrade (`AnimationConstraint` Replaces `Motor6D`)

Verified verbatim from [`Motor6D.yaml`](https://create.roblox.com/docs/reference/engine/classes/Motor6D), [`AnimationConstraint.yaml`](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint), and [`StarterPlayer.yaml`](https://create.roblox.com/docs/reference/engine/classes/StarterPlayer#AvatarJointUpgrade):

- In new Roblox experiences, `StarterPlayer.AvatarJointUpgrade` is **enabled by default**. Player R15 avatars now spawn with **`AnimationConstraint` + `BallSocketConstraint`**, **NOT `Motor6D`**.
- **Breaking impact on legacy Luau code**:
  - `character:FindFirstChildOfClass("Motor6D")` and `joint:IsA("Motor6D")` **return `nil` / `false`** on upgraded avatars.
  - `AnimationConstraint.C0`, `C1`, `Part0`, and `Part1` are **read-only compatibility aliases** to `Attachment0`/`Attachment1`. Writing to them fails, and mutating `RigAttachment.CFrame` breaks animation retargeting and hurts performance.
- **Built-in \$0 Physics / Ragdoll Upgrade**: `AnimationConstraint.IsKinematic` defaults to `true` (exact `Motor6D` snap behavior). Setting `IsKinematic = false` switches limbs immediately to force/torque-driven physical simulation (`AngularStrength`, `AngularDamping`, `LinearStrength`, `LinearDamping`, `MaxForce`, `MaxTorque`) — giving **active ragdolls, knockback, and death physics with zero baked death animations and zero rig rebuilding**!
- **Where `Motor6D` still belongs**: Non-avatar mechanical rigs (doors, turrets, vehicles, FPS viewmodels) where physical joint simulation is unnecessary.

### 4.2 Frame Execution Order, `.Transform` Layering, `Bone.Transform`, & Replication

Verified against [`Motor6D.yaml`](https://create.roblox.com/docs/reference/engine/classes/Motor6D#Transform), [`AnimationConstraint.yaml`](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint#Transform), [`Bone.yaml`](https://create.roblox.com/docs/reference/engine/classes/Bone#Transform), and [`Animator.yaml`](https://create.roblox.com/docs/reference/engine/classes/Animator):

1. **Exact Frame Pipeline**:
   - `RunService.PreAnimation` fires.
   - `Animator` evaluates active `AnimationTrack`s and **overwrites** `AnimationConstraint.Transform` / `Motor6D.Transform` / `Bone.Transform` (unless `animator.EvaluationThrottled == true`, in which case it reuses last frame's pose!).
   - **`RunService.PreSimulation` fires** -> **apply all procedural `.Transform` overlays here**.
   - Engine applies all `.Transform` values in a deferred parallel batch right before the physics step (far faster than writing `Motor6D.C0`/`C1`, which forces immediate per-joint physics recalculations).
2. **Mandatory LOD Throttle Guard**: Always check `if not animator.EvaluationThrottled then` before multiplying into `.Transform` — otherwise multiplying into a cached pose compounds the offset exponentially every throttled frame! (For hero NPCs that must never throttle, set `animator.PreferLodEnabled = false` sparingly.)
3. **AJU-Compatible Procedural Overlay Pattern**:

```luau
local RunService = game:GetService("RunService")

local function getJoint(part: BasePart): (AnimationConstraint | Motor6D)?
	return part:FindFirstChildWhichIsA("AnimationConstraint")
		or part:FindFirstChildOfClass("Motor6D")
end

-- Layer procedural aim/lean cleanly over playing tracks (works on AJU avatars & legacy Motor6D rigs)
RunService.PreSimulation:Connect(function(_dt: number)
	if not animator.EvaluationThrottled then
		neckJoint.Transform = computeProceduralOffset() * neckJoint.Transform
	end
end)
```

4. **Skinned Mesh `Bone` Animation**: Mutate `Bone.Transform` (local offset relative to rest `Bone.CFrame`; read world result via `Bone.TransformedWorldCFrame`). Identical `PreSimulation` timing; `NotReplicated`.
5. **Replication Rules**:
   - **`Animator` creation**: Must be created on the **server** and replicated to clients (locally created `Animator`s never replicate). Player-character tracks started on the owning client replicate automatically; NPC/non-player tracks must be loaded and started on the **server** to replicate. Always use `Animator:LoadAnimation()` (both `Humanoid:LoadAnimation()` and `AnimationController:LoadAnimation()` are deprecated), and cache tracks via `Animator:GetTrackByAnimationId()` instead of repeatedly calling `LoadAnimation()`.
   - **Procedural `.Transform` sync**: `Motor6D.Transform`, `AnimationConstraint.Transform`, and `Bone.Transform` are all **`NotReplicated`**. Replicate lightweight scalar/vector state (e.g., look pitch, lean angle, weapon ADS alpha) via Instance **Attributes** or **`UnreliableRemoteEvent`**, and evaluate `.Transform` locally on every client in `PreSimulation`.

### 4.3 Native `IKControl` Reference

Verified against [`IKControl.yaml`](https://create.roblox.com/docs/reference/engine/classes/IKControl) and [`animation/inverse-kinematics.md`](https://create.roblox.com/docs/animation/inverse-kinematics):

- **Parenting**: Direct child of `Humanoid` or `AnimationController` (which must contain an `Animator`). Supports `BasePart` (`AnimationConstraint`/`Motor6D`), `Bone` (skinned meshes), or `Attachment` as `EndEffector` / `Target` / `Pole`.
- **4 `Enum.IKControlType` Modes**:
  - `Transform` (default): Full 6-DoF position + rotation match (two-handed gun foregrip, steering wheels, climbing ledges).
  - `Position`: 3-DoF position match, preserves underlying animation rotation (footplanting on stairs/slopes, touching buttons).
  - `Rotation`: 3-DoF rotation-only match (matching foot pitch/roll to terrain normal).
  - `LookAt`: Points `EndEffector`'s local forward axis (remappable via `EndEffectorOffset`) toward `Target`'s world position (head/torso look-at, 3rd-person weapon aiming).
- **Polish & Solver Controls**:
  - `SmoothTime` (default `0.05`s): Built-in **critically damped spring**; `0` disables smoothing.
  - `Weight` (`[0, 1]`): Blends IK over base animation. **Gotcha**: `Weight = 0` does **not** fully disable solver influence (due to `SmoothTime` and `Pole`); set `Enabled = false` to completely disable.
  - `Pole`: Auto-inferred for standard R15 arms (`UpperArm -> Hand`) and legs (`UpperLeg -> Foot`); specify an explicit `Attachment` for custom rigs/creatures.
  - `Priority` (int, default `0`): **Higher values solve later and override lower values** — give the most important control a higher `Priority`.
  - `Offset` (target-space `CFrame`) & `EndEffectorOffset` (local-space `CFrame`): Drive recoil, typing, or custom aim axes without moving the `Target` instance.
  - **Joint Limits**: Native `HingeConstraint` (elbows/knees) and `BallSocketConstraint` (`LimitsEnabled = true`, `UpperAngle`) are respected by the IK solver when attachments match the joint's `Part0`/`Part1` and `C0`/`C1` inside the same `Model`.
  - **Inspection Methods**: `GetChainCount()`, `GetChainLength()`, `GetNodeLocalCFrame(i)`, `GetNodeWorldCFrame(i)`, `GetRawFinalTarget()`, `GetSmoothedFinalTarget()`.

### 4.4 Native Animation Graph Editor & State Machines

Verified against [`animation/graph-editor.md`](https://create.roblox.com/docs/animation/graph-editor):
- Visual node-based blend trees & state machines (`AnimationGraphDefinition`), published as a standard `AnimationId`, loaded via `Animator:LoadAnimation()`, and driven from Luau via `animationTrack:SetParameter("humanoidSpeed", speed)`.
- **Automatic replication** in both `Workspace.AuthorityMode.Automatic` (client drives player graph, parameters auto-replicate) and `AuthorityMode.Server` (server-authoritative with client `PredictionMode` rollback).
- Supports **`PreviewInStudio`** attribute so unpublished graphs can be playtested locally before publishing. Strong candidate for 1-Week MVP locomotion blending if using Studio GUI, though Luau state machines remain cleaner for pure-code Rojo iteration.

### 4.5 Verified \$0 Open-Source Luau Procedural Motion Libraries

All repositories and licenses verified directly from primary GitHub sources:

| Library | Primary Repo | License | Best Use in `roblox-devkit` Starter Kit |
| --- | --- | --- | --- |
| **Nevermore `Spring`** | [`Quenty/NevermoreEngine` (`Spring.lua`)](https://github.com/Quenty/NevermoreEngine/blob/main/src/spring/src/Shared/Spring.lua) | **MIT** | **Top pick for FPS viewmodels & camera recoil**: Lazy-evaluated (`os.clock()`) analytical Hooke's law spring (`Impulse`, `TimeSkip`, `SetTarget`) for `number`/`Vector2`/`Vector3` — zero idle CPU cost. |
| **`spr`** | [`Fraktality/spr`](https://github.com/Fraktality/spr) | **MIT** | **Top pick for props & UI**: Single-file analytical spring animating `Instance` properties directly (`CFrame`, `Vector3`, `number`, `UDim2`, `Color3` in CIELUV) with `(dampingRatio, frequency)` and `spr.completed`. |
| **Ripple** | [`littensy/ripple`](https://github.com/littensy/ripple) | **MIT** | Imperative springs + tweens (`CFrame`, `Vector3`, `Color3` in Oklab, `UDim2`, Wally `littensy/ripple`) with ReactLua/Vide hooks. |
| **AnimNation** | [`michaeldougal/AnimNation`](https://github.com/michaeldougal/AnimNation) | **MIT** | Combined springs (`impulse`/`target`/`bind`), `Model` CFrame tweens, `NumberSequence`/`ColorSequence` tweens, and `CFrame` splines (`slerpTweenFromAlpha`) for cinematic prop/camera paths. |
| **RbxUtil** | [`Sleitnick/RbxUtil`](https://github.com/Sleitnick/RbxUtil) | **MIT** | `Trove` (deterministic cleanup of `PreSimulation` loops & `IKControl`s) + `Shake` (camera/viewmodel trauma & impact feedback). |
| **Custom Luau IK (`procedural-animation`, CCDIK, FABRIK)** | [`skyzwrl/procedural-animation`](https://github.com/skyzwrl/procedural-animation) (MIT); EgoMoose FABRIK; dthecoolest CCDIK | **MIT** | **Use native C++ `IKControl` first** for humanoids & skinned `Bone` rigs; fall back to Luau two-bone/FABRIK/Verlet only for non-`Animator` mechanical chains (procedural ropes, capes, multi-legged mechs without `AnimationController`). |

---

## 5. Starter Kit Architecture Recommendations & Newly Surfaced Fog

### Starter Kit Modules to Pre-Wire on Day 0
1. **`AnimBridge` (Dev/Prod Dual Loader)**: Resolves clips from an **Asphalt**-generated `Assets.Animations` map in live servers, with an optional Studio-only fallback calling `AnimationClipProvider:RegisterAnimationClip` for rapid local `KeyframeSequence` iteration.
2. **`ProceduralRig` (AJU-Safe Joint Layer)**: Single `RunService.PreSimulation` loop managing `AnimationConstraint` / `Motor6D` / `Bone` `.Transform` overlays guarded by `Animator.EvaluationThrottled`, plus `UnreliableRemoteEvent` / Attribute replication of aim pitch and torso lean.
3. **`ViewmodelRig` (Zero-Baked-Animation FPS Module)**: Combines **Nevermore `Spring`** (mouse sway, stride bob, ADS transition, recoil impulse, equip tilt) + `IKControl` (`Transform` mode) for off-hand weapon grip alignment.
4. **`asphalt.toml` + Rokit Manifest**: Pre-configured for `.rbxm`/`.rbxmx` `KeyframeSequence`/`CurveAnimation` syncing (`asset:read`, `asset:write`), parameterized by `user` vs `group` creator ID.

### Newly Surfaced Fog (Needs 1 Live Verification Test Each)
1. **`generate_animation` return shape & quota**: Verify via 1 live Studio MCP call whether `generate_animation` yields an unpublished `KeyframeSequence`/`CurveAnimation` in `ServerStorage`/`AnimSaves` or an auto-published `AnimationId`, and confirm any rate limits.
2. **Headless Lune -> Open Cloud `.rbxm` Animation Acceptance**: Verify via 1 live smoke test that a `KeyframeSequence` serialized by `@lune/roblox` (`roblox.serializeModel`) uploads cleanly to `POST /assets/v1/assets` (`assetType: "Animation"`, `model/x-rbxm`) via Asphalt / `open_cloud_invoke` and plays back in a live published place (checking Roblox's *"edited outside Studio might not upload"* caveat).
3. **FBX Orientation Polarity (`+Z` vs `-Z`)**: Official docs specify **`-Z` forward** for `auto_setup_avatar` (`auto-setup-requirements.md`) vs **`+Z` forward** for standard character body specs & Blender FBX export (`specifications.md`, `art/blender.md`). Standardize a single verified Blender export preset in the **Starter Kit** during bring-up.
