# Decide the Lighting, VFX, and Audio/SFX stack

Type: grilling
Status: resolved
Blocked by: 01, 03

## Question

Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research $0 Lighting, VFX, and Audio/SFX pipelines for autonomous Roblox development](./03-lighting-vfx-and-audio-pipelines.md), what exact **Lighting**, **VFX**, and **Audio/SFX** tools, local generators, and Starter Kit modules should we standardize on?

Specifically decide:
1. **Lighting**: Standard lighting preset architecture (`Lighting`, `Atmosphere`, `Sky`, PostEffects, shadow-tiering & client culling) and automated visual verification checklist.
2. **VFX & Juice**: Local \$0 flipbook/particle texture generation workflow (Python Pillow/NumPy vs Blender renders vs procedural shaders) and which Luau VFX/spring/camera-shake modules ship in the Starter Kit.
3. **Audio/SFX**: How we replace the 7-sound `rbxasset://` limitation at \$0 — choosing between CC0 libraries + FFmpeg/Python DSP + Open Cloud upload vs vetted free Creator Store sound banks vs Roblox's new Audio API DSP shaping.

## Answer

### 1. Lighting Architecture, Presets & Visual QA
- **Build-time Unified Lighting**: Standardize on `Lighting.LightingStyle = Enum.LightingStyle.Realistic` and `Lighting.PrioritizeLightingQuality = true` as the **Starter Kit** default (with `Soft` opt-in for stylized/cartoon games), set at build time because Unified Lighting properties are non-scriptable at runtime.
- **Minimal Baseline Preset Catalog**: Ship 2 typed **Lighting Presets** (`DayClear` and `Night`) in `LightingPresets.luau` using Roblox's built-in default `Sky` + `Atmosphere` + `Clouds` (under `Workspace.Terrain`), authoring every game-specific mood from scratch per project and adding custom 6-face skybox cubemaps opt-in per game rather than bloating the template.
- **Scoping & Shadow Discipline**: `LightingController` blends global mood blocks (`Lighting`, `Atmosphere`, `Clouds`, global PostEffects under `Lighting`) smoothly at runtime; player-reactive PostEffects (hit-flash `ColorCorrectionEffect`, modal `BlurEffect`, inspect `DepthOfFieldEffect`) live strictly under `Workspace.CurrentCamera`. Enable `Light.Shadows = true` only on hero key lights, disable `BasePart.CastShadow` on small/decorative/fast-moving parts, and cull distant local lights client-side via the decoupled `LightingCullController`.
- **Automated Lighting QA Checklist**: Run `execute_luau` static invariants (`Clouds.Parent == Workspace.Terrain`, `Atmosphere.Haze > 0` whenever `Glare > 0`, `Glare > 0` whenever `Decay > 0`, hero shadow-light cap, PBR `Ambient`/`OutdoorAmbient` washout check) paired with Edit-mode `screen_capture` at **both lowest and highest Studio `EditQualityLevel`** to confirm readability when shadows/post-FX drop below graphics level 4 on mobile.

### 2. VFX Texture Pipeline, Prefabs & Game-Feel ("Juice") Stack
- **3-Tier \$0 Headless Texture/Flipbook Pipeline**:
  1. **Python (`Pillow` + `NumPy` + `SciPy`) default (`gen_particle_flipbook.py`)**: Fast default for ~80% of stylized glows, sparks, slashes, rings, and noise wisps, enforcing mandatory transparent frame padding for `Grid2x2`/`Grid4x4`/`Grid8x8` flipbooks and `FlipbookStartRandom` static variant atlases (`512²`–`1024²`).
  2. **Material Maker CLI** (already in Day-0 Toolchain): Seamless tiling fire/energy/plasma maps for `Beam` and `Trail`.
  3. **Blender CLI with Cycles (`blender -b -E CYCLES -P ...`)**: Strictly for 3D volumetric bursts (fireballs, smoke, shatter debris) stitched into padded sheets by Python; never invoke headless EEVEE on Windows.
  - Exclude GUI-driven **Effekseer** from the Day-0 Toolchain.
  - Sync VFX textures via a dedicated Asphalt `[inputs.vfx]` entry with **`bleed = true`** (distinct from `[inputs.pbr]` where `bleed = false`) so transparent particles never get dark mipmap halos; iterate via `asphalt sync studio` before `asphalt sync cloud`.
