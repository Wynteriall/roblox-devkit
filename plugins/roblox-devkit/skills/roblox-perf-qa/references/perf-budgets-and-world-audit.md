# Performance Budgets & Dual-Runtime World Audit Rules

## 1. Multi-Tier `PerfBudget.THRESHOLDS`

| Metric | High PC (`PASS` / `WARN` / `FAIL`) | Low PC & Mobile (`PASS` / `WARN` / `FAIL`) |
| --- | --- | --- |
| Frame Time p50 / p95 *(focused)* | `<= 16.67` / `<= 20.0 ms` (`> 22 / 33.3` Fail) | `<= 22.0` / `<= 28.0 ms` (`> 33.3 / 45.0` Fail) |
| Scene + Shadow Drawcalls | `<= 450` / `> 450` / `> 800` | `<= 300` / `> 300` / `> 600` (Roblox cap `< 1,000`) |
| Scene + Shadow Triangles | `<= 400k` / `> 400k` / `> 800k` | `<= 200k` / `> 200k` / `> 500k` (Roblox cap `< 1M`) |
| UI2D / UI3D Drawcalls | `<= 60` / `> 60` / `> 120` | `<= 40` / `> 40` / `> 80` |
| Client Memory (Live Device) | `<= 1,200` / `> 1,200` / `> 1,800 MB` | `<= 600` / `> 600` / `> 900 MB` |
| Overlapping Lights (All / Shadow) | `<= 6` / `<= 2` (`> 10` / `> 3` Fail) | `<= 6` / `<= 1` (`> 10` / `> 2` Fail) |
| Decor `CastShadow` / `CanQuery` / `CanTouch` | `<= 5%` / `> 5%` / `> 15%` | Same |
| `UnionOperation` / Dup `MaterialVariant` | `0` / — / `> 0` | Same |
| `SurfaceGui` `MaxDistance` / `PixelsPerStud` | `0 < MaxDistance <= 60`, `PixelsPerStud <= 30` | Same |
| Physics Rate (`GetRealPhysicsFPS()`) | `>= 58 Hz` / `< 58` / `< 50 Hz` | `>= 55 Hz` / `< 55` / `< 45 Hz` |
| Worst Script CPU (p95) | `<= 1.0 ms` / `> 1.0` / `> 2.5 ms` | Same |
| Console Errors / Hot-Loop Violations | `0` / — / `> 0` | Same |

## 2. `WorldAuditCore.luau` Lune `0.11.1` vs. Studio Edit Rules

- **`BasePart` position**: `BasePart.Position` throws in Lune `0.11.1`; always read `part.CFrame.Position`.
- **Attachment world positions**: `Attachment.WorldPosition` throws in Lune; compute recursively from parent `BasePart.CFrame * attachment.CFrame`.
- **`MeshPart` properties**: Read `MeshContent` before `pcall` `MeshId`. Wrap `CollisionFidelity` in `pcall` (Lune throws on unset/malformed internal info; Studio Edit mode is authoritative).
- **Lune memory cleanup**: Always call `dm:Destroy()` after inspecting deserialized `.rbxl`/`.rbxm` trees.
- **Unified Lighting**: Check `Lighting.LightingStyle` (`Realistic`/`Soft`) and `Lighting.PrioritizeLightingQuality = true`; never use deprecated `Lighting.Technology`.

## 3. Polish-Without-FPS-Loss Engine Rules

- **Real-time occlusion**: Use fully opaque (`Transparency == 0`) Block `Part` occluder cores behind decorative `MeshPart` trim.
- **Instancing**: Import each modular prop once and duplicate inside Studio with matching `MeshContent` + `MaterialVariant`/`SurfaceAppearance` so Roblox batches drawcalls.
- **Streaming**: Keep `Workspace.StreamingEnabled = false` on compact arenas (`<= ~2,500` parts); enable `StreamingEnabled = true` (`StreamingTargetRadius` `256–512`, `ModelStreamingMode.Atomic` on interactive assemblies) on open worlds. Never nest `Persistent` inside `Atomic`.
- **`CanvasGroup`**: Never nest `CanvasGroup`s, keep `ZIndexBehavior = Enum.ZIndexBehavior.Sibling`, keep sizes static, and use `CanvasGroup` only when fading/tinting composite UI.
