--!strict
-- Shared runtime performance helpers: attribute diff-guarding, reusable RaycastParams,
-- and one-time startup descendant discovery.

local PerfUtil = {}

PerfUtil.DEFAULT_ATTR_EPSILON = 1e-4

function PerfUtil.shouldWriteAttribute(current: any, nextValue: any, epsilon: number?): boolean
	if type(current) == "number" and type(nextValue) == "number" then
		local currentIsNaN = current ~= current
		local nextIsNaN = nextValue ~= nextValue
		if currentIsNaN and nextIsNaN then
			return false
		end
		if currentIsNaN or nextIsNaN then
			return true
		end
		local tol = if epsilon ~= nil then epsilon else PerfUtil.DEFAULT_ATTR_EPSILON
		return math.abs(current - nextValue) > tol
	end
	return current ~= nextValue
end

function PerfUtil.setAttributeIfChanged(
	inst: Instance,
	name: string,
	value: any,
	epsilon: number?
): boolean
	local current = inst:GetAttribute(name)
	if PerfUtil.shouldWriteAttribute(current, value, epsilon) then
		inst:SetAttribute(name, value)
		return true
	end
	return false
end

function PerfUtil.createExcludeRaycastParams(respectCanCollide: boolean?): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if respectCanCollide ~= nil then
		params.RespectCanCollide = respectCanCollide
	end
	return params
end

function PerfUtil.discoverDescendants(
	root: Instance,
	predicate: (Instance) -> boolean
): { Instance }
	local matches: { Instance } = {}
	for _, desc in ipairs(root:GetDescendants()) do
		if predicate(desc) then
			table.insert(matches, desc)
		end
	end
	return matches
end

return PerfUtil
