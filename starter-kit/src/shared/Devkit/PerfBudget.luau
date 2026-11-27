--!strict

export type BudgetVerdict = "PASS" | "WARN" | "FAIL"
export type QualityTier = "HighPC" | "LowPC" | "Mobile"

export type FrameTierThresholds = {
	p50Warn: number,
	p50Fail: number,
	p95Warn: number,
	p95Fail: number,
	p99Warn: number,
	p99Fail: number,
}

export type Point3 = {
	x: number,
	y: number,
	z: number,
}

export type SampleStats = {
	count: number,
	avg: number,
	min: number,
	max: number,
	p50: number,
	p95: number,
	p99: number,
	stddev: number,
	over16ms: number,
	over33ms: number,
}

export type LightKind = "PointLight" | "SurfaceLight" | "SpotLight"

export type LightDescriptor = {
	x: number,
	y: number,
	z: number,
	range: number,
	shadows: boolean,
	kind: LightKind,
	enabled: boolean,
}

export type LightOverlapResult = {
	totalLights: number,
	shadowLights: number,
	pointLights: number,
	surfaceLights: number,
	spotLights: number,
}

export type BenchmarkStationSpec = {
	id: string,
	title: string,
	position: Point3,
	lookTarget: Point3,
	sweepDeg: number,
}

export type BudgetCheck = {
	metric: string,
	actual: number,
	unit: string,
	warnThreshold: number,
	failThreshold: number,
	verdict: BudgetVerdict,
	note: string,
}

export type StationBudgetInput = {
	qualityTier: QualityTier?,
	frameMsP50: number,
	frameMsP95: number,
	frameMsP99: number,
	frameJitterStdMs: number,
	renderGpuMsAvg: number?,
	sceneDrawcallsAvg: number?,
	shadowsDrawcallsAvg: number?,
	sceneTrianglesAvg: number?,
	shadowsTrianglesAvg: number?,
	ui3dDrawcallsAvg: number?,
	memoryTotalMbAvg: number?,
	overlappingLights: number,
	overlappingShadowLights: number,
	worstScriptMsP95: number,
	worstScriptName: string,
}

export type WorldAuditBudgetInput = {
	zoneName: string,
	totalParts: number,
	decorShadowCasters: number,
	decorParts: number,
	decorCanQuery: number?,
	decorCanTouch: number?,
	totalLights: number,
	shadowLights: number,
	maxOverlapLights: number,
	maxOverlapShadowLights: number,
	surfaceGuis: number,
	unboundedSurfaceGuis: number?,
	highPpsSurfaceGuis: number?,
	unionOperations: number?,
	particleRatePerSec: number,
}

export type ModuleAuditBudgetInput = {
	moduleName: string,
	totalParts: number,
	totalLights: number,
	shadowLights: number,
	semiTransparentParts: number,
	unionOperations: number?,
}

export type GlobalWorldAuditInput = {
	duplicateMaterialVariants: number,
	prioritizeLightingQuality: boolean,
	totalUnionOperations: number,
	totalUnboundedSurfaceGuis: number,
	totalHighPpsSurfaceGuis: number?,
}

export type MetricDelta = {
	metric: string,
	before: number,
	after: number,
	delta: number,
	pctChange: number,
	improved: boolean,
}

local PerfBudget = {}

