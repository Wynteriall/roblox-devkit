--!strict
-- Recursive Lune hot-loop & PerfMonitor coverage scanner across src/{client,server,shared}.

local fs = require("@lune/fs")
local process = require("@lune/process")

local SCAN_ROOTS = {
	"src/client",
	"src/server",
	"src/shared",
}

local COVERAGE_EXEMPT: { [string]: boolean } = {
	["PerfController.luau"] = true,
	["PerfService.luau"] = true,
	["PerfMonitor.luau"] = true,
}

local function collectLuauFiles(dir: string, out: { string }): ()
	if not fs.isDir(dir) then
		return
	end
	for _, entry in ipairs(fs.readDir(dir)) do
		local full = dir .. "/" .. entry
		if fs.isDir(full) then
			if full ~= "src/shared/Generated" then
				collectLuauFiles(full, out)
			end
		elseif string.sub(entry, -5) == ".luau" then
			table.insert(out, full)
		end
	end
end

local function isCommentLine(line: string): boolean
	local trimmed = string.match(line, "^%s*(.*)$") or ""
	return string.sub(trimmed, 1, 2) == "--"
end

local files: { string } = {}
for _, root in ipairs(SCAN_ROOTS) do
	collectLuauFiles(root, files)
end
table.sort(files)

local missingCoverage: { string } = {}
local antiPatternViolations: { string } = {}

for _, filePath in ipairs(files) do
	local fileName = string.match(filePath, "([^/]+)$") or filePath
	local content = fs.readFile(filePath)
	local lines = string.split(string.gsub(content, "\r\n", "\n"), "\n")

	local hotLoopCount = 0
	local instrumentedCount = 0
	for _, line in ipairs(lines) do
		if not isCommentLine(line) then
			local hasIgnore = string.find(line, "%-%-%s*perf%-ignore:%s*%S+") ~= nil
			if not hasIgnore then
				if
					string.find(line, "RunService%.RenderStepped")
					or string.find(line, "RunService%.Heartbeat")
					or string.find(line, "RunService%.Stepped")
					or string.find(line, "RunService%.PreRender")
					or string.find(line, "RunService%.PreAnimation")
					or string.find(line, "RunService%.PreSimulation")
					or string.find(line, "RunService%.PostSimulation")
					or string.find(line, ":BindToRenderStep%(")
				then
					hotLoopCount += 1
				end
			end
			if
				string.find(line, "PerfMonitor%.wrapDt")
				or string.find(line, "PerfMonitor%.wrapNoArg")
				or string.find(line, "PerfMonitor%.beginScope")
				or string.find(line, "PerfMonitor%.scope")
			then
				instrumentedCount += 1
			end
		end
	end

	if hotLoopCount > 0 then
		if not COVERAGE_EXEMPT[fileName] and instrumentedCount < hotLoopCount then
			table.insert(
				missingCoverage,
				string.format(
					"%s (%d/%d loops instrumented)",
					filePath,
					instrumentedCount,
					hotLoopCount
				)
			)
		end

		for lineIdx, line in ipairs(lines) do
			if not isCommentLine(line) then
				local hasIgnore = string.find(line, "%-%-%s*perf%-ignore:%s*%S+") ~= nil
				if not hasIgnore then
					if string.find(line, ":GetDescendants%(") then
						table.insert(
							antiPatternViolations,
							string.format("%s:%d [GetDescendants()] %s", filePath, lineIdx, line)
						)
					end
					if string.find(line, "RaycastParams%.new%(") then
						table.insert(
							antiPatternViolations,
							string.format("%s:%d [RaycastParams.new()] %s", filePath, lineIdx, line)
						)
					end
				end
			end
		end
	end
end

if #missingCoverage > 0 or #antiPatternViolations > 0 then
	if #missingCoverage > 0 then
		print("FAIL: Hot-loop files missing PerfMonitor instrumentation:")
		for _, p in ipairs(missingCoverage) do
			print("  - " .. p)
		end
	end
	if #antiPatternViolations > 0 then
		print("FAIL: Unannotated hot-loop anti-patterns (add -- perf-ignore: <reason> or cache):")
		for _, v in ipairs(antiPatternViolations) do
			print("  - " .. v)
		end
	end
	process.exit(1)
end

print(string.format("PASS: hot-loop audit green (%d files scanned).", #files))
