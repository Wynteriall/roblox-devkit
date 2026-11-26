# Research $0 Lighting, VFX, and Audio/SFX pipelines for autonomous Roblox development

Type: research
Status: claimed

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
