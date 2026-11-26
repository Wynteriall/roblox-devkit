# Decide the Map Building, 3D Asset & PBR Material pipeline

Type: grilling
Status: resolved
Blocked by: 01, 02

## Question

**High-priority decision**: Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research $0 open-source 3D modeling, Blender MCP, and Roblox map-building pipelines](./02-open-source-map-building-and-3d-asset-tools.md), what is our canonical \$0 **Map Building, 3D Asset & PBR Material** pipeline for 1-Week MVPs?

Specifically decide:
1. Whether **Blender** (+ Blender MCP and/or headless `bpy` scripts) joins the **Toolchain** and **Connectors**, and which asset classes belong to Blender vs Roblox Studio MCP AI generators vs modular Luau/Lune builders vs scrubbed free Creator Store assets.
2. How modular world layouts are authored, stored, and regenerated (Rojo/Lune `.rbxm`/`.rbxl` builders vs Studio MCP `execute_luau` scripts vs `Terrain` + kitbashing).
3. Which CC0 PBR libraries / procedural material generators and automated asset-upload tool (`Asphalt` / Open Cloud / `upload_image`) feed `MaterialVariant` and `SurfaceAppearance`.
4. Whether any prototype/spike ticket is needed to prove the automated `.fbx`/`.glb` -> Studio import or material workflow before finalizing the Setup Plan.

## Answer

### 1. 3D Toolchain, Connectors & Asset-Class Routing
- **Blender Dual Workflow (Toolchain + Connector)**: Install **Blender LTS** into the core **Toolchain** for deterministic **headless `bpy` / Geometry Nodes scripts** (`blender --background --factory-startup --python`) covering batch **Modular Kits**, UV unwrapping, decimation, PBR/AO baking, and turntable contact sheets; **also** install and wire **`ahujasid/mcp-for-blender`** as a **Connector** (`localhost:9876`, `DISABLE_TELEMETRY=true`, paid third-party AI tools inside it banned) for interactive hero-prop look-dev, live `look` viewport checks, Poly Haven browsing, and human+agent pre-upload review.
- **Asset-class routing**:
  - **Modular Kits & Hero Props**: Blender **`.glb`** (`1 Blender unit = 1 stud`, Y-up, applied transforms, single material per mesh object, grid-aligned pivots, `<20k` tri hard cap; target `500–4,000` tris modular / `≤10k` hero). Use `.fbx` only for skinned rigs or Open Cloud in-place version updates.
  - **Collision standard**: Roblox has no `UCX_`/`_COL` custom collision suffix (`_Geo` is avatar visual geometry only). Detailed architectural `MeshPart`s default to `CanCollide = false, CanQuery = false, CanTouch = false, CollisionFidelity = Box` paired with invisible `Part` box colliders inside each prefab `Model`; reserve `PreciseConvexDecomposition` for simple arches/doorframes.
  - **One-off organic/clutter props**: Roblox Cube 3D (`generate_mesh`, `async: true`, `≤10k` tris) + `generate_texture` (`Quality` 4K PBR for focal props, `Fast` for background) or CC0 Poly Haven models decimated in Blender.
  - **Free Creator Store 3D models**: **Secondary fallback only** for non-hero dressing/foliage (`search_asset(priceFilter="free")`, preferring `verifiedCreatorsOnly=true`), always gated by the automated **Asset Sanitizer** (`execute_luau` stripping all scripts/`PackageLink`s, fixing anchoring/collisions, and enforcing triangle budgets).
  - **Explicit bans & boundaries**: Never use `generate_scene` or `generate_procedural_model` for core modular architecture (blocky primitives, 50/24h cap); hard-ban `.mp4`/`.mov` Video uploads (2,000 Robux each); keep **Lune** strictly offline for Layout Spec / room-graph validation, unit tests, and `.rbxl`/`.rbxm` audits (`PivotTo`/`WriteVoxels` are absent in `lune 0.11.1`).

