# Research: \$0 Lighting, VFX, and Audio/SFX Pipelines for Autonomous Roblox Development

**Scope:** Primary-source technical blueprint for authoring, tuning, and verifying polished **Lighting**, **VFX / Game Feel**, and **Audio / SFX** inside a Roblox **1-Week MVP** on Windows 11 at strictly **\$0** (open-source **Toolchain**, live **Connector** hooks, and reusable **Starter Kit** modules).

---

## Executive Verdict

- **Lighting is governed by Unified Lighting (build-time only):** Legacy `Lighting.Technology` is deprecated and non-scriptable. Set `Lighting.LightingStyle` (`Realistic` or `Soft`) and `Lighting.PrioritizeLightingQuality` (`true`/`false`) at build time (Studio or Lune `.rbxl`), and drive runtime mood transitions through typed Luau preset tables animating `Lighting`, `Atmosphere`, `Clouds` (under `Workspace.Terrain`), and post-processing effects (under `Lighting` for global or `Workspace.CurrentCamera` for local player feedback).
- **Custom VFX textures & flipbooks require \$0 local generation + Asphalt alpha-bleed:** Generate radial glows, slashes, sparks, and padded flipbook sheets (`Grid2x2`, `Grid4x4`, `Grid8x8`, or `Custom` via `FlipbookSizeX`/`FlipbookSizeY`) headlessly on Windows 11 with **Python (`Pillow`/`NumPy`/`SciPy`)**, **Blender CLI with Cycles** (`blender -b -E CYCLES`, avoiding EEVEE headless limitations on Windows), and **Material Maker CLI** (`--export-material`). Sync locally via `asphalt sync studio` (zero upload cost/quota) before publishing with `asphalt sync` (auto alpha-bleeding via Open Cloud).
- **Modern Luau VFX/Juice stack is MIT-licensed and Wally-ready:** Pair **`littensy/ripple`** and **`Fraktality/spr`** (springs/tweens, CIELUV `Color3`), **`sleitnick/shake`** (modern `RbxUtil` successor to `RbxCameraShaker`), and **`pyseph/objectcache`** (`BulkMoveTo` pooling), plus a lightweight Starter Kit `JuiceService` for hit-stop (`AnimationTrack:AdjustSpeed(0)` + `ParticleEmitter.TimeScale = 0`), FOV kicks, and camera-local flashes.
- **Roblox audio uploads are \$0 with generous 30-day quotas:** Unverified accounts get **100 free audio uploads / 30 days**; **ID-verified accounts get 2,000 free audio uploads / 30 days** (legacy 10/month and daily caps were removed). Pair **Asphalt** (`sync studio` → `sync` via Open Cloud Assets API) with Roblox's **100,000+ free Creator Store / APM audio catalog** (up to 250 licensed tracks per experience, queryable via Open Cloud Toolbox Service or `AssetService:SearchAudioAsync`) and free **`AudioTextToSpeech`** (31+ built-in voices).
- **Adopt Roblox's modular Audio API over legacy `Sound`:** Official docs explicitly discourage `Sound`/`SoundGroup`/`SoundEffect`. Wire `AudioPlayer` → DSP (`AudioPitchShifter`, `AudioFilter`, `AudioEqualizer`, `AudioReverb`, `AudioCompressor`, `AudioLimiter`) → `AudioFader` → `AudioEmitter` / `AudioDeviceOutput` + `SoundService.AcousticSimulationEnabled`. Runtime DSP multiplies a handful of uploaded CC0/procedural SFX into dozens of distinct variations at \$0.
- **Audio sourcing & mastering on Windows 11:** Use **Kenney** (CC0, safe to bundle in Starter Kit), **Freesound API v2** (`filter=license:"Creative Commons 0"`), **OpenGameArt** (CC0 filter), and local **Sonniss `#GameAudioGDC`** (royalty-free commercial, no attribution—**never commit raw files to Git** and **no AI/ML training**). Synthesize retro/UI SFX via **`rfxgen` CLI** and Python `NumPy`/`SciPy`/`pyfxr`, and standardize all files through **FFmpeg** (`loudnorm`, `rubberband`, `acrossfade`, 48 kHz `.ogg`/`.wav`) rather than dormant SoX (`14.4.2`, 2015).

---

## 1. Lighting & Atmosphere Pipeline

### 1.1 Unified Lighting (`LightingStyle` & `PrioritizeLightingQuality`)

Roblox's **Unified Lighting** model replaces the legacy `Lighting.Technology` enum (`Future`, `ShadowMap`, `Voxel`) with two decoupled properties on `Lighting`: artistic intent (`LightingStyle`) and low-end degradation strategy (`PrioritizeLightingQuality`) ([Global lighting](https://create.roblox.com/docs/environment/lighting); [`Lighting` API Reference](https://create.roblox.com/docs/reference/engine/classes/Lighting)).

