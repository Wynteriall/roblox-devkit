# AJU-First Procedural Rigging and Open Cloud Animation Sync

Status: accepted

We standardize every **Starter Kit** on Roblox's **Avatar Joint Upgrade (AJU)** (`AnimationConstraint` + `BallSocketConstraint`) for R15/R15+ characters—applying all procedural `.Transform` overlays during `RunService.PreSimulation` guarded by `not animator.EvaluationThrottled`—and eliminate manual Studio "Publish to Roblox" animation dialogs by pairing `AnimationClipProvider:RegisterAnimationClip` for zero-upload local Studio previews with headless **Asphalt** (`[inputs.animations]`, Open Cloud Assets API v1 `assetType = "Animation"`, `.rbxm`/`.rbxmx`) for automated publishing and typed Luau ID codegen.

## Considered Options

- **AJU-first `ProceduralRig` + `AnimationClipProvider` + Asphalt Open Cloud `.rbxm` sync (chosen)**: Matches Roblox's default spawn joints on new experiences (where `Motor6D` lookups fail), unlocks \$0 active physics ragdolls (`AnimationConstraint.IsKinematic = false`) and Adaptive Animation, prevents exponential pose drift when Animator LOD throttles, and handles Roblox's *no-in-place-overwrite* animation rule transparently via Asphalt's content-hashed lockfile and generated `Assets.Animations` module.
- **Disable `AvatarJointUpgrade` and rely on legacy `Motor6D` + `KeyframeSequenceProvider`**: Reuses older community scripts, but forfeits `AnimationConstraint` ragdolls, breaks `CurveAnimation` previews (deprecated `KeyframeSequenceProvider` rejects `CurveAnimation`), and fights Roblox's forward platform default.
- **In-Studio `AssetService:CreateAssetAsync` uploader or batched manual Studio publish**: `AssetService:CreateAssetAsync` does not support `Enum.AssetType.Animation` in the engine API, and manual per-clip Studio publishing creates a repetitive human bottleneck on every revision.

## Consequences

- `ProceduralRig` must resolve `AnimationConstraint` before falling back to `Motor6D` (reserved for non-avatar mechanical rigs and FPS viewmodels) or `Bone` (R1 skinned meshes), and replicate procedural scalars (aim pitch, lean) via Instance Attributes or `UnreliableRemoteEvent` since `.Transform` is `NotReplicated`.
- Dev-mode `KeyframeSequence`/`CurveAnimation` clips must be mirrored into `ReplicatedStorage` when client scripts call `AnimationClipProvider:RegisterAnimationClip` during Studio playtests (`ServerStorage`/`AnimSaves` does not replicate to clients), and never referenced in live servers.
- External `.fbx`/`.glb` animation clips import once via Studio's 3D Importer and export as `.rbxm` into `[inputs.animations]` before `asphalt sync cloud`; group-owned experiences must set `groupId` in `asphalt.toml` because Roblox animations default to Restricted creator ownership.
