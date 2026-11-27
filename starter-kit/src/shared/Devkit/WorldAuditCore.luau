--!strict
-- Dual-runtime (Lune 0.11.1 + Studio Edit) static World Audit rulebook.

local PerfBudget = require("./PerfBudget")

export type ZoneAuditSummary = {
	name: string,
	totalParts: number,
	meshParts: number,
	unions: number,
	unanchoredParts: number,
	semiTransparentParts: number,
	decorParts: number,
	decorShadowCasters: number,
	decorCanQuery: number,
	decorCanTouch: number,
	totalLights: number,
	shadowLights: number,
	maxOverlapLights: number,
	maxOverlapShadowLights: number,
	surfaceGuis: number,
	unboundedSurfaceGuis: number,
	highPpsSurfaceGuis: number,
	particleEmitters: number,
	particleRateSum: number,
	checks: { PerfBudget.BudgetCheck },
}

export type StationProbeResult = {
	id: string,
	position: PerfBudget.Point3,
	totalLights: number,
	shadowLights: number,
	verdict: PerfBudget.BudgetVerdict,
}

export type WorldAuditReport = {
	parts: number,
	meshParts: number,
	unions: number,
	unanchoredParts: number,
	semiTransparentParts: number,
	lights: number,
	shadowLights: number,
	surfaceGuis: number,
	unboundedSurfaceGuis: number,
	highPpsSurfaceGuis: number,
	particleEmitters: number,
	particleRateSum: number,
	decorParts: number,
	decorShadowCasters: number,
	decorCanQuery: number,
	decorCanTouch: number,
	lightingStyle: string,
	prioritizeLightingQuality: boolean,
	materialVariantCount: number,
	duplicateMaterialVariants: { string },
	collisionFidelityChecked: number,
	meshAssetsInspected: number,
	maxOverlapLights: number,
	maxOverlapShadowLights: number,
	stationProbes: { StationProbeResult },
	zones: { ZoneAuditSummary },
	globalChecks: { PerfBudget.BudgetCheck },
	overallVerdict: PerfBudget.BudgetVerdict,
}

local INTERACTABLE_ATTRS = {
	"IsInteractable",
	"IsTrigger",
	"IsObstacle",
	"PerfBenchmarkStation",
}

local WorldAuditCore = {}

local function safeGetAttribute(inst: any, attrName: string): any
	local ok, val = pcall(function()
		return inst:GetAttribute(attrName)
	end)
	if ok then
		return val
	end
	return nil
end

local function safeIsInteractable(part: any): boolean
	for _, attrName in ipairs(INTERACTABLE_ATTRS) do
		if safeGetAttribute(part, attrName) == true then
			return true
		end
	end
	local ok, hasInteractChild = pcall(function()
		return part:FindFirstChildOfClass("ProximityPrompt") ~= nil
			or part:FindFirstChildOfClass("ClickDetector") ~= nil
	end)
	return ok and hasInteractChild == true
end

local function computeAttachmentWorldCFrame(inst: any): any
	local parent = inst.Parent
	if not parent then
		return nil
	end
	if parent:IsA("BasePart") then
		return parent.CFrame * inst.CFrame
	end
	if parent:IsA("Attachment") then
		local parentCf = computeAttachmentWorldCFrame(parent)
		if parentCf then
			return parentCf * inst.CFrame
		end
	end
	return nil
end

local function getLightWorldPoint(light: any): PerfBudget.Point3?
	local parent = light.Parent
	if not parent then
		return nil
	end
	if parent:IsA("BasePart") then
		local pos = parent.CFrame.Position
		return { x = pos.X, y = pos.Y, z = pos.Z }
	elseif parent:IsA("Attachment") then
		local worldCf = computeAttachmentWorldCFrame(parent)
		if worldCf then
			local pos = worldCf.Position
			return { x = pos.X, y = pos.Y, z = pos.Z }
		end
	end
	return nil
end

local function readMeshIdentifier(meshPart: any): string?
	local okContent, contentVal = pcall(function()
		return meshPart.MeshContent
	end)
	if okContent and contentVal ~= nil then
		return tostring(contentVal)
	end
	local okId, idVal = pcall(function()
		return meshPart.MeshId
	end)
	if okId and idVal ~= nil then
		return tostring(idVal)
	end
	return nil
end

