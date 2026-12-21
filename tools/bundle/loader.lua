-- Runs every resource of the native suite inside the all-in-one bundle, on both
-- sides. tools/bundle.lua builds the bundle and copies this file in as
-- bundle/loader.lua. Each resource runs in an environment of its own, so its
-- globals, its copy of native-lib and its config never meet another's, and it
-- keeps its own name there: GetCurrentResourceName, exports, LoadResourceFile,
-- GetResourceMetadata, GetResourceState and saved values answer as if it were a
-- resource of its own. Calls between the bundled resources copy their values as
-- the game does between resources. Each resource's start and stop events fire
-- under its own name, so code that waits for "native-shop" to start still sees it

local BUNDLE <const> = GetCurrentResourceName()
local IS_SERVER <const> = IsDuplicityVersion()
local SIDE <const> = IS_SERVER and "server" or "client"
local LOG_NAME <const> = "NativeSuite"

-- The saved-value natives a resource calls with a key first; each resource's keys
-- get its name in front, as each had saved values of its own
local KVP_NATIVES <const> = {
    "DeleteResourceKvp",
    "DeleteResourceKvpNoSync",
    "GetResourceKvpFloat",
    "GetResourceKvpInt",
    "GetResourceKvpString",
    "SetResourceKvp",
    "SetResourceKvpFloat",
    "SetResourceKvpFloatNoSync",
    "SetResourceKvpInt",
    "SetResourceKvpIntNoSync",
    "SetResourceKvpNoSync",
}

-- The bundled resources, by name: { name, folder, metadata, scripts }
local resources = {}

-- Bundled resources whose scripts have run
local loaded = {}

-- Each bundled resource's exports, by resource and export name
local exported = {}

-- The bundled resources calling into another one, a stack for each coroutine
local callers = setmetatable({}, { __mode = "k" })

-- The bundled resource that triggers a local event, while its handlers run
local eventCaller = nil

