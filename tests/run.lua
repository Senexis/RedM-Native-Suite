-- Runs the test suite: every tests/**/*_test.lua file, each in its own Lua
-- process, with luaunit. Run from the repo root:
--   lua5.4 tests/run.lua                      run every test file
--   lua5.4 tests/run.lua --file <path>        run only this file (repeatable)
--   lua5.4 tests/run.lua --filter <pattern>   run only test cases whose name
--                                             matches (luaunit's --pattern)
--   lua5.4 tests/run.lua --unit               run every test file but those
--                                             under tests/integration/
--   lua5.4 tests/run.lua --integration        run only the test files under
--                                             tests/integration/
--   lua5.4 tests/run.lua --list               list the test files and stop
--   lua5.4 tests/run.lua --output <format>    luaunit's output: text, tap or
--                                             junit
--   lua5.4 tests/run.lua --junit <dir>        also write one JUnit XML report
--                                             per test file into dir
--   lua5.4 tests/run.lua --verbose            list each test case as it runs
--   lua5.4 tests/run.lua --coverage <file>    append each resources/ line the
--                                             tests run to file, as file:line
--   lua5.4 tests/run.lua --ui-paths <file>    append each datastore field path
--                                             the tests write to file
--   lua5.4 tests/run.lua --durations <count>  list the count slowest test files
--                                             and the total time
--
-- Exits 0 when every test passes, 1 when a test fails or a file can't run

local USAGE <const> = [==[
Usage: lua5.4 tests/run.lua [--file <path>]... [--unit | --integration]
                            [--filter <pattern>] [--list]
                            [--output text|tap|junit] [--junit <dir>]
                            [--verbose] [--coverage <file>]
                            [--ui-paths <file>]
                            [--durations <count>]]==]

package.path = "tests/?.lua;" .. package.path
local Process = require("support.process")

-- ===================================================================
-- Options
-- ===================================================================

--- Reads the command line into options; exits with the usage on a bad flag.
---@param arguments string[] The command line.
---@return table options
local function readOptions(arguments)
    local options = { files = {}, verbose = false, list = false }
    local valueFlags = {
        ["--file"] = true,
        ["--filter"] = true,
        ["--output"] = true,
        ["--junit"] = true,
        ["--coverage"] = true,
        ["--ui-paths"] = true,
        ["--durations"] = true,
    }
    local index = 1
    while index <= #arguments do
        local flag = arguments[index]
        local value = arguments[index + 1]
        if valueFlags[flag] and value == nil then
            io.stderr:write(("%s needs a value\n%s\n"):format(flag, USAGE))
            os.exit(2)
        end

        if flag == "--file" then
            options.files[#options.files + 1] = value:gsub("\\", "/")
            index = index + 1
        elseif valueFlags[flag] then
            options[flag:sub(3)] = value
            index = index + 1
        elseif flag == "--list" then
            options.list = true
        elseif flag == "--unit" or flag == "--integration" then
            if options.suite and options.suite ~= flag:sub(3) then
                io.stderr:write(("--unit and --integration don't go together\n%s\n"):format(USAGE))
                os.exit(2)
            end

            options.suite = flag:sub(3)
        elseif flag == "--verbose" then
            options.verbose = true
        elseif flag == "--help" then
            print(USAGE)
            os.exit(0)
        else
            io.stderr:write(("Unknown argument: %s\n%s\n"):format(flag, USAGE))
            os.exit(2)
        end

        index = index + 1
    end

    return options
end

-- ===================================================================
-- Processes
-- ===================================================================

--- Runs a shell command and returns its output lines.
---@param command string The command.
---@return string[] lines
local function readLines(command)
    local lines = {}
    local pipe = assert(io.popen(command))
    for line in pipe:lines() do
        lines[#lines + 1] = line
    end

    pipe:close()
    return lines
end

--- Gets the module path a test process starts with: tests/ for the shared
--- helpers, and luarocks' own tree when luaunit isn't on the default path.
---@return string path
local function getModulePath()
    local path = "tests/?.lua;tests/?/init.lua;"
    if pcall(require, "luaunit") then return path end

    local rocks = readLines("luarocks path --lr-path")[1]
    if rocks and rocks ~= "" then
        package.path = rocks .. ";" .. package.path
    end

    if not pcall(require, "luaunit") then
        io.stderr:write("luaunit isn't installed: luarocks install --only-deps native-shop-dev-1.rockspec\n")
        os.exit(1)
    end

    return path .. (rocks or "") .. ";"
end

-- ===================================================================
-- Test Files
-- ===================================================================

--- Finds the test files: tracked and new files under tests/ named *_test.lua,
--- only those under tests/integration/ or only the others when a suite is given.
---@param suite string? "unit" or "integration"; every test file when nil.
---@return string[] files Sorted.
local function findTestFiles(suite)
    local files = {}
    for _, path in ipairs(readLines("git ls-files --cached --others --exclude-standard tests")) do
        local integration = path:find("^tests/integration/") ~= nil
        if path:match("_test%.lua$") and (suite == nil or (suite == "integration") == integration) then
            files[#files + 1] = path
        end
    end

    table.sort(files)
    return files
end

--- Builds the luaunit arguments for one test file.
---@param options table The runner's options.
---@param path string The test file.
---@return string[] arguments
local function getLuaunitArguments(options, path)
    local arguments = {}
    if options.filter then
        arguments[#arguments + 1] = "--pattern"
        arguments[#arguments + 1] = options.filter
    end

    if options.junit then
        local report = ("%s/%s"):format(options.junit, path:gsub("^tests/", ""):gsub("%.lua$", ""):gsub("/", "."))
        arguments[#arguments + 1] = "--output"
        arguments[#arguments + 1] = "junit"
        arguments[#arguments + 1] = "--name"
        arguments[#arguments + 1] = report
    elseif options.output then
        arguments[#arguments + 1] = "--output"
        arguments[#arguments + 1] = options.output
    end

    if options.verbose then
        arguments[#arguments + 1] = "--verbose"
    end

    return arguments
end

--- Reads the counts and seconds of luaunit's status line ("Ran 3 tests in 0.5
--- seconds, 2 successes, 1 failure"), or nil when the output has none.
---@param line string A line of output.
---@return table? counts
local function readStatusLine(line)
    local ran = line:match("Ran (%d+) tests?")
    if not ran then return nil end

    return {
        ran = tonumber(ran),
        failures = tonumber(line:match("(%d+) failures?") or 0),
        errors = tonumber(line:match("(%d+) errors?") or 0),
        skipped = tonumber(line:match("(%d+) skipped") or 0),
        seconds = tonumber(line:match("in ([%d%.]+) seconds?") or 0),
    }
end

--- Runs one test file in its own process and prints its output.
---@param interpreter string The Lua interpreter.
---@param modulePath string The test process's module path.
---@param path string The test file.
---@param arguments string[] The luaunit arguments.
---@param options table The runner's options: coverage and ui-paths name the files
--- the process appends to.
---@return boolean passed
---@return table? counts The file's counts, nil when it didn't run to the end.
local function runTestFile(interpreter, modulePath, path, arguments, options)
    local command = {
        interpreter,
        "-e",
        ("package.path = [==[%s]==] .. package.path"):format(modulePath),
    }
    if options.coverage then
        command[#command + 1] = "-e"
        command[#command + 1] = ('require("support.coverage").RecordLines([==[%s]==])'):format(options.coverage)
    end

    if options["ui-paths"] then
        command[#command + 1] = "-e"
        command[#command + 1] = ('require("support.coverage").SetPathsFile([==[%s]==])'):format(options["ui-paths"])
    end

    command[#command + 1] = path
    for _, argument in ipairs(arguments) do
        command[#command + 1] = argument
    end

    local counts = nil
    local exited = Process.Run(command, function(line)
        print(line)
        counts = readStatusLine(line) or counts
    end)

    return exited and counts ~= nil, counts
end

-- ===================================================================
-- Main
-- ===================================================================

if not io.open("tests/run.lua", "r") then
    io.stderr:write("Run the tests from the repo root: lua5.4 tests/run.lua\n")
    os.exit(2)
end

local options = readOptions(arg)
local files = #options.files > 0 and options.files or findTestFiles(options.suite)
if options.list then
    for _, path in ipairs(files) do
        print(path)
    end

    os.exit(0)
end

if options.junit then
    os.execute(Process.IS_WINDOWS and ('mkdir "%s" 2>nul'):format(options.junit:gsub("/", "\\")) or ("mkdir -p %s"):format(Process.Quote(options.junit)))
end

local interpreter = Process.GetInterpreter()
local modulePath = getModulePath()
local totals = { ran = 0, failures = 0, errors = 0, skipped = 0, seconds = 0 }
local failedFiles = {}
local durations = {}
for _, path in ipairs(files) do
    print(("== %s"):format(path))
    local passed, counts = runTestFile(interpreter, modulePath, path, getLuaunitArguments(options, path), options)
    for key, count in pairs(counts or {}) do
        totals[key] = totals[key] + count
    end

    if not passed then
        failedFiles[#failedFiles + 1] = path
    end

    durations[#durations + 1] = { path = path, seconds = counts and counts.seconds or 0 }
end

print(("\n%d test files, %d tests, %d failures, %d errors, %d skipped"):format(#files, totals.ran, totals.failures, totals.errors, totals.skipped))
for _, path in ipairs(failedFiles) do
    print(("FAILED %s"):format(path))
end

if options.durations then
    table.sort(durations, function(first, second)
        return first.seconds > second.seconds
    end)
    print(("\nTotal %.2f seconds; slowest test files:"):format(totals.seconds))
    for index = 1, math.min(tonumber(options.durations) or 0, #durations) do
        print(("%8.2f s  %s"):format(durations[index].seconds, durations[index].path))
    end
end

if options.coverage then
    print(("Coverage appended to %s"):format(options.coverage))
end

if options["ui-paths"] then
    print(("UI field paths appended to %s"):format(options["ui-paths"]))
end

if #failedFiles > 0 then
    os.exit(1)
end
