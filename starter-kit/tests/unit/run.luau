--!strict

local process = require("@lune/process")
local frktest = require("../vendor/frktest/frktest")
local consoleReporter = require("../vendor/frktest/reporters/console_reporter")

consoleReporter.init()

require("./perf_core.spec")
require("./world_audit.spec")

local ok = frktest.run()
if not ok then
	process.exit(1)
end
