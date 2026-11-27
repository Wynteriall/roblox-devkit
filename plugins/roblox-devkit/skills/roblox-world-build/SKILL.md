---
name: roblox-world-build
description: End-to-end $0 3D asset, PBR material, terrain, and map assembly workflow. Use when authoring headless Blender Modular Kits (.glb/.fbx), using roblox-devkit_blender for look-dev, syncing 2D/PBR/audio via Asphalt, uploading 3D models via open_cloud_invoke, running the post-import Asset Sanitizer, or building levels from Git Layout Specs.
---

# Roblox World Build

Build modular 3D environments, PBR surfaces, and terrain at **$0** with deterministic disk scripts and clean Studio assembly.

## 1. Choose the Right 3D & Texture Path

1. **Modular Kits (default)**: Author headless Blender scripts (`blender --background --factory-startup --python <script>.py`) exporting `.glb` at `1 unit = 1 stud` (`Y-up`, bottom-center or corner grid pivots, single material slot per mesh object, `<= 20,000` tris hard cap). Render a multi-angle PNG contact sheet and inspect it via `read_file` before uploading.
2. **Interactive look-dev / CC0 browsing**: Use `roblox-devkit_blender` (`localhost:9876`) strictly one call at a time. Paid third-party Blender AI tools (`generate_3d`, `generate_gaussian_world`, Hyper3D, Meshy, Tripo, Sketchfab paid) are banned.
3. **One-off organic props only**: Use Studio `generate_mesh` + `generate_texture` for non-grid-snapped clutter, and `generate_material` for rapid secondary surfaces. Use **Layout Specs** + Modular Kits for core architecture.

Consult [blender-export-and-sanitizer.md](./references/blender-export-and-sanitizer.md) for exact `.glb`/`.fbx` flags and collision proxy rules.

## 2. Ingest Assets ($0 Split Pipeline)

1. **2D UI, PBR maps, VFX flipbooks, Audio, `.rbxm` Animations**: Sync locally via `asphalt sync studio` in dev, or `asphalt sync cloud` with explicit user approval for persistent IDs. See [pbr-asphalt-and-layout-specs.md](./references/pbr-asphalt-and-layout-specs.md) for `bleed` rules and Material Maker 1.8 Windows CLI paths.
2. **3D `.glb`/`.fbx` Meshes**: Place exports inside the Studio-approved `assets/exports/` folder, upload via `open_cloud_invoke` (`POST /assets/v1/assets`, `assetType: "Model"` — requires Day-0 Private Experience + user approval), poll `GET /assets/v1/operations/{operationId}`, and call `insert_asset`. Never upload `.mp4`/`.mov` videos.

## 3. Mandatory Post-Import Asset Sanitizer

Run an `Edit`-mode `execute_luau` **Asset Sanitizer** pass immediately after every `insert_asset` or Creator Store import before storing prefabs in `ReplicatedStorage.Kit` or `Workspace`:
- Strip all `Script`, `LocalScript`, `ModuleScript` (`require(<id>)`/`getfenv`/`loadstring`), and `PackageLink` instances.
- Set `Anchored = true` and verify bounding-box stud scale and triangle limits.
- Set detailed architectural `MeshPart`s to `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `CollisionFidelity = Enum.CollisionFidelity.Box`, and attach invisible `Part` box collision proxies inside the prefab `Model`.

## 4. Assemble Maps From Git Layout Specs

1. Validate room-graph / placement **Layout Specs** offline in Lune when possible, then rebuild named `Workspace` folders idempotently via `Edit` `execute_luau` wrapped in `ChangeHistoryService:TryBeginRecording` / `FinishRecording`.
2. Reuse 5–15 shared `MaterialVariant`s under `MaterialService` (`0` duplicates) and import each prop once before duplicating instances so Roblox drawcall instancing stays intact.
3. Sculpt 3-layer outdoor ground via chunked `Terrain:WriteVoxels()` (`<= 4,194,304` voxels/call) or `FillBlock`/`FillBall`.

## Studio `rbx-*` Skill Delegation

For Studio-native procedures, load via `get_roblox_skill`:
- `rbx-import-asset` (3D importer conventions & asset tree inspection)
- `rbx-scene-analysis` (Studio scene structure & spatial queries)
- `rbx-open-cloud-usage` (Open Cloud endpoint & asset upload details)
- `rbx-permissions` (Studio Assistant MCP Permissions & Upload Folder setup)