--- Prints an error of the bundle.
---@param message string
---@param detail string?
local function printError(message, detail)
    local lines = { ("[%s] Error: %s"):format(LOG_NAME, message) }
    if detail then
        lines[#lines + 1] = "  " .. detail:gsub("\n", "\n  ")
    end

    print(table.concat(lines, "\n"))
end

--- Copies a value from one resource to another, as the game's msgpack does:
--- tables are copied deeply, without their metatables; functions stay callable.
---@param value any
---@param seen table? Tables already copied, by original.
---@return any
local function copyValue(value, seen)
    if type(value) ~= "table" then return value end

    seen = seen or {}
    if seen[value] then return seen[value] end

    local copy = {}
    seen[value] = copy
    for key, item in pairs(value) do
        copy[copyValue(key, seen)] = copyValue(item, seen)
    end

    return copy
end

--- Copies every value of a packed list.
---@param values table Packed, with n.
---@return table copies Packed, with n.
local function copyValues(values)
    local copies = { n = values.n }
    for index = 1, values.n do
        copies[index] = copyValue(values[index])
    end

    return copies
end

--- Gets the bundled resource calling into this one right now, if any.
---@return string?
local function getCaller()
    local stack = callers[coroutine.running()]
    if stack and #stack > 0 then return stack[#stack] end
    return eventCaller
end

--- Runs a function as called by a bundled resource, so GetInvokingResource names
--- it, and gives back what it returned or raises its error again.
---@param caller string
---@param body function
---@param ... any Arguments for body.
---@return any ... What body returns.
local function callAs(caller, body, ...)
    local routine = coroutine.running()
    local stack = callers[routine] or {}
    callers[routine] = stack
    stack[#stack + 1] = caller

    local results = table.pack(pcall(body, ...))
    table.remove(stack)
    if not results[1] then
        error(results[2], 0)
    end

    return table.unpack(results, 2, results.n)
end

--- Registers an export of a bundled resource, for the other bundled resources and,
--- under the resource's own name, for every other resource.
---@param owner string
---@param exportName string
---@param handler function
local function addExport(owner, exportName, handler)
    exported[owner][exportName] = handler
    AddEventHandler(("__cfx_export_%s_%s"):format(owner, exportName), function(setCallback)
        setCallback(handler)
    end)
end

--- Builds what exports[owner] gives a bundled resource for another bundled one:
--- each export runs with the caller as its invoking resource, and the values going
--- in and out are copied.
---@param caller string
---@param owner string
---@return table
local function getSiblingExports(caller, owner)
    return setmetatable({}, {
        __index = function(_, exportName)
            return function(_, ...)
                local handler = exported[owner][exportName]
                if not handler then
                    error(("No such export %s in resource %s"):format(exportName, owner), 2)
                end

                local arguments = copyValues(table.pack(...))
                return table.unpack(copyValues(table.pack(callAs(caller, handler, table.unpack(arguments, 1, arguments.n)))))
            end
        end,
    })
end

--- Gives an environment the saved-value natives with the resource's name in front
--- of every key, and the search over keys with it in front and taken off again.
---@param env table
---@param name string
local function addKvp(env, name)
    local prefix = name .. ":"
    for _, native in ipairs(KVP_NATIVES) do
        local original = _G[native]
        if type(original) == "function" then
            env[native] = function(key, ...)
                return original(prefix .. tostring(key), ...)
            end
        end
    end

    if type(_G.StartFindKvp) == "function" and type(_G.FindKvp) == "function" then
        env.StartFindKvp = function(start)
            return _G.StartFindKvp(prefix .. tostring(start or ""))
        end
        env.FindKvp = function(handle)
            local key = _G.FindKvp(handle)
            if key and key:sub(1, #prefix) == prefix then return key:sub(#prefix + 1) end
            return key
        end
    end
end

--- Builds the environment a bundled resource runs in: the game's globals, with the
--- calls that depend on the current resource answering for this one.
---@param resource table
---@return table env
local function createEnvironment(resource)
    local name = resource.name
    local env = setmetatable({}, { __index = _G })
    env._G = env
    exported[name] = {}

    -- A chunk the resource loads runs in its environment too, unless it asks for
    -- another one
    env.load = function(chunk, chunkName, mode, ...)
        if select("#", ...) > 0 then return load(chunk, chunkName, mode, ...) end
        return load(chunk, chunkName, mode, env)
    end

    env.GetCurrentResourceName = function()
        return name
    end

    env.GetInvokingResource = function()
        local caller = getCaller()
        if caller then return caller end

        local invoking = GetInvokingResource()
        if invoking == BUNDLE then return nil end
        return invoking
    end

    env.LoadResourceFile = function(resourceName, path)
        local target = resources[resourceName]
        if target then return LoadResourceFile(BUNDLE, target.folder .. path) end
        return LoadResourceFile(resourceName, path)
    end

    if IS_SERVER and type(_G.SaveResourceFile) == "function" then
        env.SaveResourceFile = function(resourceName, path, data, length)
            local target = resources[resourceName]
            if target then
                return _G.SaveResourceFile(BUNDLE, target.folder .. path, data, length)
            end
            return _G.SaveResourceFile(resourceName, path, data, length)
        end
    end

    env.GetResourceMetadata = function(resourceName, key, index)
        local target = resources[resourceName]
        if not target then return GetResourceMetadata(resourceName, key, index) end

        local values = target.metadata[key]
        return values and values[(index or 0) + 1]
    end

    env.GetNumResourceMetadata = function(resourceName, key)
        local target = resources[resourceName]
        if not target then return GetNumResourceMetadata(resourceName, key) end

        local values = target.metadata[key]
        return values and #values or 0
    end

    -- A bundled resource has started once its scripts ran, while the bundle runs
    env.GetResourceState = function(resourceName)
        if not resources[resourceName] then return GetResourceState(resourceName) end
        if not loaded[resourceName] then return "starting" end

        local state = GetResourceState(BUNDLE)
        if state == "starting" then return "started" end
        return state
    end

    -- Handlers of a local event see the resource that triggered it as invoking
    env.TriggerEvent = function(eventName, ...)
        local previous = eventCaller
        eventCaller = name
        local results = table.pack(pcall(TriggerEvent, eventName, ...))
        eventCaller = previous
        if not results[1] then
            error(results[2], 0)
        end

        return table.unpack(results, 2, results.n)
    end

    env.exports = setmetatable({}, {
        __call = function(_, exportName, handler)
            addExport(name, exportName, handler)
        end,
        __index = function(_, resourceName)
            if resources[resourceName] then return getSiblingExports(name, resourceName) end
            return exports[resourceName]
        end,
    })

    addKvp(env, name)
    return env
end

--- Fires a resource's start or stop events under its name: the shared one and this
--- side's own.
---@param name string
---@param phase string "Start" or "Stop".
local function fireResourceEvents(name, phase)
    TriggerEvent("onResource" .. phase, name)
    TriggerEvent(("on%sResource%s"):format(IS_SERVER and "Server" or "Client", phase), name)
end

--- Runs one script of a bundled resource in its environment. A script that fails
--- prints its error, as for a resource of its own.
---@param env table
---@param resourceName string The resource whose script list has it.
---@param script table { owner, path }: the resource the file is in and its path
--- there.
local function runScript(env, resourceName, script)
    local owner = script[1]
    local path = script[2]
    local file = ("%s/%s"):format(owner, path)
    local source = LoadResourceFile(BUNDLE, resources[owner].folder .. path)
    if not source then
        printError(("'%s' is missing from the bundle."):format(file))
        return
    end

    local chunk, reason = load(source, "@@" .. file, "t", env)
    if not chunk then
        printError(("'%s' of '%s' didn't load:"):format(file, resourceName), tostring(reason))
        return
    end

    local ok, failure = xpcall(chunk, debug.traceback)
    if not ok then
        printError(("'%s' of '%s' failed:"):format(file, resourceName), tostring(failure))
    end
end

--- Runs a bundled resource's scripts for this side in its environment, then fires
--- its start events. The rest still run when one fails.
---@param resource table
local function start(resource)
    local env = createEnvironment(resource)
    for _, script in ipairs(resource.scripts) do
        runScript(env, resource.name, script)
    end

    loaded[resource.name] = true
    fireResourceEvents(resource.name, "Start")
end

-- Read this side's resources, in the order they start
local data = load(LoadResourceFile(BUNDLE, ("bundle/%s.lua"):format(SIDE)), ("@@%s/bundle/%s.lua"):format(BUNDLE, SIDE), "t", {})()
for _, resource in ipairs(data.resources) do
    resources[resource.name] = resource
end

for _, resource in ipairs(data.resources) do
    start(resource)
end

-- Stop every bundled resource with the bundle, the last one to start first
AddEventHandler("onResourceStop", function(resourceName)
    if resourceName ~= BUNDLE then return end

    for index = #data.resources, 1, -1 do
        fireResourceEvents(data.resources[index].name, "Stop")
    end
end)