| Property | Values | Purpose | Legacy `Technology` Equivalence |
| :--- | :--- | :--- | :--- |
| `Lighting.LightingStyle` | `Enum.LightingStyle.Realistic` / `Soft` | `Realistic` = high-fidelity per-pixel lighting, specular reflections, and detailed shadows; `Soft` = flatter, diffused classic Roblox look. | `Future` → `Realistic` + `PrioritizeLightingQuality = true` |
| `Lighting.PrioritizeLightingQuality` | `true` / `false` | `true` preserves advanced shadows and high-quality shaders as graphics quality drops (scaling view distance down first); `false` preserves view distance first. | `ShadowMap` → `Soft` + `true`<br>`Voxel` → `Soft` + `false` |

**Critical constraints verified in primary docs:**
- **Non-scriptable at runtime:** `LightingStyle`, `PrioritizeLightingQuality`, and deprecated `Technology` cannot be changed by live Luau scripts ([Light sources](https://create.roblox.com/docs/effects/light-sources); [`Lighting` API Reference](https://create.roblox.com/docs/reference/engine/classes/Lighting)). Set them at build time in the **Starter Kit** `.rbxl` / Rojo project or via a **Lune** build script.
- **`ShadowSoftness` (`0`–`1`, default `0.2`)** only applies when `LightingStyle` is `Realistic` (or shadow-map capable modes/devices) ([Global lighting](https://create.roblox.com/docs/environment/lighting)).
- **PBR reflection coupling (`EnvironmentDiffuseScale` & `EnvironmentSpecularScale`):** Raising `EnvironmentDiffuseScale` toward `1` pulls dynamic sky/time-of-day ambient fill, and raising `EnvironmentSpecularScale` toward `1` makes smooth and metallic PBR surfaces reflect accurately. Roblox's API doc explicitly recommends **lowering `Ambient` and `OutdoorAmbient` when increasing `EnvironmentDiffuseScale`** so scenes do not wash out ([`Lighting` API Reference](https://create.roblox.com/docs/reference/engine/classes/Lighting)).
- **Exposure bias (`ExposureCompensation`):** Range `-5` to `5` (default `0`), applied prior to tonemapping; `+1` doubles exposure and `-1` halves it ([`Lighting` API Reference](https://create.roblox.com/docs/reference/engine/classes/Lighting)).

### 1.2 `Atmosphere`, `Sky`, and Dynamic `Clouds`

- **`Atmosphere` (child of `Lighting`):** Simulates aerial perspective via `Density`, `Offset`, `Haze`, `Color`, `Glare`, and `Decay` ([Atmospheric effects](https://create.roblox.com/docs/environment/atmosphere)).
  - **Fog override:** Adding an `Atmosphere` child automatically hides legacy `Lighting.FogStart`/`FogEnd`/`FogColor` ([`Lighting` API Reference](https://create.roblox.com/docs/reference/engine/classes/Lighting)).
  - **Property coupling traps (common agent bug):**
    - `Atmosphere.Glare` has **no visible effect unless `Haze > 0`** ([Atmospheric effects](https://create.roblox.com/docs/environment/atmosphere)).
    - `Atmosphere.Decay` has **no visible effect unless BOTH `Haze > 0` and `Glare > 0`** ([Atmospheric effects](https://create.roblox.com/docs/environment/atmosphere)).
    - A low `Offset` value can cause the skybox to bleed through distant objects/terrain; balance `Offset` against `Density` ([Atmospheric effects](https://create.roblox.com/docs/environment/atmosphere)).
- **`Sky` (child of `Lighting`):** 6 seamless cubemap faces (`SkyboxBk`, `SkyboxDn`, `SkyboxFt`, `SkyboxLf`, `SkyboxRt`, `SkyboxUp`) plus celestial controls (`SunTextureId`, `SunAngularSize`, `MoonTextureId`, `MoonAngularSize`, `StarCount`, `CelestialBodiesShown`) ([Skyboxes](https://create.roblox.com/docs/environment/skybox)).
  - **`SkyboxOrientation` (`Vector3` degrees):** Applied in **Y → X → Z** order for predictable horizon-level spinning plus tilt; low-cost across all platforms and quality tiers. Does not rotate celestial bodies, `Clouds`, or indoor cubemap reflections ([Skyboxes](https://create.roblox.com/docs/environment/skybox)).
- **`Clouds` (MUST be parented under `Workspace.Terrain`):** Renders volumetric drifting clouds (`Cover` `0`–`1`, `Density` `0`–`1`, `Color`) driven by `Workspace.GlobalWind`. Placing `Clouds` under `Lighting` will NOT render it ([Dynamic clouds](https://create.roblox.com/docs/environment/clouds)).

### 1.3 Post-Processing Effects & Scoping Strategy

Roblox provides six post-processing instances ([Post-processing effects](https://create.roblox.com/docs/environment/post-processing-effects)):

| Instance | Primary Controls | Best Use in a 1-Week MVP |
| :--- | :--- | :--- |
| `BloomEffect` | `Intensity`, `Size`, `Threshold` | Subtle emissive glow on `Neon` accents and additive particles (keep `Threshold` ≥ 1.0–1.5 to prevent white-surface blowout). |
| `ColorCorrectionEffect` | `Brightness`, `Contrast`, `Saturation`, `TintColor` | Global mood grading (under `Lighting`) or local player feedback like low-HP red vignette/hit-flash/underwater tint (under `CurrentCamera`). |
| `DepthOfFieldEffect` | `FarIntensity`, `FocusDistance`, `InFocusRadius`, `NearIntensity` | Distant atmospheric softening or menu/inspect focus blur. |
| `SunRaysEffect` | `Intensity`, `Spread` | Dynamic god-rays occluded by geometry relative to `ClockTime`/`GeographicLatitude`. |
| `BlurEffect` | `Size` | Full-screen Gaussian blur under `CurrentCamera` when modal UI/pause menus open. |
| `ColorGradingEffect` | `TonemapperPreset` (`Default` / `Retro`) | `Default` = post-2019 vivid/high-contrast; `Retro` = pre-2019 softer contrast (pair with light brightness ≤ `1.0`). |

**Scoping rule:** Parent global mood effects under `Lighting` (seen by all clients), and parent player-reactive effects (`BlurEffect`, damage `ColorCorrectionEffect`, cutscene `DepthOfFieldEffect`) under `Workspace.CurrentCamera` so they affect only the local player ([Post-processing effects](https://create.roblox.com/docs/environment/post-processing-effects)).

### 1.4 Local Lights, Shadow Tiering & Performance Budgets

Local lights (`PointLight`, `SpotLight`, `SurfaceLight`) share `Color`, `Brightness`, `Range`, and `Shadows`; Roblox recommends parenting `PointLight` and `SpotLight` to `Attachment` instances for exact point emission ([Light sources](https://create.roblox.com/docs/effects/light-sources)).

From Roblox's official optimization guide ([Improve performance](https://create.roblox.com/docs/performance-optimization/improve)):
- **Automatic shadow tiering:** Roblox automatically degrades shadow quality at lower client graphics levels and **disables shadows entirely below graphics quality level 4**.
- **Selective shadow casting:** Disable `BasePart.CastShadow` on small, decorative, or fast-moving parts, and disable `Light.Shadows` on secondary/fill lights. Enable `Shadows = true` only on hero key lights.
- **Tight bounds & distance culling:** Keep `Range` and `SpotLight.Angle` as small as visually required, avoid dense overlapping lights, and disable distant local lights client-side via a distance-culling heartbeat loop (e.g., toggle `light.Enabled` beyond 90–150 studs).
- **MicroProfiler labels to monitor:** `Perform/Scene/computeLightingPerform` (light grid & shadow updates), `LightGridCPU` (voxel light grid), and `ShadowMapSystem` (shadow map pass) ([Improve performance](https://create.roblox.com/docs/performance-optimization/improve)).

### 1.5 Programmatic Lighting Presets & Automated Verification

Codify mood presets as typed Luau tables in the **Starter Kit** (e.g., `LightingPresets.luau` with `DayClear`, `GoldenHour`, `CyberNight`, `Stormy`, `Dungeon`) containing `Lighting`, `Atmosphere`, `Clouds`, `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`, and `DepthOfFieldEffect` property blocks. Transition smoothly between zones or time-of-day states using `TweenService` (or `Ripple`/`Spr` for reactive kicks), referencing Roblox's official [weather-island](https://github.com/Roblox/resources/tree/main/experiences/weather-island) sample for storm/cloud/wind transitions.

**Verification loop via Roblox Studio MCP (`Connector`):**
1. **Static/property audit (`execute_luau`):** Assert `Atmosphere.Haze > 0` whenever `Glare > 0`, `Clouds.Parent == workspace.Terrain`, count of `Light` instances with `Shadows == true` within mobile budget, and absence of unculled large-range local lights.
2. **Dual-tier visual inspection (`screen_capture`):** Roblox's own docs explicitly instruct checking visuals at **both the lowest and highest Editor Quality Level** ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters); [Post-processing effects](https://create.roblox.com/docs/environment/post-processing-effects)) so the scene remains readable when shadows and post-processing drop off on low-end mobile devices.

---

## 2. VFX & Game-Feel ("Juice") Pipeline

### 2.1 Roblox Native VFX Primitives & Engine Limits

#### `ParticleEmitter` & Flipbooks
Official rules from [Particle emitters](https://create.roblox.com/docs/effects/particle-emitters) and [`ParticleEmitter` API Reference](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter):

- **Flipbook layouts (`Enum.ParticleFlipbookLayout`):**
  - `None` (static), `Grid2x2` (4 frames), `Grid4x4` (16 frames), `Grid8x8` (64 frames), and **`Custom`** using integer `FlipbookSizeX` and `FlipbookSizeY` (supporting non-square/rectangular sprite sheets up to 64 columns/rows).
- **Playback modes (`Enum.ParticleFlipbookMode`):**
  - `Loop` (cycles at `FlipbookFramerate`, max **30 FPS**), `OneShot` (plays once across `Lifetime`; **ignores `FlipbookFramerate`**), `PingPong` (forward/reverse), `Random` (crossfades random frames).
  - **Zero-cost texture-variant atlas trick:** Set `FlipbookStartRandom = true` and `FlipbookFramerate = 0` so each emitted particle picks one random static frame from a 2×2 or 4×4 sheet (great for varied debris, leaves, smoke puffs, or spark shards in a single texture!) ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)).
- **Texture format, sizing & padding rules:**
  - Use `.png` with transparent alpha (or grayscale with `LightEmission = 1` for additive glow without alpha) ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)).
  - Roblox supports up to 4096×4096 general upload streaming and recommends **1024×1024 max for standard texture maps** and **256×256–512×512** for smaller/medium assets ([Texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications)). For flipbooks, target **512×512** (4×4 = 128 px/frame) or **1024×1024** (8×8 = 128 px/frame, 4×4 = 256 px/frame).
  - **Mandatory transparent padding:** Roblox explicitly warns to leave transparent spacing between every flipbook frame so mipmap filtering does not bleed adjacent frames into each other ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)).
  - **Mobile low-memory fallback:** Clients **automatically deactivate flipbooks when low on memory** (older mobile devices). Reuse shared flipbook textures across multiple emitters instead of uploading unique sheets for every effect ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)).
- **Hard engine caps & traps:**
  - `Rate` cap: **400 particles/sec on desktop**, **100 particles/sec on mobile**; `Lifetime` capped internally at **20 seconds** ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)).
  - **Attachment shape trap:** `Enum.ParticleEmitterShape.Sphere` and `Cylinder` do **not** display properly when parented to an `Attachment`; parent them to an invisible `BasePart` instead ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)).
  - **Runtime mutation penalty:** Roblox's performance guide warns that **mutating `ParticleEmitter` properties at runtime can have a dramatic performance impact** and particles do not batch well ([Improve performance](https://create.roblox.com/docs/performance-optimization/improve)). Author static curves (`ColorSequence`, `NumberSequence` for `Size`/`Transparency`/`Squash`) and trigger bursts via `emitter:Emit(count)` with `Enabled = false`.
  - **Streaks without custom textures:** Combine `Orientation = VelocityParallel` with a negative `Squash` value (or positive `Squash` when camera-facing) to stretch simple radial/sparkle textures into crisp rain, speed lines, or hit sparks ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)).

#### `Beam`, `Trail`, and `Highlight`
- **`Beam`** ([Beams](https://create.roblox.com/docs/effects/beams)): Renders a textured ribbon between `Attachment0` and `Attachment1` along a cubic Bézier curve (`CurveSize0` along `Attachment0` `+X`, `CurveSize1` along `Attachment1` `-X`), with `Segments`, `Width0`/`Width1`, `Color` (`ColorSequence`), `Transparency` (`NumberSequence`), `TextureSpeed`, `TextureMode` (`Wrap`/`Static`/`Stretch`), and `FaceCamera`. Ideal for lasers, lightning arcs, shockwave rings, tether lines, and directional ground indicators.
- **`Trail`** ([Trails](https://create.roblox.com/docs/effects/trails)): Renders motion ribbons between two moving `Attachment`s over `Lifetime`. Set `TextureMode = Enum.TextureMode.Static` for world-stamped tracks (footprints, tire skids), `Wrap` for tiling sword arcs, or `Stretch` for tapered slash smears.
- **`Highlight`** ([Highlighting objects](https://create.roblox.com/docs/effects/highlighting); [`Highlight` API Reference](https://create.roblox.com/docs/reference/engine/classes/Highlight)):
  - **255 simultaneous limit:** Roblox renders up to **255 simultaneous `Highlight` instances per client** (older engine iterations had a 31 limit; excess instances are silently ignored).
  - **Disabled-slot trap:** A `Highlight` with `Enabled = false` **still occupies one of the 255 slots**. Destroy permanently unused highlights.
  - **Geometry-rebuild trap:** Adding/removing a `Highlight` forces a geometry rebuild and extra draw calls, whereas mutating properties (`Enabled`, `FillTransparency`, `OutlineColor`) is lightweight. For temporary interactables/hit-flashes, pool/reuse a fixed set of `Highlight`s via `Adornee` rather than creating/destroying every frame.
  - **Mobile cost:** The first rendered `Highlight` costs up to **1 ms GPU on mobile** (subsequent highlights have minimal incremental cost), and on mobile GPU cost scales with screen coverage. Never nest a highlighted object inside another highlighted object.

#### Programmatic Offline Authoring with Lune
Because `ParticleEmitter`, `Beam`, `Trail`, `ColorSequence`, and `NumberSequence` are first-class instances in **Lune's `@lune/roblox`** library, Antigravity can generate reusable `.rbxm` / `.rbxmx` VFX prefabs headlessly via `roblox.serializeModel({ root }, false)` and sync them via Rojo without opening Studio ([Lune `@lune/roblox` API Reference](https://lune-org.github.io/docs/api-reference/roblox)).

### 2.2 Strictly \$0 Headless Local Generators for Particle Textures & Flipbooks (Windows 11)

| Tool | License & Cost | Headless CLI on Windows 11? | Best VFX Role | Caveats / Gotchas |
| :--- | :--- | :--- | :--- | :--- |
| **Python (`Pillow` + `NumPy` + `SciPy` / `moderngl`)** | Permissive (HPND / BSD / MIT), **\$0** | **Yes (native, fastest)** | Procedural soft glows, sparks, shockwave rings, FBM/curl-noise wisps, anime slash arcs, automatic grid packing + transparent frame padding + edge fade. | Pure 2D/GLSL synthesis; best default for 80% of stylized Roblox VFX. |
| **Blender CLI** ([Command Line Arguments](https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html)) | GPLv3, **\$0** | **Yes with Cycles (`-b -E CYCLES -P script.py`)** | 3D volumetric fireballs, smoke puffs, explosions, liquid splashes, Geometry Nodes shatter bursts → PNG sequence → Pillow stitches 4×4 / 8×8 flipbook. | **EEVEE headless (`--background`) is NOT officially supported on Windows/macOS** (requires an OS graphics context). Always force `-E CYCLES` (16–32 samples + OpenImageDenoise + transparent film) for headless Windows 11 batch renders. |
| **Material Maker** ([GitHub](https://github.com/RodZill4/material-maker)) | MIT, **\$0** | **Yes (`material_maker --export-material --target <engine> -o <out> <file.ptex>`)** | Node-based seamless tiling noise maps, plasma/fire scrolling textures for `Beam` and `Trail`, and PBR decal maps. | Exported maps still need Pillow stitching if turned into multi-frame flipbooks. |
| **Effekseer** ([GitHub](https://github.com/effekseer/Effekseer)) | MIT (runtime) / CC0 (stock textures), **\$0** | **Partial (`-cui` converts `.efkproj` → `.efk` only)** | Rich CC0 stock particle textures; GUI **Recorder** dialog exports flipbook sprite sheets when human-in-the-loop authoring is desired. | Sprite-sheet recording is GUI-driven, not pure headless CLI. |
| **Asphalt** ([GitHub](https://github.com/jackTabsCode/asphalt)) | MIT, **\$0** | **Yes (`asphalt sync studio` / `asphalt sync`)** | **Asset upload & preprocessing bridge:** rasterizes `.svg` → `.png`, applies **Tarmac alpha-bleeding** (`bleed = true` default) to eliminate dark halo edges on transparent PNGs, syncs locally to Studio or uploads via Open Cloud, and generates typed Luau asset tables. | Requires Open Cloud API key (`asset:read`, `asset:write`) only when promoting from `sync studio` to `sync` (cloud). |

**Explicitly excluded paid tools (violate \$0 constraint):** *Pixel FX Designer* / *SpriteMancer* (~USD 19.95 commercial on Steam/itch.io) and *EmberGen* (paid subscription).

### 2.3 Top Open-Source Luau VFX & Game-Feel ("Juice") Libraries

All verified on official GitHub repositories as permissive **MIT** licensed and compatible with Rojo/Wally:

| Library | Source & Package | License | Status | Role in Starter Kit |
| :--- | :--- | :--- | :--- | :--- |
| **`Ripple`** | [littensy/ripple](https://github.com/littensy/ripple) (`wally`: `littensy/ripple`) | MIT | Active (pushed 2026-07) | Primary imperative motion library (react-spring inspired): unified springs, tweens, and instant transitions for UI juice, lighting/FOV blends, and VFX scalar drivers. |
| **`spr`** | [Fraktality/spr](https://github.com/Fraktality/spr) (single-file `spr.lua`, `--!strict --!native`) | MIT | Mature / stable | Analytical damping-ratio + undamped-frequency spring solver targeting Roblox `Instance` properties directly, with perceptually-uniform **CIELUV `Color3`** interpolation (ideal for punchy scale pops, camera FOV kicks, and damage tint recovery). |
| **`Shake` (`RbxUtil`)** | [Sleitnick/RbxUtil](https://github.com/Sleitnick/RbxUtil) (`wally`: `sleitnick/shake@1.1.0`) | MIT | Active (pushed 2026-11) | Modern reusable camera/object shake module with amplitude, frequency, fade-in/out, and rotation/position influence. Supersedes legacy `RbxCameraShaker`. |
| **`RbxCameraShaker`** | [Sleitnick/RbxCameraShaker](https://github.com/Sleitnick/RbxCameraShaker) | MIT | Legacy (pushed 2023-07) | Classic Unity *EZ Camera Shake* port with ready-made presets (`Explosion`, `Earthquake`, `Bump`, `Vibration`). Useful as preset reference for `sleitnick/shake`. |
| **`ObjectCache`** | [Pyseph/ObjectCache](https://github.com/Pyseph/ObjectCache) (`wally`: `pyseph/objectcache@1.4.6`) | MIT | Active (pushed 2025-03) | High-performance `BasePart` and welded `Model` pool backed by queued `workspace:BulkMoveTo` (replaces older `PartCache`). Eliminates `:Clone()`/`:Destroy()` spikes on burst VFX anchors and projectiles. |

**Lightweight Starter Kit `JuiceService` (no extra library needed):**
- **Hit-stop / freeze-frame (40–80 ms):** Client-side `AnimationTrack:AdjustSpeed(0)` on attacker/target + `ParticleEmitter.TimeScale = 0` on impact emitters, restored after `task.delay(duration, ...)`.
- **Impact squash & FOV punch:** `spr.target(camera, 0.7, 8, { FieldOfView = baseFov + 6 })` followed by spring-back, paired with a 60 ms `ColorCorrectionEffect` under `CurrentCamera`.

---

## 3. Audio / SFX & Ambience Pipeline

### 3.1 Current Roblox Audio Upload Rules, Quotas & Privacy (Solving the 7-Sound Bottleneck)

Verified directly from Roblox's current [Audio assets](https://create.roblox.com/docs/audio/assets) and [Asset privacy](https://create.roblox.com/docs/projects/assets/privacy) documentation:

| Rule | Current Official Specification | Impact on Autonomous 1-Week MVP |
| :--- | :--- | :--- |
| **Upload cost** | **\$0 (free)** | Fully satisfies strictly \$0 constraint. |
| **30-day rolling quota** | **100 free audio uploads / 30 days** (unverified)<br>**2,000 free audio uploads / 30 days** (**ID-verified**) | Legacy 10/month and daily caps were replaced. Even an unverified account has plenty of quota for a 1-Week MVP (25–60 core SFX + ambience beds); ID verification unlocks industrial scale. |
| **Technical specs** | Single track/stream in `.mp3`, `.ogg`, `.wav`, or `.flac`; **< 20 MB**; **< 7 minutes**; sample rate **≤ 48 kHz**; mono or stereo (2.0 / 3.0 / 5.1). | Studio transcodes on import and rejects malformed headers from old tools—always run final assets through FFmpeg (`-ar 48000`) first. |
| **Programmatic upload** | Open Cloud Assets API: `POST https://apis.roblox.com/assets/v1/assets` (`assetType: "Audio"`, `x-api-key` with `asset:read` + `asset:write`, user or group creator). | Automated end-to-end by **Asphalt** (`asphalt sync`), which supports `.mp3`, `.ogg`, `.wav`, `.flac` and generates typed Luau sound ID tables ([Asphalt README](https://github.com/jackTabsCode/asphalt)). |
| **Zero-quota local testing** | `asphalt sync studio` syncs audio into Roblox Studio's local content directory without calling Open Cloud. | Iterate infinitely on SFX mixes in Studio at **0 quota spent**; run `asphalt sync` only once the human approves the final audio pass. |
| **Privacy & permissions** | Uploaded audio defaults to Private/Restricted. **Your own assets are always playable in your own published games.** For group/collaborator games, grant experience access via Creator Dashboard (asset-level, game-level bulk ID list, or Revamped Asset Manager) or Open Cloud Asset Permissions API. | **Irreversible caveat:** Once a game is granted permission to a restricted asset, that grant **cannot be revoked** ([Asset privacy](https://create.roblox.com/docs/projects/assets/privacy)). Note also that assets stay inaccessible to players until they clear moderation. |
| **Built-in free catalog** | **100,000+ free Creator Store SFX & music tracks** (Roblox + partners like APM Music), up to **250 licensed tracks per experience**. | Searchable programmatically via Open Cloud Creator Store API (`https://apis.roblox.com/toolbox-service/v2/assets:search`) or in-Studio via `AssetService:SearchAudioAsync(AudioSearchParams)` (replaces deprecated `SearchAudio`) ([Creator Store queries](https://create.roblox.com/docs/projects/assets/api); [`AssetService` API](https://create.roblox.com/docs/reference/engine/classes/AssetService)). **Platform-locked:** cannot be downloaded locally or used outside Roblox. |
| **Built-in free TTS** | **`AudioTextToSpeech`** (31+ built-in voices across 11+ languages including 2 retro voices & host voice, `AutoLocalize`, 300 chars/req; bake reusable assets via `AssetService:CreateAssetAsync()`). | Zero-upload-quota announcer callouts, NPC barks, and tutorial voiceovers ([Audio objects](https://create.roblox.com/docs/audio/objects)). |

### 3.2 Strictly \$0 External Audio Libraries & License Matrix

| Source | Primary URL | License | Attribution? | Safe to Commit to Git / Starter Kit? | Best Role |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Kenney Audio Packs** | [kenney.nl/assets/category:Audio](https://kenney.nl/assets/category:Audio) | **CC0 (Public Domain)** | No | **Yes** | Cohesive UI clicks, interface swooshes, impacts, sci-fi, RPG, casino, music jingles, voiceover packs. Ideal Starter Kit baseline. |
| **Freesound.org (API v2)** | [freesound.org/docs/api/resources_apiv2.html](https://freesound.org/docs/api/resources_apiv2.html) | Mixed — **must pass `filter=license:"Creative Commons 0"`** | No (if strictly CC0) | **Yes** (CC0 tracks only; log source ID + license) | Niche real-world foley, environmental ambience, footsteps, mechanical textures. **API caveat:** API token fetches HQ MP3/OGG previews (`preview-hq-ogg`/`preview-hq-mp3`); original WAV/FLAC `/download/` requires **OAuth2 Bearer token**. |
| **OpenGameArt.org** | [opengameart.org/content/faq](https://opengameart.org/content/faq) | Mixed (`CC0`, `CC-BY`, `OGA-BY`, `GPL`) — **filter strictly to `CC0`** | No (if CC0); Yes for `CC-BY`/`OGA-BY` | **Yes** (CC0 only; avoid `CC-BY-SA`/`GPL` for closed-source games) | Genre-specific SFX packs and looping game BGM. |
| **Sonniss `#GameAudioGDC`** | [sonniss.com/gameaudiogdc](https://sonniss.com/gameaudiogdc) | **Sonniss GDC Royalty-Free** (NOT CC0) | No | **NO — raw redistribution prohibited** | AAA field recordings, cinematic whooshes, explosions, heavy impacts for local layering/kitbashing. Keep in an unversioned local cache (e.g., `%USERPROFILE%\Assets\Audio\Sonniss\`) and **never** use for AI/ML training (expressly prohibited by license). |
| **Roblox Creator Store / APM** | [create.roblox.com/docs/audio/assets](https://create.roblox.com/docs/audio/assets) | Roblox Platform Licensed | Handled by Roblox | N/A (Asset IDs only) | Instant background music & high-production SFX with zero upload quota usage (max 250 licensed tracks per experience). |

### 3.3 Local \$0 Procedural SFX Synthesis & DSP Toolchain (Windows 11)

1. **`rfxgen` CLI** ([raysan5/rfxgen](https://github.com/raysan5/rfxgen), zlib license, actively maintained, single portable `.exe` on Windows 11):
   - Generates retro/arcade/UI SFX from built-in presets or 104-byte `.rfx` parameter files headlessly:
     ```powershell
     rfxgen.exe --generate coin --output coin_01.wav --format 44100,16,1
     rfxgen.exe --input laser_preset.rfx --output laser_01.wav --format 48000,16,1
     ```
2. **Python Procedural Synthesis (`NumPy` + `SciPy` + `pyfxr`)** ([lordmauve/pyfxr](https://github.com/lordmauve/pyfxr), BSD-3-Clause):
   - Script custom multi-layered SFX that `rfxgen` cannot make: filtered pink/brown noise wind & rain loops, pitch-dropped sine sub-impacts + high-passed noise crack transients, resonant bandpass sword whooshes, and Karplus-Strong plucked strings/chimes written directly to 48 kHz WAV.
3. **FFmpeg Audio DSP & Mastering** ([FFmpeg Filters Documentation](https://ffmpeg.org/ffmpeg-filters.html), LGPL/GPL, already in the project **Toolchain**):
   - **Supersedes SoX on Windows 11:** Official SourceForge SoX (`14.4.2`) has been dormant since **February 2015** (only community fork `sox_ng` is active). Use FFmpeg for all DSP so the Toolchain stays lean and actively maintained.
   - **Two-pass EBU R128 loudness normalization (`loudnorm`):** Target `-16 LUFS / -1.5 dBTP` for foreground SFX/UI and `-22` to `-20 LUFS` for ambient beds so mixed sounds never clip or fight each other.
   - **Pitch & variation generation:** Use `rubberband=tempo=1.0:pitch=1.06` (pitch without speed change) or `asetrate=48000*1.08,aresample=48000` (natural pitch+speed shift) + `aecho`/`highpass`/`lowpass`/`amix` for instant layered foley variations.
   - **Seamless ambient loop crafting (`acrossfade`):** Split a raw ambient clip at its midpoint `T/2`, swap the second half before the first, and join the middle seam with `acrossfade=d=2:c1=tri:c2=tri` so start and end align continuously with zero click.
   - **Roblox-safe export:** Transcode to 48 kHz mono (for 3D `AudioEmitter` sources) or stereo (for 2D BGM/ambience) `.ogg` (`-c:a libvorbis -q:a 6 -ar 48000`) or clean 16-bit PCM `.wav` to avoid Studio header transcode rejections.

### 3.4 Roblox Modular Audio API vs Legacy `Sound` + `SoundEffect`

Roblox's official docs state explicitly: **`Sound`, `SoundGroup`, and `SoundEffect` objects are now discouraged in favor of modular audio objects** ([Audio objects](https://create.roblox.com/docs/audio/objects)).

#### Recommended Starter Kit Audio Graph Architecture

```text
[2D Bus: UI / Music / Ambience]
AudioPlayer (Asset, PlaybackSpeed, LoopRegion, PlaybackRegion)
  ──Wire──▶ AudioPitchShifter / AudioFilter (per-SFX variation)
  ──Wire──▶ AudioFader (Category Bus: SFX / Music / Ambience)
  ──Wire──▶ AudioCompressor (sidechain ducking / glue)
  ──Wire──▶ AudioLimiter (master ceiling, prevents clipping)
  ──Wire──▶ AudioDeviceOutput (+ optional parallel Wire ──▶ AudioAnalyzer)

[3D World SFX]
AudioPlayer ──Wire──▶ [Optional DSP] ──Wire──▶ AudioEmitter (DistanceAttenuation, AngleAttenuation)
     ~~~ 3D Space (+ SoundService.AcousticSimulationEnabled: occlusion/diffraction/reverb) ~~~
AudioListener (auto-created via SoundService.ListenerLocation = Camera | Character)
  ──Wire──▶ AudioDeviceOutput (auto-created under SoundService)
```

**Verified API specifics & \$0 multipliers** ([Audio objects](https://create.roblox.com/docs/audio/objects); [Audio effects](https://create.roblox.com/docs/audio/effects); [`AudioPlayer` API](https://create.roblox.com/docs/reference/engine/classes/AudioPlayer); [`SoundService` API](https://create.roblox.com/docs/reference/engine/classes/SoundService)):
- **Property name caution:** Use `AudioPlayer.Asset` (`ContentId`) or `AudioPlayer.AudioContent` (`Content`); **`AudioPlayer.AssetId` is hidden and deprecated** ([`AudioPlayer` API](https://create.roblox.com/docs/reference/engine/classes/AudioPlayer)).
- **Sub-clip slicing (`PlaybackRegion` & `LoopRegion`):** Pack multiple short variations into one uploaded audio file (or loop an intro + seamless body section inside one BGM track) using `PlaybackRegion` and `LoopRegion` (`NumberRange` in seconds)—slashing both upload quota usage and client asset fetches!
- **Automatic 3D acoustics at \$0:** Set `SoundService.AcousticSimulationEnabled = true` (and per-emitter `AudioEmitter.AcousticSimulationEnabled`) to get engine-computed **wall occlusion, corner diffraction, and room reverberation** without hand-authoring reverb zones ([`SoundService` API](https://create.roblox.com/docs/reference/engine/classes/SoundService)).
- **Full verified runtime DSP node suite:** `AudioFader`, `AudioEqualizer`, `AudioFilter` (single-band LP/HP/BP/Notch with `Frequency`, `Q`, `Gain`), `AudioPitchShifter` (pitch independent of speed), `AudioReverb`, `AudioCompressor` (supports ducking), `AudioLimiter` (`MaxLevel`, `Release`), `AudioGate`, `AudioEcho`, `AudioChorus`, `AudioDistortion`, `AudioFlanger`, `AudioTremolo`, `AudioChannelMixer`, `AudioChannelSplitter`, and `AudioAnalyzer` (`PeakLevel`, `RmsLevel`, `SpectrumEnabled`).
- **Automated audio verification & audio-reactive VFX:** Wire an `AudioAnalyzer` off the master bus or a specific `AudioPlayer` so both runtime scripts (driving `BloomEffect` or beat-synced particles) and headless Studio MCP test scripts (`execute_luau`) can assert non-zero `PeakLevel`/`RmsLevel` and verify that no bus is silent or clipping!

---

## 4. Recommended Day-0 Starter Kit & Devkit Plugin Architecture

1. **Starter Kit Modules:**
   - `LightingController.luau` + `LightingPresets.luau`: Data-driven mood presets, zone transitions via `Ripple`, local light distance-culler, and dual quality-level verification helper.
   - `VfxController.luau`: Pooled VFX anchors via `pyseph/objectcache`, `:Emit()` burst helpers, `Highlight` pool (capped safely well below 255 with `Adornee` reuse), `sleitnick/shake` camera rig, and `JuiceService` (hit-stop, `spr` FOV/scale kicks, camera-local `ColorCorrectionEffect` flashes).
   - `AudioController.luau`: Modular `AudioPlayer` + `Wire` + `AudioFader` buses (`Music`, `Ambience`, `SFX`, `UI`), master `AudioLimiter`, pooled 3D `AudioEmitter`s, runtime pitch/filter randomization, `PlaybackRegion` sprite-audio support, and an `AudioAnalyzer` telemetry hook.
   - `asphalt.toml`: Configured with `bleed = true`, pointing to `assets/vfx/` and `assets/audio/`, with `asphalt sync studio` as the default dev workflow and `asphalt sync` gated behind human sign-off.
2. **Toolchain Scripts (`scripts/assets/`):**
   - `gen_particle_flipbook.py` (Python `Pillow` + `NumPy`): Generates padded 2×2 / 4×4 / 8×8 procedural particle sheets (glow, spark, slash, shockwave, noise smoke).
   - `render_blender_flipbook.py` (`blender -b -E CYCLES -P ...`): Headless Cycles volumetric/Geometry-Nodes burst renderer + Pillow grid packer with guaranteed transparent padding.
   - `master_audio.py` (`FFmpeg` + optional `rfxgen` / Python synth): Applies two-pass `loudnorm`, `acrossfade` seamless looping, 48 kHz mono/stereo `.ogg` encoding, and optional multi-SFX sprite-sheet concatenation with JSON `PlaybackRegion` timings.
3. **Human Sign-Off Gates:**
   - **Gate 1 (Local Studio):** Inspect `screen_capture` across both lowest and highest Editor Quality Levels with `asphalt sync studio` local textures/audio.
   - **Gate 2 (Cloud Promote):** Run `asphalt sync` (using Open Cloud API key) once SFX and flipbooks are finalized, then confirm moderation clearance and group/experience permissions if publishing under a group.