local function auditContainer(
	name: string,
	container: any,
	globalLights: { PerfBudget.LightDescriptor }?
): (
	ZoneAuditSummary,
	{ PerfBudget.LightDescriptor },
	number,
	number,
	PerfBudget.Point3?,
	PerfBudget.Point3?
)
	local t = PerfBudget.THRESHOLDS
	local totalParts = 0
	local meshParts = 0
	local unions = 0
	local unanchoredParts = 0
	local semiTransparentParts = 0
	local decorParts = 0
	local decorShadowCasters = 0
	local decorCanQuery = 0
	local decorCanTouch = 0
	local totalLights = 0
	local shadowLights = 0
	local surfaceGuis = 0
	local unboundedSurfaceGuis = 0
	local highPpsSurfaceGuis = 0
	local particleEmitters = 0
	local particleRateSum = 0
	local collisionFidelityChecked = 0
	local meshAssetsInspected = 0

	local localLights: { PerfBudget.LightDescriptor } = {}
	local minX: number? = nil
	local minY: number? = nil
	local minZ: number? = nil
	local maxX: number? = nil
	local maxY: number? = nil
	local maxZ: number? = nil

	for _, desc in ipairs(container:GetDescendants()) do
		if desc:IsA("UnionOperation") then
			unions += 1
		end
		if desc:IsA("BasePart") then
			totalParts += 1
			local pos = desc.CFrame.Position
			if minX == nil or pos.X < minX then
				minX = pos.X
			end
			if minY == nil or pos.Y < minY then
				minY = pos.Y
			end
			if minZ == nil or pos.Z < minZ then
				minZ = pos.Z
			end
			if maxX == nil or pos.X > maxX then
				maxX = pos.X
			end
			if maxY == nil or pos.Y > maxY then
				maxY = pos.Y
			end
			if maxZ == nil or pos.Z > maxZ then
				maxZ = pos.Z
			end

			if not desc.Anchored then
				unanchoredParts += 1
			end
			if desc.Transparency > 0.01 and desc.Transparency < 0.99 then
				semiTransparentParts += 1
			end
			if not desc.CanCollide and not safeIsInteractable(desc) then
				decorParts += 1
				if desc.CastShadow then
					decorShadowCasters += 1
				end
				if desc.CanQuery then
					decorCanQuery += 1
				end
				if desc.CanTouch then
					decorCanTouch += 1
				end
			end

			if desc:IsA("MeshPart") then
				meshParts += 1
				local meshRef = readMeshIdentifier(desc)
				if meshRef ~= nil and meshRef ~= "" then
					meshAssetsInspected += 1
				end
				local okCf = pcall(function()
					return desc.CollisionFidelity
				end)
				if okCf then
					collisionFidelityChecked += 1
				end
			end
		elseif desc:IsA("PointLight") or desc:IsA("SpotLight") or desc:IsA("SurfaceLight") then
			totalLights += 1
			if desc.Shadows then
				shadowLights += 1
			end
			local lp = getLightWorldPoint(desc)
			if lp then
				local kind: PerfBudget.LightKind = if desc:IsA("PointLight")
					then "PointLight"
					elseif desc:IsA("SurfaceLight") then "SurfaceLight"
					else "SpotLight"
				local entry: PerfBudget.LightDescriptor = {
					x = lp.x,
					y = lp.y,
					z = lp.z,
					range = desc.Range,
					shadows = desc.Shadows,
					kind = kind,
					enabled = desc.Enabled,
				}
				table.insert(localLights, entry)
			end
		elseif desc:IsA("SurfaceGui") then
			surfaceGuis += 1
			if desc.MaxDistance <= 0 or desc.MaxDistance > t.SurfaceGuiMaxDistanceStuds then
				unboundedSurfaceGuis += 1
			end
			if desc.PixelsPerStud > t.SurfaceGuiMaxPixelsPerStud then
				highPpsSurfaceGuis += 1
			end
		elseif desc:IsA("ParticleEmitter") then
			particleEmitters += 1
			if desc.Enabled then
				particleRateSum += desc.Rate
			end
		end
	end

	local overlapLightsSource = globalLights or localLights
	local maxOvAll = 0
	local maxOvShad = 0
	local minPt: PerfBudget.Point3? = if minX
			and minY
			and minZ
		then { x = minX, y = minY, z = minZ }
		else nil
	local maxPt: PerfBudget.Point3? = if maxX
			and maxY
			and maxZ
		then { x = maxX, y = maxY, z = maxZ }
		else nil

	if minPt and maxPt and #overlapLightsSource > 0 then
		local gridMinX = math.floor(minPt.x / 10) * 10
		local gridMaxX = math.ceil(maxPt.x / 10) * 10
		local gridMinZ = math.floor(minPt.z / 10) * 10
		local gridMaxZ = math.ceil(maxPt.z / 10) * 10
		local stepX = math.max(10, math.ceil((gridMaxX - gridMinX) / 200))
		local stepZ = math.max(10, math.ceil((gridMaxZ - gridMinZ) / 200))
		for px = gridMinX, gridMaxX, stepX do
			for pz = gridMinZ, gridMaxZ, stepZ do
				local ov =
					PerfBudget.evaluateLightOverlap({ x = px, y = 5, z = pz }, overlapLightsSource)
				if
					ov.totalLights > maxOvAll
					or (ov.totalLights == maxOvAll and ov.shadowLights > maxOvShad)
				then
					maxOvAll = ov.totalLights
					maxOvShad = ov.shadowLights
				end
			end
		end
	end

	local checks = PerfBudget.evaluateWorldAuditBudgets({
		zoneName = name,
		totalParts = totalParts,
		decorShadowCasters = decorShadowCasters,
		decorParts = decorParts,
		decorCanQuery = decorCanQuery,
		decorCanTouch = decorCanTouch,
		totalLights = totalLights,
		shadowLights = shadowLights,
		maxOverlapLights = maxOvAll,
		maxOverlapShadowLights = maxOvShad,
		surfaceGuis = surfaceGuis,
		unboundedSurfaceGuis = unboundedSurfaceGuis,
		highPpsSurfaceGuis = highPpsSurfaceGuis,
		unionOperations = unions,
		particleRatePerSec = particleRateSum,
	})

	local summary: ZoneAuditSummary = {
		name = name,
		totalParts = totalParts,
		meshParts = meshParts,
		unions = unions,
		unanchoredParts = unanchoredParts,
		semiTransparentParts = semiTransparentParts,
		decorParts = decorParts,
		decorShadowCasters = decorShadowCasters,
		decorCanQuery = decorCanQuery,
		decorCanTouch = decorCanTouch,
		totalLights = totalLights,
		shadowLights = shadowLights,
		maxOverlapLights = maxOvAll,
		maxOverlapShadowLights = maxOvShad,
		surfaceGuis = surfaceGuis,
		unboundedSurfaceGuis = unboundedSurfaceGuis,
		highPpsSurfaceGuis = highPpsSurfaceGuis,
		particleEmitters = particleEmitters,
		particleRateSum = particleRateSum,
		checks = checks,
	}

	return summary, localLights, collisionFidelityChecked, meshAssetsInspected, minPt, maxPt