PerfBudget.THRESHOLDS = {
	FrameP50WarnMs = 16.67,
	FrameP50FailMs = 22.0,
	FrameP95WarnMs = 20.0,
	FrameP95FailMs = 33.33,
	FrameP99WarnMs = 28.0,
	FrameP99FailMs = 50.0,
	LowTierFrameP50WarnMs = 22.0,
	LowTierFrameP50FailMs = 33.33,
	LowTierFrameP95WarnMs = 28.0,
	LowTierFrameP95FailMs = 45.0,
	LowTierFrameP99WarnMs = 38.0,
	LowTierFrameP99FailMs = 60.0,
	FrameJitterWarnMs = 3.0,
	FrameJitterFailMs = 6.0,
	GpuFrameWarnMs = 14.0,
	GpuFrameFailMs = 20.0,
	HighPcSceneDrawcallsWarn = 450,
	HighPcSceneDrawcallsFail = 800,
	LowTierSceneDrawcallsWarn = 300,
	LowTierSceneDrawcallsFail = 600,
	HighPcTrianglesWarn = 400_000,
	HighPcTrianglesFail = 800_000,
	LowTierTrianglesWarn = 200_000,
	LowTierTrianglesFail = 500_000,
	HighPcUiDrawcallsWarn = 60,
	HighPcUiDrawcallsFail = 120,
	LowTierUiDrawcallsWarn = 40,
	LowTierUiDrawcallsFail = 80,
	HighPcMemoryWarnMb = 1200,
	HighPcMemoryFailMb = 1800,
	LowTierMemoryWarnMb = 600,
	LowTierMemoryFailMb = 900,
	OverlapLightsWarn = 6,
	OverlapLightsFail = 10,
	HighPcOverlapShadowLightsWarn = 2,
	HighPcOverlapShadowLightsFail = 3,
	LowTierOverlapShadowLightsWarn = 1,
	LowTierOverlapShadowLightsFail = 2,
	ScriptCpuP95WarnMs = 1.0,
	ScriptCpuP95FailMs = 2.5,
	DecorShadowRatioWarnPct = 5,
	DecorShadowRatioFailPct = 15,
	DecorQueryRatioWarnPct = 5,
	DecorQueryRatioFailPct = 15,
	DecorTouchRatioWarnPct = 5,
	DecorTouchRatioFailPct = 15,
	SurfaceGuiMaxDistanceStuds = 60,
	SurfaceGuiMaxPixelsPerStud = 30,
	UnboundedSurfaceGuisWarn = 0,
	UnboundedSurfaceGuisFail = 5,
	HighPpsSurfaceGuisWarn = 0,
	HighPpsSurfaceGuisFail = 5,
	UnionOperationsFail = 0,
	DuplicateMaterialVariantsFail = 0,
	PhysicsFpsWarnHz = 58,
	PhysicsFpsFailHz = 50,
	LowTierPhysicsFpsWarnHz = 55,
	LowTierPhysicsFpsFailHz = 45,
	ModulePartBudgetWarn = 180,
	ModulePartBudgetFail = 300,
	ModuleLightsWarn = 6,
	ModuleLightsFail = 10,
	ModuleShadowLightsWarn = 2,
	ModuleShadowLightsFail = 3,
	ModuleSemiTransparentWarn = 12,
	ModuleSemiTransparentFail = 25,
}

PerfBudget.PERF_REMOTE_NAME = "DevkitPerfRemote"
PerfBudget.BENCHMARK_STATION_ATTR = "PerfBenchmarkStation"

local stations: { BenchmarkStationSpec } = {}
PerfBudget.BenchmarkStations = stations

function PerfBudget.registerStation(spec: BenchmarkStationSpec): ()
	for i, existing in ipairs(stations) do
		if existing.id == spec.id then
			stations[i] = spec
			return
		end
	end
	table.insert(stations, spec)
end

function PerfBudget.getStationById(id: string): BenchmarkStationSpec?
	for _, spec in ipairs(stations) do
		if spec.id == id then
			return spec
		end
	end
	return nil
end

function PerfBudget.makeStationSpecFromPosLook(
	id: string,
	title: string,
	pos: Point3,
	lookDir: Point3,
	sweepDeg: number?
): BenchmarkStationSpec
	local mag = math.sqrt(lookDir.x * lookDir.x + lookDir.y * lookDir.y + lookDir.z * lookDir.z)
	local dx = if mag > 1e-4 then lookDir.x / mag else 0
	local dy = if mag > 1e-4 then lookDir.y / mag else 0
	local dz = if mag > 1e-4 then lookDir.z / mag else -1
	return {
		id = id,
		title = title,
		position = pos,
		lookTarget = {
			x = pos.x + dx * 40,
			y = pos.y + 1.5 + dy * 40,
			z = pos.z + dz * 40,
		},
		sweepDeg = if sweepDeg ~= nil then sweepDeg else 0,
	}
