--!strict
-- Live Studio Edit-Mode World Audit runner (execute via Studio MCP execute_luau).

local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:FindFirstChild("Shared")
local Devkit = if Shared then Shared:FindFirstChild("Devkit") else nil
local coreModule = if Devkit then Devkit:FindFirstChild("WorldAuditCore") else nil
assert(
	coreModule and coreModule:IsA("ModuleScript"),
	"Missing ReplicatedStorage.Shared.Devkit.WorldAuditCore - ensure Rojo synced first"
)

local WorldAuditCore = require(coreModule)
local report = WorldAuditCore.runAudit(workspace, Lighting, MaterialService)
local formatted = WorldAuditCore.formatReport(report)
print(formatted)
return formatted
