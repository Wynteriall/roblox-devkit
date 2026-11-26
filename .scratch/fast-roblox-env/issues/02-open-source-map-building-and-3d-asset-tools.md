# Research $0 open-source 3D modeling, Blender MCP, and Roblox map-building pipelines

Type: research
Status: claimed

## Question

**High-priority pillar**: What \$0 open-source local tools, Connectors, and Roblox workflows let Antigravity build rich, atmospheric, non-blocky 3D maps and modular architecture kits fast enough for a 1-Week MVP without manual GUI grinding?

Investigate against primary sources (official repos, Blender/Roblox docs, Lune docs):
1. **Blender + Blender MCP / Headless `bpy`**: Best maintained open-source Blender MCP servers (and headless `blender --background --python` workflows) for procedural/modular prop and architecture generation, UV unwrapping, PBR baking, LOD/triangle decimation, and automated `.fbx`/`.glb` export configured cleanly for Roblox Studio (units/scale, pivots, vertex limits, `SurfaceAppearance`, custom collision hulls).
2. **Modular & Procedural Map Assembly in Roblox**: Comparing (a) Studio MCP `execute_luau` modular kitbashing builders, (b) **Lune (`@lune/roblox`)** offline `.rbxl`/`.rbxm` generation/composition, (c) Roblox `Terrain` voxel sculpting + procedural placement, and (d) Studio MCP built-in `generate_scene`/`generate_mesh`/`generate_procedural_model` — where each excels and where each breaks down.
3. **Free CC0 PBR Textures & Materials**: Best strictly \$0 CC0 sources and local procedural material tools (AmbientCG, Poly Haven, Blender procedural nodes, Material Maker, Python PBR map generators) plus Roblox `MaterialVariant` and `SurfaceAppearance` constraints (resolution limits, tiling, memory footprint).
4. **Other high-leverage open-source 3D/level tools**: Any free open-source level/terrain/kitbashing tools (e.g., TrenchBroom, Gaea Community/World Machine alternatives, LDTK/grid layouts, Houdini-free procedural geometry nodes in Blender) that export cleanly to Roblox and are genuinely automatable by an AI agent.