end

function WorldAuditCore.runAudit(
	workspaceRoot: any,
	lightingService: any?,
	materialService: any?
): WorldAuditReport
	local rootSummary, allLights, cfChecked, meshInspected =
		auditContainer("Workspace", workspaceRoot, nil)

	local styleStr = "Unknown"
	local prioritizeLightingQuality = true
	if lightingService then
		local okStyle, valStyle = pcall(function()
			return tostring(lightingService.LightingStyle)
		end)
		if okStyle and valStyle then
			styleStr = valStyle
		end
		local okPlq, valPlq = pcall(function()
			return (lightingService :: any).PrioritizeLightingQuality
		end)
		if okPlq and type(valPlq) == "boolean" then
			prioritizeLightingQuality = valPlq
		end
	end

	local matNames: { string } = {}
	if materialService then
		for _, d in ipairs(materialService:GetDescendants()) do
			if d:IsA("MaterialVariant") then
				table.insert(matNames, d.Name)
			end
		end
	end
	local duplicateVariants = PerfBudget.findDuplicateMaterialVariants(matNames)

	local hasWorldContent = rootSummary.totalParts > 0 or rootSummary.totalLights > 0
	local globalChecks = PerfBudget.evaluateGlobalWorldBudgets({
		duplicateMaterialVariants = #duplicateVariants,
		prioritizeLightingQuality = if hasWorldContent then prioritizeLightingQuality else true,
		totalUnionOperations = rootSummary.unions,
		totalUnboundedSurfaceGuis = rootSummary.unboundedSurfaceGuis,
		totalHighPpsSurfaceGuis = rootSummary.highPpsSurfaceGuis,
	})

	local zones: { ZoneAuditSummary } = {}
	for _, child in ipairs(workspaceRoot:GetChildren()) do
		if child:IsA("Folder") and string.sub(child.Name, 1, 2) ~= "__" then
			local zSummary = auditContainer(child.Name, child, allLights)
			table.insert(zones, zSummary)
		end
	end

	local stationProbes: { StationProbeResult } = {}
	local t = PerfBudget.THRESHOLDS
	for _, desc in ipairs(workspaceRoot:GetDescendants()) do
		if
			desc:IsA("BasePart")
			and safeGetAttribute(desc, PerfBudget.BENCHMARK_STATION_ATTR) == true
		then
			local idAttr = safeGetAttribute(desc, "StationId")
			local idStr = if type(idAttr) == "string" and idAttr ~= "" then idAttr else desc.Name
			local p = desc.CFrame.Position
			local probePt: PerfBudget.Point3 = { x = p.X, y = p.Y + 1.5, z = p.Z }
			local ov = PerfBudget.evaluateLightOverlap(probePt, allLights)
			local verdict: PerfBudget.BudgetVerdict = if ov.totalLights > t.OverlapLightsFail
					or ov.shadowLights > t.HighPcOverlapShadowLightsFail
				then "FAIL"
				elseif
					ov.totalLights > t.OverlapLightsWarn
					or ov.shadowLights > t.HighPcOverlapShadowLightsWarn
				then "WARN"
				else "PASS"
			table.insert(stationProbes, {
				id = idStr,
				position = probePt,
				totalLights = ov.totalLights,
				shadowLights = ov.shadowLights,
				verdict = verdict,
			})
		end
	end

	local allChecks: { PerfBudget.BudgetCheck } = {}
	for _, chk in ipairs(globalChecks) do
		table.insert(allChecks, chk)
	end
	for _, chk in ipairs(rootSummary.checks) do
		table.insert(allChecks, chk)
	end
	for _, z in ipairs(zones) do
		for _, chk in ipairs(z.checks) do
			table.insert(allChecks, chk)
		end
	end
	local overall: PerfBudget.BudgetVerdict = PerfBudget.summarizeOverallVerdict(allChecks)

	return {
		parts = rootSummary.totalParts,
		meshParts = rootSummary.meshParts,
		unions = rootSummary.unions,
		unanchoredParts = rootSummary.unanchoredParts,
		semiTransparentParts = rootSummary.semiTransparentParts,
		lights = rootSummary.totalLights,
		shadowLights = rootSummary.shadowLights,
		surfaceGuis = rootSummary.surfaceGuis,
		unboundedSurfaceGuis = rootSummary.unboundedSurfaceGuis,
		highPpsSurfaceGuis = rootSummary.highPpsSurfaceGuis,
		particleEmitters = rootSummary.particleEmitters,
		particleRateSum = rootSummary.particleRateSum,
		decorParts = rootSummary.decorParts,
		decorShadowCasters = rootSummary.decorShadowCasters,
		decorCanQuery = rootSummary.decorCanQuery,
		decorCanTouch = rootSummary.decorCanTouch,
		lightingStyle = styleStr,
		prioritizeLightingQuality = prioritizeLightingQuality,
		materialVariantCount = #matNames,
		duplicateMaterialVariants = duplicateVariants,
		collisionFidelityChecked = cfChecked,
		meshAssetsInspected = meshInspected,
		maxOverlapLights = rootSummary.maxOverlapLights,
		maxOverlapShadowLights = rootSummary.maxOverlapShadowLights,
		stationProbes = stationProbes,
		zones = zones,
		globalChecks = globalChecks,
		overallVerdict = overall,
	}
