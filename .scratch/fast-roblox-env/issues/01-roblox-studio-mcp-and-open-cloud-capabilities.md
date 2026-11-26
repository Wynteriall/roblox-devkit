# Audit Roblox Studio MCP, built-in AI generators, and Open Cloud asset pipelines

Type: research
Status: claimed

## Question

What exact capabilities, input schemas, limits, and quirks do our installed `Roblox_Studio` MCP tools (`C:/Users/Ivan/.gemini/antigravity/mcp/Roblox_Studio/`), Roblox's built-in Studio AI generators, and Roblox's free Open Cloud APIs / CLI asset-sync tools (such as Asphalt, Tarmac, and `rbxcloud`) provide today?

Specifically investigate against primary sources (local MCP JSON tool schemas, official Roblox Creator Documentation, and tool source repositories):
1. **Studio MCP tool inventory**: Exact capabilities and limitations of `generate_scene`, `generate_mesh`, `generate_procedural_model`, `generate_animation`, `generate_texture`, `generate_material`, `generate_avatar`, `segment_mesh`, `screen_capture`, `video_capture`, `character_navigation`, `user_mouse_input`, `user_keyboard_input`, `open_cloud_invoke`, `upload_image`, `search_asset`, `insert_asset`, `save_place`, and `list_roblox_skills`/`get_roblox_skill`. Also note whether `Roblox_Studio` vs `roblox-dev_studio` in `~/.gemini/antigravity/mcp/` are duplicates or distinct servers.
2. **Visual capture fix**: Why `screen_capture` in Play mode previously produced dark 3D viewports in `roblox-game`, what `screen_capture` vs `video_capture` parameters exist, and what reliable patterns work for Edit-mode and Play-mode visual verification.
3. **\$0 automated asset upload & sync**: How free Roblox Open Cloud API keys + `Asphalt` (or `open_cloud_invoke` / `upload_image` / `rbxcloud`) automate uploading images, PBR textures, meshes, and audio from disk without manual Studio clicks — including current Roblox free-tier rate/quota/privacy constraints.
