--!strict
-- MCP viewport preview harness for *.story.luau UI Stories (Studio Edit or Play mode).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Trove = require("@packages/Trove")
local StudioBridge = require("@shared/Devkit/StudioBridge")
local Theme = require("@shared/Devkit/Theme")

local PREVIEW_GUI_NAME = "__DevkitUiStoryPreview"

local UiStoryMounter = {}

local activeTrove = Trove.new()

local function resolveTargetParent(): Instance?
	if RunService:IsRunning() and RunService:IsClient() then
		local player = Players.LocalPlayer
		if player then
			return player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
		end
	end
	return StarterGui
end

function UiStoryMounter.unmount(): ()
	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		activeTrove:Clean()
		local parent = resolveTargetParent()
		if parent then
			local existing = parent:FindFirstChild(PREVIEW_GUI_NAME)
			if existing then
				existing:Destroy()
			end
		end
	end
end

function UiStoryMounter.mount(
	storyModule: ModuleScript,
	controlsOverride: { [string]: any }?
): boolean
	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		UiStoryMounter.unmount()
		local parent = resolveTargetParent()
		if not parent then
			return false
		end

		local gui = Instance.new("ScreenGui")
		gui.Name = PREVIEW_GUI_NAME
		gui.ScreenInsets = Theme.Layout.SafeInsets
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 50
		gui.Parent = parent
		activeTrove:Add(gui)

		local loaded = (require :: any)(storyModule)
		if type(loaded) == "table" and type(loaded.story) == "function" then
			local mergedControls: { [string]: any } = {}
			if type(loaded.controls) == "table" then
				for k, v in pairs(loaded.controls) do
					mergedControls[k] = v
				end
			end
			if controlsOverride then
				for k, v in pairs(controlsOverride) do
					mergedControls[k] = v
				end
			end

			if type(loaded.vide) == "table" and type(loaded.vide.mount) == "function" then
				local cleanup = loaded.vide.mount(function()
					return loaded.story({
						target = gui,
						controls = mergedControls,
					})
				end, gui)
				if type(cleanup) == "function" then
					activeTrove:Add(cleanup)
				end
			else
				local result = loaded.story(gui, mergedControls)
				if typeof(result) == "Instance" then
					result.Parent = gui
				elseif type(result) == "function" then
					activeTrove:Add(result)
				end
			end
			return true
		elseif type(loaded) == "function" then
			local result = loaded(gui, controlsOverride or {})
			if typeof(result) == "Instance" then
				result.Parent = gui
			elseif type(result) == "function" then
				activeTrove:Add(result)
			end
			return true
		end
	end
	return false
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("UiStoryMounter", UiStoryMounter)
end

return UiStoryMounter