end

function PerfBudget.fpsFromMs(ms: number): number
	if ms <= 1e-4 then
		return 0
	end
	return 1000 / ms
end

local function percentileSorted(sorted: { number }, p: number): number
	local n = #sorted
	if n == 0 then
		return 0
	end
	if n == 1 then
		return sorted[1]
	end
	local clampedP = math.clamp(p, 0, 1)
	local rank = clampedP * (n - 1) + 1
	local lo = math.floor(rank)
	local hi = math.ceil(rank)
	if lo == hi then
		return sorted[lo]
	end
	local frac = rank - lo
	return sorted[lo] + (sorted[hi] - sorted[lo]) * frac
end

function PerfBudget.computeSampleStats(samples: { number }): SampleStats
	local n = #samples
	if n == 0 then
		return {
			count = 0,
			avg = 0,
			min = 0,
			max = 0,
			p50 = 0,
			p95 = 0,
			p99 = 0,
			stddev = 0,
			over16ms = 0,
			over33ms = 0,
		}
	end

	local sorted = table.create(n) :: { number }
	local sum = 0
	local over16 = 0
	local over33 = 0

	for i = 1, n do
		local v = samples[i]
		sorted[i] = v
		sum += v
		if v > 16.67 then
			over16 += 1
		end
		if v > 33.33 then
			over33 += 1
		end
	end

	table.sort(sorted)
	local avg = sum / n

	local sqSum = 0
	for i = 1, n do
		local diff = sorted[i] - avg
		sqSum += diff * diff
	end
	local stddev = math.sqrt(sqSum / n)

	return {
		count = n,
		avg = avg,
		min = sorted[1],
		max = sorted[n],
		p50 = percentileSorted(sorted, 0.50),
		p95 = percentileSorted(sorted, 0.95),
		p99 = percentileSorted(sorted, 0.99),
		stddev = stddev,
		over16ms = over16,
		over33ms = over33,
	}
end

function PerfBudget.evaluateLightOverlap(
	probePos: Point3,
	lights: { LightDescriptor }
): LightOverlapResult
	local total = 0
	local shadows = 0
	local pointCount = 0
	local surfaceCount = 0
	local spotCount = 0

	for _, light in ipairs(lights) do
		if light.enabled and light.range > 0 then
			local dx = probePos.x - light.x
			local dy = probePos.y - light.y
			local dz = probePos.z - light.z
			local distSq = dx * dx + dy * dy + dz * dz
			if distSq <= light.range * light.range then
				total += 1
				if light.shadows then
					shadows += 1
				end
				if light.kind == "PointLight" then
					pointCount += 1
				elseif light.kind == "SurfaceLight" then
					surfaceCount += 1
				elseif light.kind == "SpotLight" then
					spotCount += 1
				end
			end
		end
	end

	return {
		totalLights = total,
		shadowLights = shadows,
		pointLights = pointCount,
		surfaceLights = surfaceCount,
		spotLights = spotCount,
	}
end

local function makeUpperBoundCheck(
	metric: string,
	actual: number,
	unit: string,
	warnThreshold: number,
	failThreshold: number,
	note: string
): BudgetCheck
	local verdict: BudgetVerdict = "PASS"
	if actual > failThreshold then
		verdict = "FAIL"
	elseif actual > warnThreshold then
		verdict = "WARN"
	end
	return {
		metric = metric,
		actual = actual,
		unit = unit,
		warnThreshold = warnThreshold,
		failThreshold = failThreshold,
		verdict = verdict,
		note = note,
	}
end

