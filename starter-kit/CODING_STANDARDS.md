# Coding Standards (Review-Only)

Consult this document during `/code-review` or when resolving architectural judgement calls.

## 1. Roblox Reuse Ladder

Before adding new dependencies or custom systems, evaluate in order:
1. **MVP Need**: Does the active **1-Week MVP** actually require this right now?
2. **Existing Devkit / Shared**: Is it already solved in `src/shared/Devkit/` or `src/shared/`?
3. **Native Roblox**: Can a built-in Roblox Service, Instance, Constraint, Layout (`UIListLayout`, `UIFlexItem`), or IAS (`InputContext`/`InputAction`/`InputBinding`) handle it?
4. **Installed Wally Package**: Is it covered by `wally.toml` (`Trove`, `LemonSignal`, `Charm`, `CharmSync`, `Vide`, `VideCharm`, `ProfileStore`)?
5. **Custom `--!strict` Luau**: Write minimal, readable, allocation-safe Luau.

## 2. Module Lifecycle & Dev Guards

- Every Service (`src/server/Services/`) and Controller (`src/client/Controllers/`) exports `Init(registry)` and `Start()`.
- Call `debug.setmemorycategory(moduleName)` inside `Init()`.
- Track connections, instances, and tasks with `Trove` so teardown is deterministic.
- Wrap all Studio-only hooks (`StudioBridge.expose`, `PerfService`, `PerfController`, `UiStoryMounter`, debug triggers) with:
  ```luau
  if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
      ...
  end
  ```
- Never omit `~= false` on `__STUDIO_DEV__` guards (a bare truthiness check evaluates falsy during Studio dev when Darklua has not run).

## 3. UI & Vide 0.4.1 Seams

- Pull colors, typography, radii, and spacing from `src/shared/Devkit/Theme.luau` rather than inline magic numbers.
- Enforce `ScreenInsets.CoreUISafeInsets`, flexbox layouts (`UIListLayout` + `UIFlexItem`), root viewport `UIScale`, and `>= 48x48` logical-pixel touch targets.
- Pair each HUD component with a companion `*.story.luau` **UI Story** compatible with UI Labs and `UiStoryMounter`.
- Never nest `CanvasGroup`s; keep `ZIndexBehavior = Enum.ZIndexBehavior.Sibling` and sizes static.

## 4. Performance Hygiene

- Wrap every `RunService` or polling loop with `PerfMonitor.wrapDt`, `PerfMonitor.wrapNoArg`, or `PerfMonitor.scope` (or justify with `-- perf-ignore: <reason>`).
- Avoid per-frame `:GetDescendants()` and `RaycastParams.new()`; use `CollectionService` tags and module-level `PerfUtil.createExcludeRaycastParams()`.
- Diff-guard frequent attribute writes via `PerfUtil.setAttributeIfChanged()`.
