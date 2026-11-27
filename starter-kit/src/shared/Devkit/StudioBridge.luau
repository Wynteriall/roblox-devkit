--!strict

export type BridgeEntry = {
	moduleName: string,
	rawFunctions: { [string]: (...any) -> ...any },
}

local hasGame, runServiceResult = pcall(function()
	return game:GetService("RunService")
end)
local runService: RunService? = if hasGame then runServiceResult else nil

local StudioBridge = {}

local isLiveGameVm = false
local exposedEntries: { BridgeEntry } = {}
local registeredByName: { [string]: boolean } = {}

local function getBridgeContainerAndName(): (Instance?, string)
	if __STUDIO_DEV__ ~= false and runService ~= nil and runService:IsStudio() then
		local replicatedStorage = game:GetService("ReplicatedStorage")
		if runService:IsServer() then
			return replicatedStorage, "__StudioServerBridge"
		end
		return replicatedStorage, "__StudioClientBridge"
	end
	return nil, ""
end

local function ensureBridgeFolder(): Folder?
	if __STUDIO_DEV__ ~= false and runService ~= nil and runService:IsStudio() then
		local parent, folderName = getBridgeContainerAndName()
		if not parent or folderName == "" then
			return nil
		end
		local existing = parent:FindFirstChild(folderName)
		if existing and existing:IsA("Folder") then
			return existing
		end
		local folder = Instance.new("Folder")
		folder.Name = folderName
		folder.Parent = parent
		return folder
	end
	return nil
end

local function findBridgeHook(moduleName: string): BindableFunction?
	if __STUDIO_DEV__ ~= false and runService ~= nil and runService:IsStudio() then
		local parent, folderName = getBridgeContainerAndName()
		if not parent or folderName == "" then
			return nil
		end
		local folder = parent:FindFirstChild(folderName)
		if not folder then
			return nil
		end
		local hook = folder:FindFirstChild(moduleName)
		if hook and hook:IsA("BindableFunction") then
			return hook
		end
	end
	return nil
end

local function registerEntryHook(entry: BridgeEntry): ()
	if __STUDIO_DEV__ ~= false and runService ~= nil and runService:IsStudio() then
		if not isLiveGameVm then
			return
		end
		local folder = ensureBridgeFolder()
		if not folder then
			return
		end
		if registeredByName[entry.moduleName] then
			local existing = folder:FindFirstChild(entry.moduleName)
			if existing and existing:IsA("BindableFunction") then
				return
			end
		end

		local existing = folder:FindFirstChild(entry.moduleName)
		if existing then
			existing:Destroy()
		end

		local hook = Instance.new("BindableFunction")
		hook.Name = entry.moduleName
		hook.OnInvoke = function(methodName: any, ...: any): ...any
			if type(methodName) ~= "string" then
				return nil
			end
			local fn = entry.rawFunctions[methodName]
			if type(fn) ~= "function" then
				warn(
					string.format(
						"[StudioBridge] Unknown method %s.%s",
						entry.moduleName,
						methodName
					)
				)
				return nil
			end
			return fn(...)
		end
		hook.Parent = folder
		registeredByName[entry.moduleName] = true
	end
end

function StudioBridge.markLiveVm(): ()
	if __STUDIO_DEV__ ~= false and runService ~= nil and runService:IsStudio() then
		isLiveGameVm = true
		for _, entry in ipairs(exposedEntries) do
			registerEntryHook(entry)
		end
	end
end

function StudioBridge.isLiveVm(): boolean
	return isLiveGameVm
end

function StudioBridge.expose<T>(moduleName: string, moduleTable: T): T
	if __STUDIO_DEV__ ~= false and runService ~= nil and runService:IsStudio() then
		local tbl = (moduleTable :: any) :: { [string]: any }
		local rawFunctions: { [string]: (...any) -> ...any } = {}

		for key, val in pairs(tbl) do
			if type(key) == "string" and type(val) == "function" then
				local rawFn = val :: (...any) -> ...any
				rawFunctions[key] = rawFn
				tbl[key] = function(...: any): ...any
					if isLiveGameVm then
						return rawFn(...)
					end
					local hook = findBridgeHook(moduleName)
					if hook then
						return hook:Invoke(key, ...)
					end
					return rawFn(...)
				end
			end
		end

		local entry: BridgeEntry = {
			moduleName = moduleName,
			rawFunctions = rawFunctions,
		}
		table.insert(exposedEntries, entry)
		registerEntryHook(entry)
	end

	return moduleTable
end

return StudioBridge