function PerfBudget.getFrameThresholds(tier: QualityTier?): FrameTierThresholds
	local t = PerfBudget.THRESHOLDS
	if tier == "LowPC" or tier == "Mobile" then
		return {
			p50Warn = t.LowTierFrameP50WarnMs,
			p50Fail = t.LowTierFrameP50FailMs,
			p95Warn = t.LowTierFrameP95WarnMs,
			p95Fail = t.LowTierFrameP95FailMs,
			p99Warn = t.LowTierFrameP99WarnMs,
			p99Fail = t.LowTierFrameP99FailMs,
		}
	end
	return {
		p50Warn = t.FrameP50WarnMs,
		p50Fail = t.FrameP50FailMs,
		p95Warn = t.FrameP95WarnMs,
		p95Fail = t.FrameP95FailMs,
		p99Warn = t.FrameP99WarnMs,
		p99Fail = t.FrameP99FailMs,
	}
end

function PerfBudget.evaluateStationBudgets(input: StationBudgetInput): { BudgetCheck }
	local t = PerfBudget.THRESHOLDS
	local isLowTier = input.qualityTier == "LowPC" or input.qualityTier == "Mobile"
	local ft = PerfBudget.getFrameThresholds(input.qualityTier)
	local tierLabel = input.qualityTier or "HighPC"
	local shadOverlapWarn = if isLowTier
		then t.LowTierOverlapShadowLightsWarn
		else t.HighPcOverlapShadowLightsWarn
	local shadOverlapFail = if isLowTier
		then t.LowTierOverlapShadowLightsFail
		else t.HighPcOverlapShadowLightsFail

	local checks: { BudgetCheck } = {
		makeUpperBoundCheck(
			"FrameTime p50",
			input.frameMsP50,
			"ms",
			ft.p50Warn,
			ft.p50Fail,
			string.format("%s target <= %.2f ms", tierLabel, ft.p50Warn)
		),
		makeUpperBoundCheck(
			"FrameTime p95",
			input.frameMsP95,
			"ms",
			ft.p95Warn,
			ft.p95Fail,
			string.format("%s smooth pacing <= %.2f ms", tierLabel, ft.p95Warn)
		),
		makeUpperBoundCheck(
			"FrameTime p99 (1% low)",
			input.frameMsP99,
			"ms",
			ft.p99Warn,
			ft.p99Fail,
			"Avoid noticeable stutter spikes"
		),
		makeUpperBoundCheck(
			"FrameTime Jitter (stddev)",
			input.frameJitterStdMs,
			"ms",
			t.FrameJitterWarnMs,
			t.FrameJitterFailMs,
			"High jitter causes camera/input stutter"
		),
		makeUpperBoundCheck(
			"Overlapping Lights",
			input.overlappingLights,
			"lights",
			t.OverlapLightsWarn,
			t.OverlapLightsFail,
			"Excess overlapping lights risk culling on low graphics"
		),
		makeUpperBoundCheck(
			"Overlapping Shadow Lights",
			input.overlappingShadowLights,
			"lights",
			shadOverlapWarn,
			shadOverlapFail,
			"Reserve shadow-map budget for hero key lights"
		),
		makeUpperBoundCheck(
			"Worst Script CPU p95 (" .. input.worstScriptName .. ")",
			input.worstScriptMsP95,
			"ms",
			t.ScriptCpuP95WarnMs,
			t.ScriptCpuP95FailMs,
			"Keep per-controller frame work lean"
		),
	}

	if input.renderGpuMsAvg ~= nil and input.renderGpuMsAvg > 0 then
		table.insert(
			checks,
			makeUpperBoundCheck(
				"Render GPU Avg",
				input.renderGpuMsAvg,
				"ms",
				t.GpuFrameWarnMs,
				t.GpuFrameFailMs,
				"GPU frame time from Stats.RenderGPUFrameTime"
			)
		)
	end

	local totalDrawcalls = (input.sceneDrawcallsAvg or 0) + (input.shadowsDrawcallsAvg or 0)
	if totalDrawcalls > 0 then
		local dcWarn = if isLowTier then t.LowTierSceneDrawcallsWarn else t.HighPcSceneDrawcallsWarn
		local dcFail = if isLowTier then t.LowTierSceneDrawcallsFail else t.HighPcSceneDrawcallsFail
		table.insert(
			checks,
			makeUpperBoundCheck(
				"Scene + Shadow Drawcalls",
				totalDrawcalls,
				"calls",
				dcWarn,
				dcFail,
				"Keep Scene + Shadow drawcalls within tier budget"
			)
		)
	end

	local totalTriangles = (input.sceneTrianglesAvg or 0) + (input.shadowsTrianglesAvg or 0)
	if totalTriangles > 0 then
		local triWarn = if isLowTier then t.LowTierTrianglesWarn else t.HighPcTrianglesWarn
		local triFail = if isLowTier then t.LowTierTrianglesFail else t.HighPcTrianglesFail
		table.insert(
			checks,
			makeUpperBoundCheck(
				"Scene + Shadow Triangles",
				totalTriangles,
				"tris",
				triWarn,
				triFail,
				"Keep Scene + Shadow triangle count within tier budget"
			)
		)
	end

	if input.ui3dDrawcallsAvg ~= nil and input.ui3dDrawcallsAvg > 0 then
		local uiWarn = if isLowTier then t.LowTierUiDrawcallsWarn else t.HighPcUiDrawcallsWarn
		local uiFail = if isLowTier then t.LowTierUiDrawcallsFail else t.HighPcUiDrawcallsFail
		table.insert(
			checks,
			makeUpperBoundCheck(
				"UI3D Drawcalls",
				input.ui3dDrawcallsAvg,
				"calls",
				uiWarn,
				uiFail,
				"Keep 3D UI drawcalls bounded"
			)
		)
	end

	if input.memoryTotalMbAvg ~= nil and input.memoryTotalMbAvg > 0 then
		local memWarn = if isLowTier then t.LowTierMemoryWarnMb else t.HighPcMemoryWarnMb
		local memFail = if isLowTier then t.LowTierMemoryFailMb else t.HighPcMemoryFailMb
		table.insert(
			checks,
			makeUpperBoundCheck(
				"Client Memory",
				input.memoryTotalMbAvg,
				"MB",
				memWarn,
				memFail,
				"Stay under mobile and desktop RAM caps"
			)
		)
	end

	return checks
