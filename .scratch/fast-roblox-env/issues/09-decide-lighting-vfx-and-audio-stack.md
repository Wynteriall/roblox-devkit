# Decide the Lighting, VFX, and Audio/SFX stack

Type: grilling
Status: open
Blocked by: 01, 03

## Question

Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research $0 Lighting, VFX, and Audio/SFX pipelines for autonomous Roblox development](./03-lighting-vfx-and-audio-pipelines.md), what exact **Lighting**, **VFX**, and **Audio/SFX** tools, local generators, and Starter Kit modules should we standardize on?

Specifically decide:
1. **Lighting**: Standard lighting preset architecture (`Lighting`, `Atmosphere`, `Sky`, PostEffects, shadow-tiering & client culling) and automated visual verification checklist.
2. **VFX & Juice**: Local \$0 flipbook/particle texture generation workflow (Python Pillow/NumPy vs Blender renders vs procedural shaders) and which Luau VFX/spring/camera-shake modules ship in the Starter Kit.
3. **Audio/SFX**: How we replace the 7-sound `rbxasset://` limitation at \$0 — choosing between CC0 libraries + FFmpeg/Python DSP + Open Cloud upload vs vetted free Creator Store sound banks vs Roblox's new Audio API DSP shaping.
