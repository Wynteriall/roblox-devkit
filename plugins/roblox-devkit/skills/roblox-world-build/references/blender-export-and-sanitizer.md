# Blender Export Specs & Post-Import Asset Sanitizer

## 1. Headless Blender `.glb` Export (Primary Modular Kit Format)

- **Units & orientation**: Set `scene.unit_settings.system = 'NONE'` so `1 Blender unit = 1 stud`. Apply rotation and scale (`bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)`).
- **Pivots**: Snap origins to a clean 4-stud or 8-stud grid (bottom-center `(0, 0, 0)` or corner) before export.
- **Materials & topology**: Enforce **1 material slot per mesh object** (split multi-material assemblies into named child mesh objects), watertight geometry (`SOLIDIFY` on thin panels, `recalc_face_normals`), and wire `Principled BSDF` (`Base Color`, `Metallic`, `Roughness`, `Image Texture -> Normal Map -> Normal`).
- **Triangle budget**: Hard Roblox cap is `20,000` tris per `MeshPart`. Budget `500–4,000` tris for modular architectural pieces and `<= 10,000` tris for hero meshes.
- **Export call**:
  ```python
  bpy.ops.export_scene.gltf(
      filepath=out_path,
      export_format='GLB',
      export_yup=True,
      export_apply=True,
  )
  ```
- **Blender 4.5 headless stderr note**: Enabled `rokoko_studio_live_blender` prints harmless startup stderr (`Error: LZ4 module didn't load`, `ModuleNotFoundError: No module named 'boto3'`) in headless mode; judge success by `exit code 0` and exported file presence.

## 2. Blender `.fbx` Export (Rigs / Versioned Asset Updates)

Verified empirically in Phase 1 Spike 3 (Blender Front `-Y` aligns to Roblox Forward `-Z` at exact stud scale):
- `axis_forward='-Z'`, `axis_up='Y'`
- `global_scale=0.01`, `apply_unit_scale=True`, `apply_scale_options='FBX_SCALE_ALL'`
- `bake_space_transform=False`
- `path_mode='COPY'`, `embed_textures=True`, `add_leaf_bones=False`

## 3. Collision Proxies (No `UCX_`/`_COL` Suffix in Roblox)

- Roblox Studio Importer has **no** `UCX_` or `_COL` collision suffix (`_Geo` is avatar visual geometry only).
- **Architectural prefab standard**: Set detailed decorative `MeshPart`s to `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `CastShadow = false` (for small decor), `CollisionFidelity = Enum.CollisionFidelity.Box`, and `RenderFidelity = Enum.RenderFidelity.Automatic` (or `Performance`), then bundle invisible `Part` (`Transparency = 1`) box colliders inside the prefab `Model`.
- Reserve `Enum.CollisionFidelity.PreciseConvexDecomposition` strictly for simple walkable arches or doorframes.

## 4. Mandatory Post-Import Asset Sanitizer Checklist

Open Cloud `POST /assets/v1/assets` exposes zero 3D Importer flags (`Anchored = false`, `CollisionFidelity = Default`, and a `PackageLink` child arrive on import). Immediately after `insert_asset`, run `execute_luau` to:
1. Destroy any `Script`, `LocalScript`, `ModuleScript`, and `PackageLink` (inspect any external model first for `require(<id>)`, `getfenv`, `loadstring`).
2. Set `Anchored = true` on all static kit `BasePart`s.
3. Verify bounding-box dimensions (`Model:GetBoundingBox()`) match target stud grid and check `DoubleSided` is `false` unless foliage/cloth.
4. Apply invisible `Part` collision proxies and canonical `MaterialVariant`s before parenting into `ReplicatedStorage.Kit`.
