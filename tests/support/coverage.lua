-- Records what a test process covers: each resources/ line it runs, and each
-- datastore field path the mock's databinding tree is written at. Both append
-- to a file when the process ends, so the test processes of one run share it

local Coverage = {}

-- The --coverage file, nil while lines aren't recorded
local lineFile = nil

-- The lines run, as "file:line"
local hits = {}

-- The repo path of each chunk name, false for chunks outside resources/
local repoPaths = {}

-- Finds a resource's folder for "@@resource/file" chunk names
local findFolder = nil

-- The --ui-paths file the runner gives, nil while paths aren't recorded
local pathsFile = nil

-- The path set of each paths file, so each file gets one flusher per process
local pathSets = {}

-- Flushers the garbage collector runs as the process closes
local finalizers = {}

--- Calls flush when the process ends: on os.exit, which skips finalizers, and
--- on the Lua state closing.
---@param flush function
local function flushOnExit(flush)
    finalizers[#finalizers + 1] = setmetatable({}, { __gc = flush })
    local exit = os.exit
    rawset(os, "exit", function(...)
        flush()
        return exit(...)
    end)
end

--- Gets the repo path of a chunk: "@resources/..." as loaded, and
--- "@@resource/file" as a resource's load names a file of another.
---@param source string The chunk name.
---@return string|false
local function getRepoPath(source)
    local path = repoPaths[source]
    if path ~= nil then return path end

    local resource, file = source:match("^@@([^/]+)/(.+)$")
    if resource then
        if not findFolder then return false end
        path = findFolder(resource) .. "/" .. file
    else
        path = source:match("^@(resources/.+)$") or false
    end

    repoPaths[source] = path
    return path
end

--- Records the line about to run when it belongs to a resource file.
---@param _ string The hook event.
---@param line integer
local function onLine(_, line)
    local path = getRepoPath(debug.getinfo(2, "S").source)
    if path then
        hits[path .. ":" .. line] = true
    end
end

--- Appends the recorded lines to the coverage file.
local function flushLines()
    local out = io.open(lineFile, "a")
    if not out then return end
    for hit in pairs(hits) do
        out:write(hit, "\n")
    end

    out:close()
    hits = {}
end

--- Starts recording each resources/ line the process runs, in every coroutine,
--- appended to file as "file:line" when the process ends. A second call does
--- nothing.
---@param file string The coverage file.
function Coverage.RecordLines(file)
    if lineFile then return end
    lineFile = file

    -- Hooks are per coroutine: each new thread gets its own
    debug.sethook(onLine, "l")
    local create = coroutine.create
    rawset(coroutine, "create", function(body)
        local routine = create(body)
        debug.sethook(routine, onLine, "l")
        return routine
    end)

    flushOnExit(flushLines)
end

--- Sets how a resource's folder is found, for the chunks a resource loads from
--- another as "@@resource/file".
---@param lookup fun(resource: string): string The resource's folder.
function Coverage.SetFolderLookup(lookup)
    findFolder = lookup
end

--- Sets the paths file the mock's databinding tree records to when the test
--- process has no --ui-paths flag of its own. Call it before luaunit loads, so
--- the flusher wraps the os.exit luaunit ends with.
---@param file string The paths file.
function Coverage.SetPathsFile(file)
    pathsFile = file
    Coverage.RecordPaths(file)
end

--- Gets the paths file SetPathsFile set, nil when none.
---@return string?
function Coverage.GetPathsFile()
    return pathsFile
end

--- Starts recording datastore field paths: the caller adds each path written
--- to the returned set, which is appended to file as "path<TAB>kind" when the
--- process ends. Every call for the same file returns the same set.
---@param file string The paths file.
---@return table<string, string> paths The set: path to field kind.
function Coverage.RecordPaths(file)
    if pathSets[file] then return pathSets[file] end
    local paths = {}
    pathSets[file] = paths

    --- Appends the recorded paths to the file and empties the set.
    local function flush()
        local out = io.open(file, "a")
        if not out then return end
        for path, kind in pairs(paths) do
            out:write(path, "\t", kind, "\n")
        end

        out:close()
        for path in pairs(paths) do
            paths[path] = nil
        end
    end

    flushOnExit(flush)
    return paths
end

return Coverage