end

local function makePercentRatioCheck(
	metric: string,
	numerator: number,
	denominator: number,
	warnPct: number,
	failPct: number,
	note: string
): BudgetCheck
	local pct = if denominator > 0 then (numerator / denominator) * 100 else 0
	return makeUpperBoundCheck(metric, pct, "%", warnPct, failPct, note)
end

local function makeUnboundedSurfaceGuisCheck(prefix: string, count: number): BudgetCheck
	local t = PerfBudget.THRESHOLDS
	return makeUpperBoundCheck(
		prefix .. ": Unbounded SurfaceGuis",
		count,
		"guis",
		t.UnboundedSurfaceGuisWarn,
		t.UnboundedSurfaceGuisFail,
		string.format(
			"SurfaceGui.MaxDistance must be > 0 and <= %d studs",
			t.SurfaceGuiMaxDistanceStuds
		)
	)
end

local function makeHighPpsSurfaceGuisCheck(prefix: string, count: number): BudgetCheck
	local t = PerfBudget.THRESHOLDS
	return makeUpperBoundCheck(
		prefix .. ": High-PPS SurfaceGuis",
		count,
		"guis",
		t.HighPpsSurfaceGuisWarn,
		t.HighPpsSurfaceGuisFail,
		string.format("SurfaceGui.PixelsPerStud must be <= %d", t.SurfaceGuiMaxPixelsPerStud)
	)
end

local function makeUnionOperationsCheck(prefix: string, count: number): BudgetCheck
	local t = PerfBudget.THRESHOLDS
	return makeUpperBoundCheck(
		prefix .. ": CSG UnionOperations",
		count,
		"unions",
		t.UnionOperationsFail,
		t.UnionOperationsFail,
		"Use opaque Block Parts or imported meshes instead of CSG UnionOperations"
	)
end