end

function WorldAuditCore.formatReport(report: WorldAuditReport): string
	local lines: { string } = {
		string.format("=== WORLD AUDIT [%s] ===", report.overallVerdict),
		string.format(
			"Lighting: Style=%s | PrioritizeLightingQuality=%s | MaterialVariants=%d (dup=%d)",
			report.lightingStyle,
			tostring(report.prioritizeLightingQuality),
			report.materialVariantCount,
			#report.duplicateMaterialVariants
		),
		string.format(
			"Totals: Parts=%d (Mesh=%d, CFChecked=%d, Unions=%d, Unanchored=%d) | Lights=%d (Shadow=%d, MaxOverlap=%d/%d) | SurfaceGuis=%d (Unbounded=%d, HighPPS=%d)",
			report.parts,
			report.meshParts,
			report.collisionFidelityChecked,
			report.unions,
			report.unanchoredParts,
			report.lights,
			report.shadowLights,
			report.maxOverlapLights,
			report.maxOverlapShadowLights,
			report.surfaceGuis,
			report.unboundedSurfaceGuis,
			report.highPpsSurfaceGuis
		),
		PerfBudget.formatBudgetChecks(report.globalChecks),
	}

	for _, z in ipairs(report.zones) do
		table.insert(
			lines,
			string.format(
				"--- Zone %s: Parts=%d Lights=%d (%d shad) MaxOverlap=%d/%d ---",
				z.name,
				z.totalParts,
				z.totalLights,
				z.shadowLights,
				z.maxOverlapLights,
				z.maxOverlapShadowLights
			)
		)
		table.insert(lines, PerfBudget.formatBudgetChecks(z.checks))
	end

	for _, probe in ipairs(report.stationProbes) do
		table.insert(
			lines,
			string.format(
				"  Station [%s] %s @ (%.1f, %.1f, %.1f): %d lights (%d shadow)",
				probe.verdict,
				probe.id,
				probe.position.x,
				probe.position.y,
				probe.position.z,
				probe.totalLights,
				probe.shadowLights
			)
		)
	end

	return table.concat(lines, "\n")
end

return WorldAuditCore
