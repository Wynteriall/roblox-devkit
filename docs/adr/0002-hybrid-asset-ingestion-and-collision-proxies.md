# Hybrid Asset Ingestion and Invisible Part Collision Proxies

Status: accepted

We split automated \$0 asset ingestion across **Asphalt v2.0.2** for 2D UI, SVGs, PBR textures (`bleed = false`), and audio (`sync studio` → `sync cloud`) and **Studio MCP `open_cloud_invoke` + `rbx-import-asset`** for Blender `.glb`/`.fbx` 3D models, paired with an automated post-import **Asset Sanitizer** that disables collision on detailed architectural `MeshPart`s (`CanCollide = false`, `CollisionFidelity = Box`) and relies on invisible `Part` box colliders bundled inside each **Modular Kit** prefab.

## Considered Options

- **Asphalt (2D/PBR/Audio) + `open_cloud_invoke` (`.glb`/`.fbx`) + invisible `Part` colliders (chosen)**: Plays to each tool's verified strength—Asphalt provides zero-upload `sync studio`, hash lockfiles, alpha-bleed control, and typed Luau codegen, while `open_cloud_invoke` + post-import sanitization compensates for Open Cloud exposing zero 3D Importer flags. Invisible `Part` proxies give crisp, cheap physics because Roblox has no `UCX_`/`_COL` custom collision suffix (`_Geo` is avatar visual geometry only).
- **Asphalt for 3D `.glb`/`.fbx` uploads**: Explicitly discouraged by Asphalt's own documentation because Open Cloud exposes no 3D import settings (`Anchored`, `CollisionFidelity`, `Scale Unit`).
- **`PreciseConvexDecomposition` everywhere**: Inflates physics memory and creates snag-prone convex hulls on ornate wall/arch trim; reserve it strictly for simple arches and doorframes.

## Consequences

- Blender scripts must pre-bake exact `1 Blender unit = 1 stud` scale, Y-up orientation, applied transforms, grid-aligned pivots, and single-material-per-mesh splits before exporting `.glb`.
- Every imported model (Blender or fallback Creator Store) must pass the **Asset Sanitizer** before entering `ReplicatedStorage.Kit` or `Workspace`.