function PerfBudget.evaluateWorldAuditBudgets(input: WorldAuditBudgetInput): { BudgetCheck }
	local t = PerfBudget.THRESHOLDS

	local checks: { BudgetCheck } = {
		makeUpperBoundCheck(
			input.zoneName .. ": Max Overlapping Lights",
			input.maxOverlapLights,
			"lights",
			t.OverlapLightsWarn,
			t.OverlapLightsFail,
			"Peak active lights touching a player-height probe"
		),
		makeUpperBoundCheck(
			input.zoneName .. ": Max Overlapping Shadow Lights",
			input.maxOverlapShadowLights,
			"lights",
			t.HighPcOverlapShadowLightsWarn,
			t.HighPcOverlapShadowLightsFail,
			"Peak Shadows=true lights touching a player-height probe"
		),
		makePercentRatioCheck(
			input.zoneName .. ": Decor CastShadow Ratio",
			input.decorShadowCasters,
			input.decorParts,
			t.DecorShadowRatioWarnPct,
			t.DecorShadowRatioFailPct,
			string.format(
				"%d / %d non-collidable decor parts cast shadows",
				input.decorShadowCasters,
				input.decorParts
			)
		),
	}

	if input.decorCanQuery ~= nil then
		table.insert(
			checks,
			makePercentRatioCheck(
				input.zoneName .. ": Decor CanQuery Ratio",
				input.decorCanQuery,
				input.decorParts,
				t.DecorQueryRatioWarnPct,
				t.DecorQueryRatioFailPct,
				string.format(
					"%d / %d non-interactable decor parts have CanQuery=true",
					input.decorCanQuery,
					input.decorParts
				)
			)
		)
	end

	if input.decorCanTouch ~= nil then
		table.insert(
			checks,
			makePercentRatioCheck(
				input.zoneName .. ": Decor CanTouch Ratio",
				input.decorCanTouch,
				input.decorParts,
				t.DecorTouchRatioWarnPct,
				t.DecorTouchRatioFailPct,
				string.format(
					"%d / %d non-interactable decor parts have CanTouch=true",
					input.decorCanTouch,
					input.decorParts
				)
			)
		)
	end

	if input.unboundedSurfaceGuis ~= nil then
		table.insert(
			checks,
			makeUnboundedSurfaceGuisCheck(input.zoneName, input.unboundedSurfaceGuis)
		)
	end

	if input.highPpsSurfaceGuis ~= nil then
		table.insert(checks, makeHighPpsSurfaceGuisCheck(input.zoneName, input.highPpsSurfaceGuis))
	end

	if input.unionOperations ~= nil then
		table.insert(checks, makeUnionOperationsCheck(input.zoneName, input.unionOperations))
	end

	return checks
end

function PerfBudget.evaluateModuleAuditBudgets(input: ModuleAuditBudgetInput): { BudgetCheck }
	local t = PerfBudget.THRESHOLDS
	local checks: { BudgetCheck } = {
		makeUpperBoundCheck(
			input.moduleName .. ": Parts",
			input.totalParts,
			"parts",
			t.ModulePartBudgetWarn,
			t.ModulePartBudgetFail,
			"Keep per-Module part count lean for drawcall and Occlusion Culling efficiency"
		),
		makeUpperBoundCheck(
			input.moduleName .. ": Lights",
			input.totalLights,
			"lights",
			t.ModuleLightsWarn,
			t.ModuleLightsFail,
			"Single tuned dynamic light per fixture"
		),
		makeUpperBoundCheck(
			input.moduleName .. ": Shadow Lights",
			input.shadowLights,
			"lights",
			t.ModuleShadowLightsWarn,
			t.ModuleShadowLightsFail,
			"Reserve Shadows=true for primary Hero lights"
		),
		makeUpperBoundCheck(
			input.moduleName .. ": Semi-Transparent Parts",
			input.semiTransparentParts,
			"parts",
			t.ModuleSemiTransparentWarn,
			t.ModuleSemiTransparentFail,
			"Minimize transparent overdraw (0.01 < Transparency < 0.99)"
		),
	}

	if input.unionOperations ~= nil then
		table.insert(checks, makeUnionOperationsCheck(input.moduleName, input.unionOperations))
	end

	return checks
