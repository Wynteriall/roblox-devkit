# Research 02: \$0 Open-Source Map Building, Blender Automation & 3D Asset Pipelines for Roblox

> **Scope**: Strictly \$0 (open-source / free commercial-use) local Toolchain, Connectors, and Roblox Studio workflows enabling Antigravity to autonomously build atmospheric, non-blocky 3D environments and modular architecture kits on Windows 11 within a **1-Week MVP**.
>
> **Verification Standard**: Every technical limit, API constraint, and software capability below was verified directly against official first-party documentation (`Roblox/creator-docs` Markdown/YAML specs, `docs.blender.org`, `lune-org.github.io`, `docs.ambientcg.com`, `api.polyhaven.com`, `rodzill4.github.io/material-maker`), upstream GitHub repositories, local Roblox Studio MCP tool schemas, and empirical execution on local `lune 0.11.1`.

---

## Executive Recommendation: The Recommended \$0 Architecture

Replace hand-coded primitive `Part`-bashing (like the current 2,038-line `build_visual_prototype.luau` baseline) with a **4-layer hybrid Toolchain + Connector pipeline**:

1. **Deterministic Modular Kit Authoring — Headless Blender CLI (`blender --background --python`)**: Author version-controlled `bpy` + Geometry Nodes scripts in-repo to generate 10–25 reusable architectural kit pieces (walls, arches, ribbed frames, pillars, pipes, grates, doorways) + hero props, automatically UV-unwrap, decimate under Roblox triangle limits, bake curvature/AO/PBR maps, render multi-angle contact sheets for agent visual inspection, and export **`.glb` (glTF 2.0 binary)** at exact `1 Blender unit = 1 stud` scale. Add **`ahujasid/mcp-for-blender`** (with `DISABLE_TELEMETRY=true`) only as an optional interactive Connector for complex look-dev or live Poly Haven browsing.
2. **PBR Surface Library — Curated CC0 (AmbientCG + Poly Haven) + Python Pillow/NumPy + Material Maker CLI**: Fetch CC0 1.0 PBR sets programmatically via the AmbientCG and Poly Haven REST APIs, batch-normalize resolution (512²–1024²) and OpenGL `+Y` normals in Python, and upload via **Asphalt** (`rokit add jacktabscode/asphalt`) or Studio MCP `open_cloud_invoke` (`assetType: "Image"`). Cover ~80% of level surfaces with 5–8 shared `MaterialVariant` instances to keep mobile VRAM low; reserve `SurfaceAppearance` (including `EmissiveMaskContent`) for hero props and trim sheets.
3. **Automated Asset Ingestion — Studio MCP `open_cloud_invoke` + Post-Import Luau Sanitizer**: Upload pre-scaled `.glb` models directly to Roblox Open Cloud (`POST /assets/v1/assets`, `assetType: "Model"`), poll the operation, insert via Studio MCP `insert_asset`, and immediately run an `execute_luau` sanitizer to enforce `Anchored = true`, `CollisionFidelity`, `RenderFidelity`, and invisible `Part` proxy colliders (compensating for Open Cloud's lack of import settings). Use **Roblox Cube 3D (`generate_mesh` / `generate_texture`)** for quick one-off organic clutter/hero props where exact grid snapping is unnecessary.
4. **Level Assembly & Outdoor Terrain — Studio MCP `execute_luau` + Data-Driven Room Graphs**: Assemble levels in live Studio via compact Luau builders driven by agent-authored JSON/Luau tilemaps (using `Model:PivotTo()`, raycast surface snapping, and `Terrain:WriteVoxels()` chunked from Python/Blender heightmaps). Use **Lune (`@lune/roblox`)** strictly for fast offline unit testing, room-graph validation, and `.rbxm`/`.rbxl` inspection—not 3D assembly or voxel sculpting.

---

## 0. Current Baseline Inspection (`roblox-game`)

Inspecting the existing world builders in `C:\Users\Ivan\Projects\roblox-game\scripts\world\` (`build_dark_test_area.luau`, 255 lines; `build_visual_prototype.luau`, 2,038 lines) and `src/shared/FacilityBuildUtil.luau` (629 lines) reveals what works well and what hits a wall:

- **What to carry into the Starter Kit**: Idempotent rebuilds wrapped in `ChangeHistoryService:TryBeginRecording`, `MaterialService` `MaterialVariant` deduplication with canonical `StudsPerTile`, `Lighting.PrioritizeLightingQuality = true` / `Future` + `Atmosphere` + `BloomEffect` + `ColorCorrectionEffect`, and `FacilityBuildUtil`'s Hero/Fill/Accent lighting + `PartRole` (`Structural` / `Decor` / `Interactable`) collision/query hygiene.
- **Why pure `Part`-bashing breaks 1-Week MVP velocity & visual polish**: Hand-positioning primitive blocks for a single 80×80 atrium and 40-stud ribbed corridor took **2,038 lines of Luau**, yet still cannot produce chamfered silhouettes, organic wear, curved arches, clean UV trim sheets, or non-blocky hero props.
- **Current local Windows 11 Toolchain audit**: `python` (3.11), `uv`/`uvx`, `lune` (0.11.1), `rokit`, and `rojo` are installed. **`blender`** and **`asphalt`** are not yet installed (both are \$0 and installable via `winget install BlenderFoundation.Blender` and `rokit add jacktabscode/asphalt`).

---

## 1. Blender: MCP Connectors vs. Headless `bpy` & Roblox Export/Import Pipeline

### 1.1 Open-Source Blender MCP Connectors vs. Headless CLI (`bpy`)

| Option | Repo / Primary Source | License & Traction | Execution Model | Agent Fit for 1-Week MVP |
|---|---|---|---|---|
| **Headless Blender CLI (`blender -b -P`)** | [Blender CLI Manual](https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html) / [Blender Python API](https://docs.blender.org/api/current/bpy.ops.export_scene.html) | GPL-3.0 (official Blender binary) | Subprocess (`--background --factory-startup --python`) | **PRIMARY (Recommended).** 100% deterministic, git-versioned, zero GUI, zero socket hangs, parallelizable, exports `.glb` + EEVEE/Cycles contact-sheet PNGs. |
| **`ahujasid/mcp-for-blender`** *(formerly `blender-mcp`)* | [GitHub Repo](https://github.com/ahujasid/mcp-for-blender) | MIT, 35,869 stars (active Nov 2026) | Live Blender GUI addon + local TCP socket (`localhost:9876`) + `uvx mcp-for-blender` | **SECONDARY (Optional Connector).** Official Antigravity config in README; strong `look` multi-angle viewport tool + CC0 Poly Haven browser; requires open GUI and single client. |
| **`sandraschi/blender-mcp`** | [GitHub Repo](https://github.com/sandraschi/blender-mcp) | MIT, 67 stars (active Nov 2026) | FastMCP 3.2 spawning `blender --background` by default + optional live addon | **SKIP.** Requires Python 3.13+ (machine has 3.11), small community, and 41 portmanteau tools (~150 ops) add schema bloat compared to writing clean `bpy` scripts directly. |
| **`naab007/blender_mcp`** / **`bpype/blender_mcp`** | [naab007](https://github.com/naab007/blender_mcp) / [bpype](https://github.com/bpype/blender_mcp) | MIT (5 stars) / GPL-3.0 (1 star) | Live GUI socket / minimal `bpy` wrapper | **REJECT.** Negligible adoption and maintenance risk compared to `ahujasid/mcp-for-blender` or raw `bpy`. |
| **Blender MCP Pro (`abyo.net`)** | Commercial product | Proprietary / Paid | Live GUI socket | **REJECT.** Violates strict \$0 constraint. |

#### Deep Dive: `ahujasid/mcp-for-blender` (Verified Primary Details)
- **Install & Antigravity Config**: Supports Blender 3.0+, Python 3.10+, and `uv`. Quickstart command `uvx mcp-for-blender setup` explicitly detects Antigravity and writes the MCP server config (`command: "uvx"`, `args: ["mcp-for-blender"]`, `env: { "BLENDER_HOST": "localhost", "BLENDER_PORT": "9876", "DISABLE_TELEMETRY": "true" }`) and installs `blender_mcp.py` into Blender's addons directory (`uvx mcp-for-blender install-addon`). Source: [ahujasid/mcp-for-blender README](https://github.com/ahujasid/mcp-for-blender/blob/main/README.md).
- **Capabilities (9 tools)**: `execute_blender_code`, `look` (`viewport`, `camera`, `angles` auto-framed multi-view sheet, `frames` strip in `solid`/`material`/`rendered`/`wireframe`/`xray`), `get_scene_info`, `search_assets`/`import_asset` (Poly Haven CC0, Sketchfab, Poly Pizza), `get_addon_status`, `disable_telemetry`, plus paid/keyed AI generators (`generate_3d` for Meshy/Tripo/Rodin/Hunyuan3D and `generate_gaussian_world` for World Labs on Blender 5.3+ — **ignore paid providers**).
- **Operational Caveats**:
  1. **Security**: `execute_blender_code` runs unsandboxed `exec()` over an unauthenticated TCP socket—bind strictly to `localhost`.
  2. **Telemetry**: Anonymous usage telemetry exists unless `DISABLE_TELEMETRY=true` is set in the MCP environment (content collection is opt-in off by default).
  3. **GUI & Main-Thread Freeze**: Requires Blender GUI open; Poly Haven downloads block Blender's main thread; only one MCP client may connect at a time or socket collisions occur.

#### Why Headless `bpy` Wins for Modular Kit Generation
For a 1-Week MVP, an agent running `blender --background --factory-startup --python assets/blender/build_corridor_kit.py` gets:
- **Reproducible geometry** via `bmesh`, modifiers (`BEVEL`, `WEIGHTED_NORMAL`, `SOLIDIFY`, `DECIMATE`, `SUBSURF`), and **Geometry Nodes** (parametric pipes, arches, stairs, cabling, foliage).
- **Automated UV + Polycount Gate**: Run `bpy.ops.uv.smart_project()` (or triplanar/box UV projection scaled to consistent texel density, e.g., 1 UV tile = 8 studs), enforce `len(mesh.loop_triangles) <= 20000` (target 500–4,000 tris for modular pieces) via `DECIMATE` modifier if needed, and verify manifold/watertight geometry in Python before export.
- **Automated PBR Baking**: Cycles CPU/GPU baking via [`bpy.ops.object.bake`](https://docs.blender.org/api/current/bpy.ops.object.html) (`DIFFUSE` with color pass only, `ROUGHNESS`, `NORMAL` with `normal_space='TANGENT'`, `normal_r='POS_X'`, `normal_g='POS_Y'`, `normal_b='POS_Z'` for OpenGL, and `EMIT` for metallic/emissive masks).
- **Automated Multi-Angle Visual Verification**: Render a 4-angle orthographic/perspective turntable sheet to `.png` inside the same headless script and inspect it directly via `read_file`—eliminating the need to keep Blender's GUI open!

---

### 1.2 Roblox 3D Mesh Specifications, Export Settings & Collision Rules

All limits below are verified directly from [Roblox General Specifications](https://create.roblox.com/docs/art/modeling/specifications), [Blender Guide](https://create.roblox.com/docs/art/blender), [Export Requirements](https://create.roblox.com/docs/art/modeling/export-requirements), [Assign Textures](https://create.roblox.com/docs/art/modeling/assign-textures), [Meshes](https://create.roblox.com/docs/parts/meshes), and [Importer](https://create.roblox.com/docs/studio/importer):

| Requirement | Exact Roblox Specification | Agent Automation Rule (`bpy`) |
|---|---|---|
| **Triangle Limit** | Hard max **20,000 triangles per individual `MeshPart`** (`specifications.md`). (Avatar items have tighter component caps.) | Assert `tri_count <= 20000` in export script; budget 500–4,000 tris per modular wall/prop and ≤10,000 for hero meshes. |
| **Topology** | Watertight (no exposed holes/backfaces), non-zero thickness/volume, quads preferred (`specifications.md`). | Apply `SOLIDIFY` on thin panels; run `bmesh.ops.recalc_face_normals`; disable `DoubleSided` unless foliage/cloth. |
| **Material Slots** | **Single material per mesh object** (`texture-specifications.md`). | Split multi-material assemblies into separate named child mesh objects inside one `.glb`/`.fbx` scene hierarchy. |
| **Units & Scale** | Blender defaults to meters/Z-up; Roblox Importer defaults `Scale Unit = Studs` and Y-up (`art/blender.md`, `studio/importer.md`). | Set `scene.unit_settings.system = 'NONE'` so `1 Blender unit = 1 stud`, apply transforms (`rotation=True, scale=True`). |
| **Format Choice (`.glb` vs `.fbx`)** | Official docs explicitly note **glTF (`.gltf`/`.glb`) does not require FBX's `0.01` / `FBX Unit Scale` scaling workarounds** (`art/blender.md#adjust-scale-fbx`). | **Default to `.glb`** (`bpy.ops.export_scene.gltf(export_format='GLB', export_yup=True, export_apply=True)`). Use `.fbx` (`apply_scale_options='FBX_SCALE_UNITS', path_mode='COPY', embed_textures=True, add_leaf_bones=False, bake_anim=False`) only for skinned rigs or Open Cloud `Update Asset` versioning. |
| **Pivots** | Studio Importer enables `Use Imported Pivot` per child and `Set Pivot to Scene Origin` on the root `Model` (`studio/importer.md`). | Place modular piece origins on a clean 4-stud or 8-stud snap grid (e.g., bottom-center `(0,0,0)` or corner) before export. |
| **PBR Node Wiring** | Wire `Principled BSDF`: `Base Color` (albedo), `Metallic`, `Roughness`, and `Image Texture -> Normal Map -> Normal` (`assign-textures.md`). | Wire identically in `bpy` shader nodes so `.glb`/`.fbx` auto-creates `SurfaceAppearance` on import. |
| **Special Suffixes & Custom Collision Hulls** | **NO `UCX_`/`_COL` custom collision suffix exists in Roblox.** Official Importer suffixes are ONLY `_Att` (`Attachment`), `_OuterCage` (`WrapTarget`), `_InnerCage`+`_OuterCage` (`WrapLayer`), and `_Geo` (Avatar visible geometry, NOT collision) (`parts/meshes.md`). | Do **not** rely on `_UCX`/`_Geo` for collisions. Use `CollisionFidelity` (`Box`, `Hull`, `Default`, `PreciseConvexDecomposition`, `Tunable`) set at edit time (non-scriptable at runtime). **Best practice for architecture kits**: set detailed `MeshPart`s to `CanCollide = false, CanQuery = false, CanTouch = false, CollisionFidelity = Box` and bundle invisible `Part` box colliders inside the prefab `Model`; use `PreciseConvexDecomposition` only on simple arches/doorframes. |

---

### 1.3 Automated Studio Import Options (Zero-GUI vs. Hybrid)

| Pipeline | Primary Source | Fully Headless / Zero GUI? | Critical Capabilities & Caveats |
|---|---|---|---|
| **1. Studio MCP `open_cloud_invoke` -> `insert_asset` -> `execute_luau` Sanitizer** | [Open Cloud Assets Usage Guide](https://create.roblox.com/docs/cloud/guides/usage-assets) & local `Roblox_Studio/open_cloud_invoke.json` | **Yes** (after 1-time Studio MCP folder + scope approval) | `POST /assets/v1/assets` accepts `assetType: "Model"` with `.glb` (`model/gltf-binary`), `.gltf` (`model/gltf+json`), `.fbx` (`model/fbx`), or `.rbxm`/`.rbxmx` up to **20 MB**. Poll `GET /assets/v1/operations/{operationId}`, then call `insert_asset`. **Caveats**: (1) Open Cloud exposes **no 3D Importer settings** (`Anchored`, `CollisionFidelity`, `Merge Meshes`, `Scale Unit`, `DoubleSided`); (2) Models upload as Packages and pass automated moderation. **Mitigation**: Pre-bake exact stud scale/Y-up/pivots in Blender `.glb`, then run an `execute_luau` post-import sanitizer immediately after `insert_asset`. |
| **2. Asphalt CLI (`jackTabsCode/asphalt`)** | [Asphalt GitHub README](https://github.com/jackTabsCode/asphalt) | **Yes** (requires Open Cloud API key; `rokit add jacktabscode/asphalt`) | **Best-in-class for 2D PBR textures (`.png`, `.jpg`, `.tga`, SVG->PNG, alpha-bleed) and audio**, producing lockfiles (`asphalt.lock.toml`) + typed Luau asset manifests. **Caveat verbatim from Asphalt's README**: *"Roblox does not offer control over the import settings through the web API. As such, [uploading `.fbx`/`.gltf`/`.glb`] is not a route most should take."* Use Asphalt for textures/audio, NOT raw 3D models. |
| **3. Studio 3D Importer (Manual GUI)** | [Studio Importer Docs](https://create.roblox.com/docs/studio/importer) | **No** (manual GUI) | Only way to preview geometry warnings/errors, disable `Upload to Roblox` for local-only throwaway tests, or configure `Rig Type` / `Import Only As Model` / `Merge Meshes` interactively. Reserve for human sign-off or skinned characters. |

---

## 2. Modular & Procedural Map Assembly in Roblox (4-Way Comparison)

| Approach | Primary Source | Where It Excels | Where It Breaks Down | Verdict for 1-Week MVP |
|---|---|---|---|---|
| **(a) Studio MCP `execute_luau` Modular Kitbashing** | Live Studio Engine + `Roblox_Studio/execute_luau.json` | Full engine parity: `Model:PivotTo()`, `Workspace:Raycast()` surface snapping, `GetBoundingBox()`, `ChangeHistoryService` undo, `MaterialService`, `MeshPart` hydration, live `screen_capture` visual checks. | Pure primitive `Part` scripting becomes huge & blocky (see 2,038-line `build_visual_prototype.luau`). | **PRIMARY ASSEMBLER.** Pair compact data-driven Luau layout scripts with 10–25 Blender `.glb` modular prefabs stored in `ReplicatedStorage.Kit`. |
| **(b) Lune (`@lune/roblox`) Offline `.rbxl`/`.rbxm` Builder** | [Lune Roblox API Docs](https://lune-org.github.io/docs/api-reference/roblox) & empirical test on local `lune 0.11.1` | Sub-second offline Luau execution: `deserializePlace`/`serializePlace`, `deserializeModel`/`serializeModel`, property/budget linting, room-graph validation, unit testing pure modules (`FacilityBuildUtil`, `PerfBudget`), batch inspecting/repacking `.rbxm` files. | **Empirically verified gaps on `lune 0.11.1`**: `Model:PivotTo()` throws `"PivotTo is not a valid member of Model"`; `Terrain:WriteVoxels()` & `Terrain:FillBlock()` throw `"not a valid member of Terrain"`; no raycasting, no CSG, no collision convex-hull baking (`PhysicalConfigData`); [Open Cloud docs](https://create.roblox.com/docs/cloud/guides/usage-assets) warn `.rbxm`/`.rbxmx` edited outside Studio may fail upload. | **SUPPORT TOOLCHAIN ONLY.** Use for offline layout validation, unit tests, and `.rbxl` audits—not 3D placement or terrain sculpting. |
| **(c) Roblox `Terrain` Voxel APIs + Heightmaps** | [Environmental Terrain](https://create.roblox.com/docs/parts/terrain), [Terrain Class Ref](https://create.roblox.com/docs/reference/engine/classes/Terrain), [`HeightmapImporterService.yaml`](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/HeightmapImporterService.yaml) | Outdoor organic environments (hills, cliffs, shorelines, caves, water, biome blending) + custom `MaterialVariant` terrain textures + raycast-snapped Blender foliage/rocks. | **4×4×4 stud voxel grid** cannot represent crisp architecture or sub-4-stud detail; `WriteVoxels()` caps at **4,194,304 voxels/call** (must chunk); **`HeightmapImporterService` is Studio-only elevated security** (`methods: []` publicly—cannot be called from `execute_luau` or scripts). | **PRIMARY FOR OUTDOORS.** Automate via Python/Blender heightmap -> chunked `Terrain:WriteVoxels()` / `FillBlock()` in `execute_luau`, or 10-second human Terrain Editor Import (up to 4096×4096 px, 1 px = 4 studs) with exact Roblox RGB colormap. |
| **(d) Studio Built-in AI Generators (`generate_mesh`, `generate_scene`, `generate_procedural_model`, `generate_material`, `generate_texture`, `segment_mesh`)** | Local Studio MCP schemas, [Material Generator](https://create.roblox.com/docs/studio/material-generator), [GenerationService](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/GenerationService.yaml), [Roblox/cube](https://github.com/Roblox/cube) | **\$0 inside Studio, zero upload step.** `generate_mesh` (Cube 3D / CubePart) supports `async: true`, `maxTriangles: 12..20000`, and up to 8 named segmented parts—great for one-off organic props/clutter. `generate_texture` re-skins meshes in place (`Fast`/`Quality` + `hintImage`). `generate_material` outputs tileable 512² `MaterialVariant`s fast. | `generate_mesh` lacks exact stud-grid seam alignment, consistent UV texel density, and clean quad topology needed for modular wall/floor kits; subject to rate limits & moderation rejections. `generate_procedural_model` still outputs blocky primitives (max 8 parts; rolling 50/24h quota). `generate_scene` ignores gameplay sightlines, collision budgets, and `FacilityBuildUtil` light/culling tags. | **TARGETED ACCELERATOR.** Use `generate_mesh` + `generate_texture` for one-off organic/hero dressing props; use `generate_material` for rapid secondary surfaces; **never** use `generate_scene` or `generate_procedural_model` for core modular architecture. |

---

## 3. Free \$0 CC0 PBR Textures, Procedural Material Tools & Roblox Limits

### 3.1 Programmatic \$0 CC0 Sources & Local Procedural Generators

| Source / Tool | Primary Docs / Repo | License & Cost | Agent Automation Workflow | Best Role |
|---|---|---|---|---|
| **AmbientCG** | [API Docs](https://docs.ambientcg.com/api/) · [License](https://docs.ambientcg.com/license/) | **CC0 1.0 Public Domain** (\$0, commercial OK, no attribution required) | Open REST API (`v2 /full_json`, `v3 /assets`, no API key required; pass custom `User-Agent`). Ships 1K–4K ZIPs containing **both `NormalGL` (OpenGL) and `NormalDX`**. Note: solo-operated site—cache downloads locally in a Devkit asset cache. | Primary library for industrial/architectural tileable PBR materials (concrete, rusted metal, grates, brick, asphalt, rock). |
| **Poly Haven** | [OpenAPI Swagger](https://api.polyhaven.com/api-docs/swagger.json) · [License](https://polyhaven.com/license) | **CC0 1.0 Public Domain** (\$0, commercial OK, no attribution required) | Free unauthenticated REST API (`/assets`, `/files/{id}`, `/v2/search`) + direct integration in `ahujasid/mcp-for-blender`. Ships `nor_gl` OpenGL normals, PBR textures, HDRIs, and **CC0 3D models** (rocks, props, foliage). | Curated hero PBR materials + ready-made CC0 3D props (decimated & re-exported to `.glb` in headless Blender). |
| **Material Maker** | [GitHub Repo](https://github.com/RodZill4/material-maker) (6,332 stars) · [CLI Docs](https://rodzill4.github.io/material-maker/doc/command_line.html) | **MIT** (\$0, Godot-based) | **Native headless batch CLI**: `material_maker --export-material --target Blender -o <out> *.ptex`. `.ptex` node graphs are plain JSON—agents can mutate seeds/wear/colors programmatically and headless-export PNG maps. | Procedural custom PBR graphs (stylized tiles, sci-fi panels, grunge overlays) when CC0 libraries lack a specific look. |
| **Blender Headless Procedural Nodes + Cycles Bake** | [Blender Bake API](https://docs.blender.org/api/current/bpy.ops.object.html) | **GPL-3.0** (\$0) | Pure Python `bpy` shader trees (Noise, Voronoi, Brick, AO, Pointiness) baked directly to `DIFFUSE`, `ROUGHNESS`, `NORMAL` (OpenGL tangent space), and `EMIT` (metallic/emissive). | Baked object-specific edge wear, ambient occlusion, and architectural trim sheets tied directly to Blender kit UVs. |
| **Python (`Pillow` + `NumPy`) Map Pipeline** | Already installed (`Python 3.11`) | Open-source (\$0) | Automated post-processing: resize to Roblox memory budgets (512²/1024²), auto-flip DirectX -> OpenGL normal green channel (`G = 255 - G`), convert roughness/metalness/emissive to 8-bit grayscale, generate hazard/signage decals, and feed straight into **Asphalt** (`asphalt sync`). | Mandatory glue layer ensuring every uploaded PBR map passes Roblox specs on the first try. |

### 3.2 Roblox `MaterialVariant` & `SurfaceAppearance` Technical Constraints

Verified from [Texture Specifications](https://create.roblox.com/docs/art/modeling/texture-specifications), [PBR Textures / SurfaceAppearance](https://create.roblox.com/docs/art/modeling/surface-appearance), [Materials](https://create.roblox.com/docs/parts/materials), [`MaterialVariant.yaml`](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/MaterialVariant.yaml), and [`SurfaceAppearance.yaml`](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/SurfaceAppearance.yaml):

- **Max Resolution & Mobile Memory Budget**: Engine supports up to **4096×4096 (4K)** and dynamically streams/downscales on low-memory devices, but VRAM scales quadratically with pixel count ($1024^2 = 4\times$ of $512^2$; $2048^2 = 16\times$). Official guidance:
  - Small props (≤5×5 studs): **256×256**
  - Medium props (10×10 studs) & Terrain materials: **512×512** (Roblox default Terrain uses 512² per 8×8 studs)
  - Large hero assets (20×20 studs) & shared architectural `MaterialVariant`s / trim sheets: **1024×1024** (Roblox default Parts use 1024² per 8×8 stud face).
  - **Hard cap for Open Cloud Image upload**: `< 8000×8000` px and `≤ 20 MB` (`.png`, `.jpeg`, `.bmp`, `.tga`); upload as `assetType: "Image"` (not `Decal`) so the returned asset ID binds directly to PBR properties ([usage-assets.md](https://create.roblox.com/docs/cloud/guides/usage-assets)).
- **5 PBR Maps (Metalness Workflow Only)**:
  1. `ColorMapContent` (24-bit RGB; optional alpha for `AlphaMode`: `Overlay`, `Transparency`, `TintMask`)
  2. `NormalMapContent` (24-bit RGB — **strictly OpenGL Tangent Space `+Y`**; DirectX `-Y` normal maps invert relief!)
  3. `RoughnessMapContent` (8-bit single-channel grayscale)
  4. `MetalnessMapContent` (8-bit single-channel grayscale)
  5. `EmissiveMaskContent` (8-bit single-channel grayscale) + `EmissiveTint` + `EmissiveStrength` — replaces crude all-or-nothing `Neon` parts with crisp glowing panels, consoles, runes, and trim!
- **`MaterialVariant` vs. `SurfaceAppearance` Usage Split**:
  - **`MaterialVariant`** (child of `MaterialService`): Works on `Part`, `MeshPart`, AND `Terrain`; supports `StudsPerTile`, `MaterialPattern` (`Regular` vs `Organic` anti-tiling), and `CustomPhysicalProperties`. `BaseMaterial` is `PluginSecurity` write (set in Studio/`execute_luau`). **Use for ~80% of map geometry** to share a small, low-VRAM palette across the whole experience.
  - **`SurfaceAppearance`** (child of `MeshPart` only): UV-mapped per mesh, overrides `MeshPart.TextureID`, supports `TexturePackContent`, `ResampleMode`, `Color`, and `EmissiveMaskContent`; **most properties are non-scriptable at runtime**. **Use for hero props, trim-sheeted architecture, and emissive assets.**

---

## 4. Other \$0 Open-Source 3D, Level & Terrain Tools (Adopt vs. Reject)

| Tool | Primary Source & License | Automation & Roblox Export Reality | Verdict |
|---|---|---|---|
| **Blender Geometry Nodes (Headless `bpy`)** | [Blender Manual](https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html) (GPL-3.0, \$0) | Fully scriptable \$0 replacement for Houdini procedural modeling (pipes, cables, arches, parametric buildings, terrain displacement -> heightmap bake) exporting `.glb` directly. | **ADOPT.** Core procedural asset engine. |
| **JSON / Luau Room-Graph & Tilemap Specs** *(optional [LDtk](https://github.com/deepnight/ldtk) MIT JSON)* | In-repo Luau/JSON schema | Agents generate/edit 2D/2.5D room grids directly, unit-test reachability & door clearance in Lune, and compile to `Model:PivotTo()` placement in Studio—zero GUI overhead. | **ADOPT.** Replaces external 2D/3D greybox GUIs for agent-first iteration. |
| **Python (`NumPy`) / Blender Heightmap -> Roblox `Terrain`** | [Terrain Docs](https://create.roblox.com/docs/parts/terrain) (\$0) | Generates multi-octave / hydraulic-erosion heightmaps + biome masks at up to 4096×4096 px with full commercial rights; imports via chunked `Terrain:WriteVoxels()` or 10-second Studio Import. | **ADOPT.** \$0 commercial replacement for Gaea / World Machine. |
| **CadQuery / build123d** | [CadQuery Repo](https://github.com/CadQuery/cadquery) (6,178 stars, Apache-2.0) · [Export Docs](https://cadquery.readthedocs.io/en/latest/importexport.html) | Pure Python CAD with native **glTF export**, great for exact mechanical flanges/gears. **However**, CAD BREP tessellation yields dense non-quad meshes with **no UV maps**, still requiring a Blender headless decimate + UV pass. | **DEFER (Niche Only).** Redundant for 1-Week MVPs when Blender `bpy` handles bevels/booleans + UVs + PBR in one pass. |
| **TrenchBroom (+ `ericw-tools`)** | [TrenchBroom Repo](https://github.com/TrenchBroom/TrenchBroom) (2,925 stars, GPL-3.0) | **No headless CLI `.obj`/`.glb` export.** Strictly an interactive GUI brush editor; `ericw-tools` (`qbsp`/`vis`/`light`) compiles `.map` -> Quake `.bsp`, not `.obj`/`.glb`. | **REJECT.** Breaks agent-first automation; requires manual GUI work. |
| **Blockbench** | [Blockbench Repo](https://github.com/JannisX11/blockbench) (6,250 stars, GPL-3.0) · [Wiki](https://www.blockbench.net/wiki/) | Interactive Electron GUI app with **no official out-of-the-box CLI exporter** (relies on third-party Node/MCP wrappers) and voxel/cuboid aesthetics unsuitable for atmospheric non-blocky maps. | **REJECT** (except dedicated voxel/blocky-pet genres). |
| **OpenSCAD** | [OpenSCAD Repo](https://github.com/openscad/openscad) (10,746 stars, GPL-2.0) | Has headless CLI, **but** exports only untextured `.stl`/`.off`/`.3mf`—no `.glb`/`.fbx`, no UVs, no PBR materials, messy CAD triangles. | **REJECT.** Strictly inferior to headless Blender `bpy`. |
| **Gaea 2 Community Edition** | [QuadSpinner Gaea](https://quadspinner.com/gaea) (Proprietary) | Free Community Edition is **strictly non-commercial / evaluation only** and caps exports at **1024×1024 (1K)**; commercial publishing & full automation require paid Indie/Pro/Enterprise licenses. | **REJECT.** Violates strict \$0 commercial constraint. |
| **World Machine Basic** | Proprietary | Free tier is strictly non-commercial and capped at 513×513 resolution. | **REJECT.** Violates \$0 commercial constraint. |

---

## 5. Recommended Day-0 Devkit Setup & End-to-End Map Workflow

1. **Install missing \$0 Toolchain binaries** (one-time Windows 11 setup):
   - Blender LTS (e.g., `winget install BlenderFoundation.Blender`) for headless `bpy` kit generation & Cycles PBR baking.
   - Asphalt (`rokit add jacktabscode/asphalt`) for automated 2D PBR texture & audio upload + Luau manifest codegen.
   - Optional: `ahujasid/mcp-for-blender` (`uvx mcp-for-blender setup` with `DISABLE_TELEMETRY=true`) for interactive hero-asset look-dev; Material Maker (`RodZill4/material-maker`) if bespoke procedural node materials are needed.
   - Configure Roblox Studio once: `Assistant Settings -> MCP Permissions` -> approve the project's `assets/export/` directory and grant Open Cloud `asset:read`, `asset:write` scopes.
2. **Build the Modular Architectural Kit (Day 1)**:
   - Write headless `assets/blender/build_kit.py` -> export `.glb` pieces (`1 unit = 1 stud`, Y-up, <4k tris, UV-unwrapped, clean grid pivots) + multi-angle contact sheet PNG for `read_file` verification.
   - Fetch 5–8 CC0 PBR sets from AmbientCG / Poly Haven -> run Python normal/resolution sanitizer (`1024²` or `512²`, OpenGL `+Y` verified) -> `asphalt sync` -> create shared `MaterialVariant`s in `MaterialService`.
   - Upload `.glb` kit pieces via `open_cloud_invoke` (`POST /assets/v1/assets`) -> `insert_asset` -> run `execute_luau` sanitizer (`Anchored = true`, `CollisionFidelity`, invisible `Part` box colliders, `MaterialVariant` binding) -> store prefabs in `ReplicatedStorage.Kit`.
3. **Assemble Level & Dress Props (Day 1–2)**:
   - Author a compact room-graph / tilemap JSON/Luau spec -> validate connectivity & budgets offline in **Lune** -> run Studio MCP `execute_luau` builder to snap kit prefabs via `Model:PivotTo()`, sculpt outdoor ground via chunked `Terrain:WriteVoxels()`, and place Hero/Fill/Accent lights.
   - Fill one-off organic clutter/hero props via Studio MCP `generate_mesh` (Cube 3D, `async: true`, `maxTriangles: 4000..10000`) + `generate_texture`, then verify silhouettes, sightlines, and lighting via Studio MCP `screen_capture`.