### 2. World Persistence, Modular Assembly & Outdoor Terrain
- **World persistence**: Publish every new project on **Day 0 as a Private Experience** (unlocking Studio MCP `open_cloud_invoke`, MCP Permissions, cloud `save_place` version history, and mobile testing). Store level layouts in Git as data-driven Luau/JSON **Layout Specs** rebuilt by idempotent Studio `execute_luau` builders (`Model:PivotTo()`, `Workspace:Raycast()`, `ChangeHistoryService` undo), and save local `.rbxl` snapshots (`File -> Save to File`) at milestone checkpoints for offline Lune `.rbxl` audits.
- **3-layer Hybrid Outdoor Terrain**:
  1. Generate eroded 16-bit heightmaps and slope/flow biome masks via **Material Maker CLI (`.ptex` `Erosion` node)**, **Blender Geometry Nodes**, or **Python `NumPy`** (skipping GUI-only `TerraForge3D` and non-commercial Gaea/World Machine).
  2. Build base voxel ground in Roblox `Terrain` via **chunked `Terrain:WriteVoxels()` in `execute_luau`** for fast autonomous rebuilds, with a 10-second human Studio Terrain Editor Import escape hatch for huge 4K landscapes + RGB colormaps.
  3. Dress steep slopes, cliffs, caves, and overhangs with **Blender `.glb` cliff/boulder/foliage Modular Kits** snapped via `Workspace:Raycast()` plus custom `MaterialVariant` terrain textures.

### 3. PBR Materials & Hybrid Asset Ingestion
- **Material Toolchain**: Standardize on **AmbientCG + Poly Haven (CC0 REST APIs) + Material Maker (MIT, installed in core Day-0 Toolchain for headless `.ptex` procedural PBR, VFX maps, and eroded heightmaps) + Python `Pillow`/`NumPy`** normalizer (`512²` medium props/terrain, `1024²` shared architecture, verified OpenGL `+Y` normals) feeding **5–8 shared `MaterialVariant`s** (~80% of map geometry for low mobile VRAM) plus **`SurfaceAppearance` (including `EmissiveMaskContent`)** for hero props/trim sheets (with Studio `generate_material` as quick fallback).
- **Hybrid upload & ownership**:
  - **2D UI, SVGs, PBR maps & Audio → Asphalt v2.0.2** (`rokit add jacktabscode/asphalt`, creator-wide free `ASPHALT_API_KEY`, separate `[inputs.pbr]` with `bleed = false`, `asphalt sync studio` for zero-upload iteration → `asphalt sync cloud` for lockfile + Luau codegen).
  - **3D Meshes (`.glb`/`.fbx`) → Studio MCP `open_cloud_invoke` + `rbx-import-asset`** (approved `assets/exports/` Upload Folder → `insert_asset` → **Asset Sanitizer**).
  - **Ownership**: Default to **personal `userId`** (automatic permissions in personal Private Experiences), with one-line `groupId` override in `asphalt.toml`.

### 4. Verification Spike Timing & Domain Model
- **No mid-map spike ticket**: Keep Wayfinder strictly planning-only; execute the live Windows 11 end-to-end smoke test (headless Blender `.glb` `1 unit = 1 stud` + embedded PBR → `open_cloud_invoke` → `insert_asset` + **Asset Sanitizer** + Material Maker OpenGL normal output + Asphalt `bleed = false` PBR upload, with `.fbx`/Studio 3D Importer fallback) in **Phase 1 of the Setup Plan** right after tool installation.
- **Domain artifacts recorded**: Added **Modular Kit**, **Layout Spec**, and **Asset Sanitizer** to [GLOSSARY.md](../../../GLOSSARY.md); created [ADR 0001](../../../docs/adr/0001-day0-private-experience-and-layout-specs.md) and [ADR 0002](../../../docs/adr/0002-hybrid-asset-ingestion-and-collision-proxies.md).