end

function PerfBudget.evaluateGlobalWorldBudgets(input: GlobalWorldAuditInput): { BudgetCheck }
	local t = PerfBudget.THRESHOLDS
	local plqVerdict: BudgetVerdict = if input.prioritizeLightingQuality then "PASS" else "FAIL"
	local checks: { BudgetCheck } = {
		makeUpperBoundCheck(
			"Global: Duplicate MaterialVariants",
			input.duplicateMaterialVariants,
			"variants",
			t.DuplicateMaterialVariantsFail,
			t.DuplicateMaterialVariantsFail,
			"Deduplicate MaterialService variants so PBR textures stay unique"
		),
		{
			metric = "Global: Lighting.PrioritizeLightingQuality",
			actual = if input.prioritizeLightingQuality then 1 else 0,
			unit = "bool",
			warnThreshold = 1,
			failThreshold = 1,
			verdict = plqVerdict,
			note = "Must be true so Low PC and Mobile preserve nearby lighting",
		},
		makeUnionOperationsCheck("Global: Workspace", input.totalUnionOperations),
		makeUnboundedSurfaceGuisCheck("Global: Workspace", input.totalUnboundedSurfaceGuis),
	}

	if input.totalHighPpsSurfaceGuis ~= nil then
		table.insert(
			checks,
			makeHighPpsSurfaceGuisCheck("Global: Workspace", input.totalHighPpsSurfaceGuis)
		)
	end

	return checks
end

function PerfBudget.findDuplicateMaterialVariants(names: { string }): { string }
	local nameSet: { [string]: boolean } = {}
	for _, name in ipairs(names) do
		nameSet[name] = true
	end

	local seen: { [string]: boolean } = {}
	local duplicates: { string } = {}
	for _, name in ipairs(names) do
		if seen[name] then
			table.insert(duplicates, name)
		else
			seen[name] = true
			local base, digits = string.match(name, "^(.-)(%d+)$")
			if base ~= nil and base ~= "" and digits ~= nil and nameSet[base] == true then
				table.insert(duplicates, name)
			end
		end
	end

	return duplicates
end

function PerfBudget.summarizeOverallVerdict(checks: { BudgetCheck }): BudgetVerdict
	local worst: BudgetVerdict = "PASS"
	for _, check in ipairs(checks) do
		if check.verdict == "FAIL" then
			worst = "FAIL"
			break
		elseif check.verdict == "WARN" then
			worst = "WARN"
		end
	end
	return worst
end

function PerfBudget.compareMetric(
	metric: string,
	beforeVal: number,
	afterVal: number,
	lowerIsBetter: boolean
): MetricDelta
	local delta = afterVal - beforeVal
	local pct = if math.abs(beforeVal) > 1e-6 then (delta / beforeVal) * 100 else 0
	local improved = if lowerIsBetter then delta < -1e-6 else delta > 1e-6
	return {
		metric = metric,
		before = beforeVal,
		after = afterVal,
		delta = delta,
		pctChange = pct,
		improved = improved,
	}
end

function PerfBudget.formatBudgetChecks(checks: { BudgetCheck }): string
	local lines: { string } = {}
	for _, c in ipairs(checks) do
		if c.unit == "bool" then
			table.insert(
				lines,
				string.format(
					"[%s] %s: %s (expected true) - %s",
					c.verdict,
					c.metric,
					if c.actual >= 1 then "true" else "false",
					c.note
				)
			)
		else
			table.insert(
				lines,
				string.format(
					"[%s] %s: %.2f %s (warn > %.2f, fail > %.2f) - %s",
					c.verdict,
					c.metric,
					c.actual,
					c.unit,
					c.warnThreshold,
					c.failThreshold,
					c.note
				)
			)
		end
	end
	return table.concat(lines, "\n")
end

return PerfBudget
