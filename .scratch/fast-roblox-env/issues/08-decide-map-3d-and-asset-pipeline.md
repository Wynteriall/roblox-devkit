# Decide the Map Building, 3D Asset & PBR Material pipeline

Type: grilling
Status: open
Blocked by: 01, 02

## Question

**High-priority decision**: Synthesizing [Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines](./01-roblox-studio-mcp-and-open-cloud-capabilities.md) and [Research $0 open-source 3D modeling, Blender MCP, and Roblox map-building pipelines](./02-open-source-map-building-and-3d-asset-tools.md), what is our canonical \$0 **Map Building, 3D Asset & PBR Material** pipeline for 1-Week MVPs?

Specifically decide:
1. Whether **Blender** (+ Blender MCP and/or headless `bpy` scripts) joins the **Toolchain** and **Connectors**, and which asset classes belong to Blender vs Roblox Studio MCP AI generators vs modular Luau/Lune builders vs scrubbed free Creator Store assets.
2. How modular world layouts are authored, stored, and regenerated (Rojo/Lune `.rbxm`/`.rbxl` builders vs Studio MCP `execute_luau` scripts vs `Terrain` + kitbashing).
3. Which CC0 PBR libraries / procedural material generators and automated asset-upload tool (`Asphalt` / Open Cloud / `upload_image`) feed `MaterialVariant` and `SurfaceAppearance`.
4. Whether any prototype/spike ticket is needed to prove the automated `.fbx`/`.glb` -> Studio import or material workflow before finalizing the Setup Plan.
