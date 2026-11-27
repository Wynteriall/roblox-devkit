--!strict

local roblox = require("@lune/roblox")
local frktest = require("../vendor/frktest/frktest")
local WorldAuditCore = require("../../src/shared/Devkit/WorldAuditCore")

local test = frktest.test
local check = frktest.assert.check

test.suite("WorldAuditCore", function()
	test.case(
		"audits parts, unions, lights, SurfaceGuis, and duplicate MaterialVariants in Lune",
		function()
			local dm = roblox.Instance.new("DataModel")
			local ws = dm:GetService("Workspace")
			local lighting = dm:GetService("Lighting")
			local matSvc = dm:GetService("MaterialService")

			local arena = roblox.Instance.new("Folder")
			arena.Name = "Arena"
			arena.Parent = ws

			local floor = roblox.Instance.new("Part")
			floor.Name = "Floor"
			floor.Anchored = true
			floor.CFrame = roblox.CFrame.new(0, 0, 0)
			floor.Size = roblox.Vector3.new(64, 2, 64)
			floor.Parent = arena

			local att = roblox.Instance.new("Attachment")
			att.Name = "LightMount"
			att.CFrame = roblox.CFrame.new(0, 6, 0)
			att.Parent = floor

			local light = roblox.Instance.new("PointLight")
			light.Shadows = true
			light.Range = 20
			light.Parent = att

			local sg = roblox.Instance.new("SurfaceGui")
			sg.MaxDistance = 0
			sg.PixelsPerStud = 48
			sg.Parent = floor

			local union = roblox.Instance.new("UnionOperation")
			union.Anchored = true
			union.CFrame = roblox.CFrame.new(4, 2, 0)
			union.Parent = arena

			local mv1 = roblox.Instance.new("MaterialVariant")
			mv1.Name = "StoneWall"
			mv1.Parent = matSvc

			local mv2 = roblox.Instance.new("MaterialVariant")
			mv2.Name = "StoneWall2"
			mv2.Parent = matSvc

			local report = WorldAuditCore.runAudit(ws, lighting, matSvc)
			dm:Destroy()

			check.equal(report.parts, 2)
			check.equal(report.unions, 1)
			check.equal(report.lights, 1)
			check.equal(report.shadowLights, 1)
			check.equal(report.unboundedSurfaceGuis, 1)
			check.equal(report.highPpsSurfaceGuis, 1)
			check.equal(#report.duplicateMaterialVariants, 1)
			check.equal(report.overallVerdict, "FAIL")
		end
	)
end)
