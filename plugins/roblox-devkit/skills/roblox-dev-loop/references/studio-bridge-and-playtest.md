# `StudioBridge`, `ProfileStore.Mock` & Batched Playtest Patterns

## 1. Cross-VM `StudioBridge` Contract

Studio MCP `execute_luau` runs in a CommandBar/Plugin VM separate from the live `Script` and `LocalScript` VMs. Requiring a service or controller directly inside `execute_luau` loads an uninitialized copy instead of the running game state.

- Call `StudioBridge.markLiveVm()` once at startup inside `src/server/init.server.luau` and `src/client/init.client.luau`.
- Wrap stateful server services and client controllers under the dev guard:
  ```luau
  if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
      return StudioBridge.expose("MyModule", MyModule)
  end
  return MyModule
  ```
- `__StudioServerBridge` (`Server` DataModel) and `__StudioClientBridge` (`Client` DataModel) live in separate VMs; client-created instances do not replicate to `Server`.

## 2. Batched `execute_luau` Playtests

- Combine setup, `task.wait()` steps, and assertions into **1–3 comprehensive scripts** (`Server` and `Client`) instead of chaining tiny single-line `execute_luau` calls.
- Chunk heavy loops (`~1,000` items with `task.wait()`) and keep `.Parent` flushes small so Studio's main thread stays responsive and MCP does not time out.
- When repositioning a player character during automated tests, pivot (`PivotTo`) on the **`Server` DataModel** so server-side distance checks see the updated position immediately without replication lag.

## 3. DataStores & Boundary Assertions

- **`DataService` (`ProfileStore 1.0.3`)**: Automatically routes to `ProfileStore.Mock` during Studio test runs so playtests never pollute live DataStores or require Studio API Services toggles.
- **Exact vs. live thresholds**: Verify exact numeric boundaries (e.g., `20.0%` vs `19.9%`) in deterministic `Frktest` Lune unit tests. During live Studio playtests with active timers or drains, sample with a safe margin around the threshold.
- **Audio placeholders**: Prefer verified Studio-local `rbxasset://sounds/` assets (`bass.wav`, `uuhhh.mp3`, `impact_explosion_03.mp3`, `collide.wav`, `snap.wav`, `action_footsteps_plastic.mp3`, `electronicpingshort.wav`) or Asphalt-synced `.ogg` **Audio Sprites** so playtest console logs stay error-free.
