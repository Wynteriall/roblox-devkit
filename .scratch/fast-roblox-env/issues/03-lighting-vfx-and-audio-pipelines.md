# Research $0 Lighting, VFX, and Audio/SFX pipelines for autonomous Roblox development

Type: research
Status: resolved

## Question

What \$0 open-source tools, local generators, and Luau libraries let Antigravity author, tune, and verify polished **Lighting**, **VFX**, and **Audio/SFX** rapidly inside a 1-Week MVP?

Investigate against primary sources (Roblox Creator Docs, GitHub repos, open-source tool docs):
1. **Lighting & Atmosphere**: Current Roblox lighting engine best practices (`Lighting.Technology` / `PrioritizeLightingQuality`, `Atmosphere`, `Sky`, `BloomEffect`, `ColorCorrectionEffect`, `DepthOfFieldEffect`, `SunRaysEffect`, volumetric/fog tricks, light culling/shadow tiering) and how to codify reusable lighting mood presets and verify them programmatically + visually.
2. **VFX & Game Feel ("Juice")**:
   - Local \$0 pipelines for generating custom particle textures and **Flipbook** spritesheets (`ParticleEmitter.FlipbookLayout` 2x2 / 4x4 / 8x8 — Python Pillow/NumPy/Cairo, Blender smoke/fire/spark renders, open-source particle/shader texture generators like Pixel FX / Effekseer / Blender Geometry Nodes).
   - Programmatic authoring of `ParticleEmitter`, `Beam`, `Trail`, `Highlight`, `ColorSequence`, and `NumberSequence` in Luau/Lune, plus top open-source Luau VFX/juice libraries (camera shake, springs like `Spr`/`Ripple`, tweening, hit-stop, VFX pooling).
3. **Audio / SFX & Ambience**:
   - Current Roblox audio upload rules, free creator quotas, and privacy/licensing gates (solving the `roblox-game` bottleneck of only 7 `rbxasset://sounds/` placeholders).
   - Best strictly \$0 CC0 sound/ambience libraries (Kenney, Sonniss GDC, Freesound CC0, OpenGameArt) and local open-source procedural SFX/foley tools (Python synthesis, `sfxr`/`jsfxr`/`bfxr` CLI equivalents, FFmpeg/SoX DSP chains for layering, pitch/reverb variations, and loudness normalization), plus Roblox `AudioDeviceOutput` / `SoundEffect` DSP (`EqualizerSoundEffect`, `ReverbSoundEffect`, `PitchShiftSoundEffect`, `AudioFader`/`AudioAnalyzer` new Audio API).


## Answer

- **Unified Lighting is build-time only:** Legacy `Lighting.Technology` is deprecated and non-scriptable; configure `Lighting.LightingStyle` (`Realistic` / `Soft`) and `Lighting.PrioritizeLightingQuality` in Studio or Lune `.rbxl` builds. Drive runtime mood transitions via typed Luau presets (`Lighting`, `Atmosphere`, `Clouds` under `Workspace.Terrain`, and post-processing under `Lighting` globally or `CurrentCamera` per-player) and verify via Roblox Studio MCP `screen_capture` at both minimum and maximum Editor Quality Levels.
- **VFX & Flipbook rules and \$0 headless generation:** Roblox supports `Grid2x2`, `Grid4x4`, `Grid8x8`, and `Custom` (`FlipbookSizeX`/`FlipbookSizeY`) flipbooks (max 30 FPS; require transparent frame padding to avoid mip-bleed; reuse sheets because low-memory mobile clients disable flipbooks under pressure). Generate custom sheets headlessly on Windows 11 with **Python (`Pillow`/`NumPy`/`SciPy`)**, **Blender CLI with `-E CYCLES`** (EEVEE `--background` is unsupported on Windows), and **Material Maker CLI**, then alpha-bleed and sync via **Asphalt** (`asphalt sync studio` for zero-quota testing → `asphalt sync` for Open Cloud upload). Exclude paid *Pixel FX Designer* / *EmberGen*.
- **Native VFX limits & MIT Luau Juice stack:** `ParticleEmitter.Rate` caps at 400/s desktop and 100/s mobile (`Sphere`/`Cylinder` fail under `Attachment`, and runtime property mutations hurt performance—use curves + `:Emit()`). `Highlight` caps at **255** simultaneous instances per client (`Enabled = false` still holds a slot; first mobile highlight costs up to 1 ms GPU). Bundle **`littensy/ripple`**, **`Fraktality/spr`** (CIELUV springs), **`sleitnick/shake`** (`RbxUtil`), and **`pyseph/objectcache`** (`BulkMoveTo` pooling) in the **Starter Kit**.
- **\$0 Roblox audio quotas solve the 7-sound bottleneck:** Audio uploads are free with **100 uploads / 30 days** (unverified) or **2,000 / 30 days** (**ID-verified**), supporting `.mp3`/`.ogg`/`.wav`/`.flac` (≤ 48 kHz, < 20 MB, < 7 min) via Open Cloud Assets API / **Asphalt**, plus **100,000+ free Creator Store / APM tracks** (up to 250 licensed tracks per experience, searchable via Open Cloud Toolbox Service or `AssetService:SearchAudioAsync`) and free **`AudioTextToSpeech`** (31+ voices).
- **CC0 sourcing & Windows 11 DSP Toolchain:** Bundle **Kenney** (CC0) in the **Starter Kit**, query **Freesound API v2** strictly with `filter=license:"Creative Commons 0"` (API token gets previews; OAuth2 needed for original WAV), and filter **OpenGameArt** to CC0. Keep **Sonniss `#GameAudioGDC`** strictly in an unversioned local cache (royalty-free commercial/no attribution, but **raw redistribution and AI/ML training are prohibited**). Synthesize retro/procedural SFX with **`rfxgen` CLI** + Python `NumPy`/`SciPy`/`pyfxr` and master/loop/normalize everything with **FFmpeg** (`loudnorm`, `rubberband`, `acrossfade`, 48 kHz `.ogg`/`.wav`) rather than dormant SoX (2015).
- **Standardize on Roblox's modular Audio API:** Official docs discourage legacy `Sound`/`SoundGroup`/`SoundEffect`. Wire `AudioPlayer` (`Asset` / `AudioContent` + `PlaybackRegion` sprite-slicing; `AssetId` is deprecated) → runtime DSP (`AudioPitchShifter`, `AudioFilter`, `AudioEqualizer`, `AudioReverb`, `AudioCompressor`, `AudioLimiter`, `AudioFader`, `AudioAnalyzer`) → `AudioEmitter` / `AudioDeviceOutput` with `SoundService.AcousticSimulationEnabled = true` for free automatic occlusion, diffraction, and room reverb.

[Full research report](../../../docs/research/03-lighting-vfx-and-audio-pipelines.md)
