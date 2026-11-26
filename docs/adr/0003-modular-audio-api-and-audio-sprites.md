# Modular Audio API and Audio Sprite Packing

Status: accepted

We standardize every **Starter Kit** exclusively on Roblox's Modular Audio API (`AudioPlayer` + `Wire` + DSP nodes + `AudioFader` buses + `AudioEmitter` + `AudioAnalyzer`), banning legacy `Sound`/`SoundGroup`/`SoundEffect` in new code, and pack short one-shot SFX categories into **Audio Sprites** via FFmpeg (`master_audio.py`) played through `AudioPlayer.PlaybackRegion` while keeping looping BGM and ambience as individual `.ogg` files.

## Considered Options

- **Modular Audio API + Audio Sprite banks for short SFX (chosen)**: Follows Roblox's official deprecation direction away from `Sound`, unlocks zero-cost engine acoustics (`SoundService.AcousticSimulationEnabled`), enables automated non-silent/no-clip QA via `AudioAnalyzer`, and collapses 20–30 short SFX into 1 upload slot, 1 moderation review, and 1 client preload—protecting against Roblox's conflicting 30-day free audio quota docs (10–100 unverified vs 100–2,000 ID-verified).
- **Legacy `Sound` + `SoundGroup`**: Simpler one-shot API, but explicitly discouraged by Roblox, lacks `PlaybackRegion` sub-clip slicing, `AudioAnalyzer` verification taps, `AudioTextToSpeech` routing, and modular bus limiting.
- **Individual `.ogg` file per short SFX**: Cleanest direct Asphalt codegen, but burns 20–60 upload quota slots per 1-Week MVP, multiplies moderation wait risk, and increases client preload fetches.

## Consequences

- `AudioController` must expose a clean string-keyed API (e.g., `AudioController.play("ui.click")`) that transparently resolves `AudioSprites.luau` `PlaybackRegion` ranges so game code never manipulates `Wire` graphs or `NumberRange` offsets directly.
- Every local SFX pass runs through `master_audio.py` (two-pass EBU R128 `loudnorm`, 48 kHz mono 3D / stereo 2D `.ogg`, 150 ms silence padding between sprite slices) and iterates via `asphalt sync studio` before human sign-off promotes to `asphalt sync cloud`.
- `AudioPlayer.Asset` (not deprecated hidden `AudioPlayer.AssetId`) must be used everywhere, and `AcousticSimulationEnabled` remains toggleable per emitter if mobile CPU profiling flags dense-world overhead.
