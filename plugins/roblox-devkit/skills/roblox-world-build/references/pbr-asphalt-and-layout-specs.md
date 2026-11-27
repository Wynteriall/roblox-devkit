# PBR Surfaces, Material Maker, Asphalt & Layout Specs

## 1. CC0 PBR Sources & Roblox Map Rules

- **Free CC0 sources**: AmbientCG REST API (`NormalGL` OpenGL `+Y` maps) and Poly Haven REST API (`nor_gl` OpenGL `+Y` maps).
- **Resolution budgets**: `256x256` (small props <= 5 studs), `512x512` (medium props <= 10 studs & Terrain), `1024x1024` (hero assets & shared `MaterialVariant`s).
- **Metalness workflow**:
  - `ColorMap`: 24-bit RGB
  - `NormalMap`: 24-bit RGB **OpenGL Tangent Space `+Y`** (DirectX `-Y` maps invert relief; flip green channel `G = 255 - G` if converting)
  - `RoughnessMap`, `MetalnessMap`, `EmissiveMask`: 8-bit single-channel grayscale PNGs
- **`MaterialVariant` vs. `SurfaceAppearance`**: Use 5–15 shared `MaterialVariant`s under `MaterialService` for ~80% of map geometry (`Part`, `MeshPart`, `Terrain`); reserve `SurfaceAppearance` (including `EmissiveMaskContent`) for UV-mapped hero props and trim sheets.

## 2. Material Maker 1.8 Windows 11 CLI Gotchas

- **Mandatory forward-slash paths**: Windows backslash `-o` paths crash `material_maker.exe` with `0xC0000005`. Always pass forward-slash paths (e.g., `C:/path/to/out`).
- **Normal polarity & `.exr` maps**: `--target Blender` emits true OpenGL `+Y` PNG normals (`Normal`) plus `.exr` Roughness/Metalness/Occlusion/Displace files. Convert `.exr` channels to 8-bit grayscale PNGs and resize to `512x512` or `1024x1024` before syncing via Asphalt.

## 3. Asphalt `2.0.2` Sync Rules

- `[inputs.pbr]`: `bleed = false` (prevents tiling seam artifacts on opaque PBR textures).
- `[inputs.ui]` / `[inputs.vfx]`: `bleed = true` (prevents dark halo fringes on alpha edges; note Roblox Particle flipbooks use `Enum.ParticleFlipbookLayout.Grid4x4` and `Enum.ParticleFlipbookMode.OneShot`).
- `[inputs.audio]`: Mono `.ogg` Voronoi/Vorbis **Audio Sprites** (`48000 Hz`, `loudnorm`, `0.25s` silence gaps played via `AudioPlayer.PlaybackRegion`).
- `[inputs.animations]`: `.rbxm` `KeyframeSequence` assets upload via `asphalt sync cloud` (`asphalt sync studio` skips Models/Animations — use `AnimationClipProvider:RegisterAnimationClip` for zero-upload local Studio preview).
- Use `asphalt sync studio` during local iteration; ask the user before running `asphalt sync cloud`.

## 4. Layout Specs & Chunked Terrain

- Store room graphs, tilemaps, and prefab placement tables in Git (`Layout Specs`), never raw 2,000-line primitive `Part` walls.
- Rebuild into named `Workspace` folders (`Workspace.Map`, `Workspace.Props`) idempotently via `Model:PivotTo()` and `Workspace:Raycast()`.
- `HeightmapImporterService` is Studio-GUI-only (not scriptable from `execute_luau`). Automate terrain via chunked `Terrain:WriteVoxels()` (`<= 4,194,304` voxels per call) or `FillBlock`/`FillBall`/`FillWedge`.