- **VFX Prefab Source of Truth**: Author agent-built `ParticleEmitter`, `Beam`, and `Trail` effects as typed Luau data tables in `VfxCatalog.luau` referencing Asphalt's generated texture constants directly (compiled once into pooled templates at startup and previewable in Studio via `execute_luau`), reserving Rojo-synced **`.rbxmx`** (XML) strictly as the escape hatch for human hand-sculpted curves in Studio Explorer.
- **Starter Kit Juice Modules (MIT)**: Bundle **`Fraktality/spr`** (single-file `--!strict --!native` analytical springs + CIELUV `Color3` directly on Instances), **`sleitnick/shake`** (camera/object shake + default `Hit`/`Explosion`/`Rumble`/`Landing` presets), and **`pyseph/objectcache`** (`BulkMoveTo` pooling for burst anchors/projectiles), paired with thin Starter Kit **`VfxController` + `JuiceService`** (`:Emit()` burst helpers without runtime emitter mutation, pooled `Highlight` `Adornee` manager capped safely below 255 with zero leaked disabled slots, 40–80 ms hit-stop, FOV punches, and camera-local flashes). Keep **`littensy/ripple` opt-in** per game to avoid overlapping with `spr` + `TweenService` + `vide.spring`.

### 3. Audio/SFX Runtime, Sourcing & Quota-Safe Mastering
- **Modular Audio API Only ([ADR 0003](../../../docs/adr/0003-modular-audio-api-and-audio-sprites.md))**: Ban legacy `Sound`/`SoundGroup`/`SoundEffect` in new Starter Kit code. `AudioController` wires 2D category buses (`AudioPlayer` using `Asset` → optional per-play `AudioPitchShifter`/`AudioFilter` → `AudioFader` buses [`Music`, `Ambience`, `SFX`, `UI`] → `AudioCompressor` ducking → master `AudioLimiter` → `AudioDeviceOutput`), pooled 3D `AudioEmitter`s with `SoundService.AcousticSimulationEnabled = true` by default (toggleable per emitter if profiling warrants), and a master **`AudioAnalyzer`** tap for automated Studio MCP `execute_luau` non-silent/no-clip assertions.
- **3-Tier \$0 Sourcing & FFmpeg Mastering**:
  1. **Platform Zero-Quota First**: **Roblox Creator Store / APM Music** (`AssetService:SearchAudioAsync` / Open Cloud Toolbox, up to 250 licensed tracks/game) for BGM & heavy cinematic SFX, plus **`AudioTextToSpeech`** (31+ free voices / Open Cloud `:generateSpeechAsset`) for announcer/NPC callouts.
  2. **Local CC0 + Procedural Toolchain**: Bundle a small curated **Kenney CC0** baseline pack (UI clicks, impacts, swooshes) in the Starter Kit; install **`rfxgen` CLI** (single portable `.exe`, zlib) + **Python (`NumPy`/`SciPy`/`pyfxr`)**; master everything with **FFmpeg** (`master_audio.py`: two-pass EBU R128 `loudnorm` at `-16 LUFS` SFX / `-21 LUFS` ambience, `acrossfade` seamless loops, 48 kHz mono 3D / stereo 2D `.ogg`). Skip dormant SoX.
  3. **Audio Sprites + Opt-In External Sources**: Pack short one-shot SFX categories into **Audio Sprite** `.ogg` banks (150 ms silence padding + generated `AudioSprites.luau` `PlaybackRegion` table) while keeping looping BGM/ambience as individual `.ogg` files. Keep **Freesound API v2 (strictly CC0)** and local unversioned **Sonniss `#GameAudioGDC`** (never Git-committed, never AI training) **strictly opt-in** outside the Day-0 `/wizard`.
- **Quota-Safe Sync**: Always iterate via `asphalt sync studio` (0 quota spent); verify live `GET /cloud/v2/users/{user_id}/asset-quotas` before running `asphalt sync cloud` at human audio sign-off.

### 4. Phase-1 Verification Smoke Tests & Domain Artifacts
- **Phase-1 Setup Plan smoke tests (no mid-map spike)**:
  1. *Lighting & VFX*: `gen_particle_flipbook.py` + headless `blender -b -E CYCLES` smoke frame → `asphalt sync studio` (`[inputs.vfx]` `bleed = true`) → Studio Edit `screen_capture` at lowest & highest `EditQualityLevel` + static lighting invariant check.
  2. *Audio*: `rfxgen` + `master_audio.py` (`loudnorm` + `acrossfade` + sprite packing) → `asphalt sync studio` → Studio `execute_luau` asserting non-zero `AudioAnalyzer.RmsLevel` across `AudioPlayer` (`PlaybackRegion`) → `Wire` → `AudioFader`/`AudioLimiter` → `AudioDeviceOutput` (plus live `/asset-quotas` check once `ASPHALT_API_KEY` is configured).
- **Domain artifacts recorded**: Added **Lighting Preset** and **Audio Sprite** to [GLOSSARY.md](../../../GLOSSARY.md); created [ADR 0003](../../../docs/adr/0003-modular-audio-api-and-audio-sprites.md).
