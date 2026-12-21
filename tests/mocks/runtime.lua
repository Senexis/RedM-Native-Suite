-- The CfxLua runtime: resources and their environments, threads with Wait, the
-- resource that runs, exports between resources (copied as msgpack would),
-- events, convars, resource files and saved values

local CfxluaCache = require("support.cfxlua_cache")
local Hashes = require("mocks.hashes")

local Runtime = {}

--- Installs the runtime into the mock and shares its helpers in context.
---@param Mock table The mock, from require("mocks").
---@param context table The state the mock's parts share.
function Runtime.Install(Mock, context)
    local joaat = Hashes.Joaat

    local globals = {} -- natives and the standard library, shared by every resource
    Mock.globals = globals
    context.globals = globals
    local resources = {} -- name -> { name, env, exports, events }
    Mock.resources = resources
    context.resources = resources

    -- The threads to resume, and the resource and invoker the running code has
    context.threads = {}
    context.resource = nil
    context.invoker = nil

    --- Calls body as resource resource, invoked by invoker, then restores the previous
    --- context. An error is raised again with the traceback from inside body.
    ---@param resource string? Resource name.
    ---@param invoker string? The invoking resource.
    ---@param body function
    ---@param ... any Arguments for body.
    ---@return any ... What body returns.
    local function inContext(resource, invoker, body, ...)
        local previousResource = context.resource
        local previousInvoker = context.invoker
        context.resource = resource
        context.invoker = invoker
        local results = table.pack(xpcall(body, debug.traceback, ...))
        context.resource = previousResource
        context.invoker = previousInvoker

        if not results[1] then
            error(results[2], 0)
        end

        return table.unpack(results, 2, results.n)
    end

    -- Defined below; copyAcross and proxy call each other
    local copyAcross

    --- Wraps a function of another resource. Arguments are copied in, the call runs as
    --- the owner with the calling resource as the invoker, and results are copied back
    --- out.
    ---@param target function
    ---@param owner string The resource target belongs to.
    ---@return function
    local function proxy(target, owner)
        return function(...)
            local arguments = table.pack(...)
            for index = 1, arguments.n do
                arguments[index] = copyAcross(arguments[index], context.resource)
            end

            local caller = context.resource
            local results = table.pack(inContext(owner, caller, target, table.unpack(arguments, 1, arguments.n)))
            for index = 1, results.n do
                results[index] = copyAcross(results[index], owner)
            end

            return table.unpack(results, 1, results.n)
        end
    end

    --- Copies a value across resources, as msgpack does: tables are copied deeply and
    --- functions become callable references that run in their own resource. A cyclic
    --- table is an error.
    ---@param value any
    ---@param owner string The resource the value comes from.
    ---@param seen table? Tables on the current path, for finding cycles.
    ---@return any
    copyAcross = function(value, owner, seen)
        local valueType = type(value)
        if valueType == "function" then return proxy(value, owner) end
        if valueType ~= "table" then return value end

        seen = seen or {}
        if seen[value] then
            error("cyclic table across resources")
        end

        seen[value] = true
        local out = {}
        for key, item in pairs(value) do
            out[copyAcross(key, owner, seen)] = copyAcross(item, owner, seen)
        end

        seen[value] = nil
        return out
    end

    --- Counts the threads of a resource that are still running; waiting counts as
    --- running.
    ---@param resource string
    ---@return integer
    function Mock.liveThreads(resource)
        local count = 0
        for _, thread in ipairs(context.threads) do
            if thread.resource == resource and coroutine.status(thread.routine) ~= "dead" then
                count = count + 1
            end
        end

        return count
    end

    --- Adds a thread that runs body as resource resource, starting on the next tick.
    ---@param body function
    ---@param resource string?
    local function newThread(body, resource)
        local routine = coroutine.create(body)
        context.threads[#context.threads + 1] = {
            routine = routine,
            resource = resource,
            wake = Mock.time,
        }
    end

    globals.CreateThread = function(body)
        newThread(body, context.resource)
    end

    --- Yields to the scheduler for milliseconds; only a thread can wait.
    globals.Wait = function(milliseconds)
        if not coroutine.isyieldable() then
            error("Wait outside a thread")
        end

        coroutine.yield(milliseconds or 0)
    end

    --- Runs body as the current resource at once, until it waits; then it goes on as a
    --- thread.
    globals.CreateThreadNow = function(body)
        local routine = coroutine.create(body)
        local ok, waitTime = coroutine.resume(routine)
        if not ok then
            error(debug.traceback(routine, tostring(waitTime)))
        end

        if coroutine.status(routine) ~= "dead" then
            context.threads[#context.threads + 1] = {
                routine = routine,
                resource = context.resource,
                wake = Mock.time + (waitTime or 0),
            }
        end
    end

    globals.Citizen = {
        CreateThread = globals.CreateThread,
        CreateThreadNow = globals.CreateThreadNow,
        Wait = globals.Wait,
    }

    globals.GetCurrentResourceName = function()
        return context.resource
    end

    globals.GetInvokingResource = function()
        return context.invoker
    end

    globals.GetGameTimer = function()
        return Mock.time
    end

    globals.joaat = joaat

    -- The convars set, as strings by name: the --convar flags, and any a test sets
    Mock.convars = context.flags.convars

    --- Reads a convar a --convar flag or a test set, else its default.
    globals.GetConvar = function(name, defaultValue)
        local value = Mock.convars[name]
        if value == nil then return defaultValue end
        return value
    end

    --- Reads native_shop_debug as 1 with --debug, and a convar set to a number as
    --- that number; every other int convar reads as its default.
    globals.GetConvarInt = function(name, defaultValue)
        if name == "native_shop_debug" and context.flags.debug then return 1 end
        return math.tointeger(tonumber(Mock.convars[name])) or defaultValue
    end

    --- Answers false: resources run their client side here.
    globals.IsDuplicityVersion = function()
        return false
    end

    -- Files a test gives a resource that has no folder, by resource and path
    Mock.files = {}

    -- The folders examples live in: [examples] itself, and the folder of each resource
    -- with more than one example in it
    local EXAMPLE_FOLDERS <const> = { "resources/[examples]", "resources/[examples]/[shop]" }

    --- Gets a resource's folder: a suite resource's in resources/, else the example's
    --- in resources/[examples] or one of its folders.
    ---@param resourceName string
    ---@return string folder
    function Mock.GetFolder(resourceName)
        local folders = { "resources/" .. resourceName }
        for _, folder in ipairs(EXAMPLE_FOLDERS) do
            folders[#folders + 1] = folder .. "/" .. resourceName
        end

        for _, folder in ipairs(folders) do
            local handle = io.open(folder .. "/fxmanifest.lua", "rb")
            if handle then
                handle:close()
                return folder
            end
        end

        return "resources/[examples]/" .. resourceName
    end

    --- Reads a file of a resource: one a test gave it, else from the resource's folder.
    ---@param resourceName string
    ---@param path string
    ---@return string?
    globals.LoadResourceFile = function(resourceName, path)
        local given = Mock.files[resourceName]
        if given then return given[path] end

        local folder = Mock.GetFolder(resourceName)
        local handle = io.open(folder .. "/" .. path, "rb")
        if not handle then return nil end

        local text = handle:read("a")
        handle:close()
        return text
    end

    --- Reads a value of a resource's fxmanifest.lua, such as its version.
    ---@param resourceName string
    ---@param key string
    ---@return string?
    globals.GetResourceMetadata = function(resourceName, key)
        local manifest = globals.LoadResourceFile(resourceName, "fxmanifest.lua")
        if not manifest then return nil end
        return manifest:match("\n" .. key .. '%s+"([^"]*)"')
    end

    --- Gives an environment a load that reads CfxLua (its `name` hashes) and runs
    --- chunks in that environment, as a resource's own Lua state does.
    ---@param env table
    local function giveLoad(env)
        env.load = function(source, chunkName, mode, chunkEnv)
            if type(source) == "string" and (mode == nil or mode:find("t", 1, true)) then
                return CfxluaCache.Load(source, chunkName, chunkEnv or env)
            end
            return load(source, chunkName, mode, chunkEnv or env)
        end
    end

    -- Each resource's saved strings, by resource and key
    Mock.kvp = {}

    --- Reads a saved string of the current resource.
    ---@param key string
    ---@return string?
    globals.GetResourceKvpString = function(key)
        return (Mock.kvp[context.resource] or {})[key]
    end

    --- Saves a string for the current resource.
    ---@param key string
    ---@param value string
    globals.SetResourceKvp = function(key, value)
        Mock.kvp[context.resource] = Mock.kvp[context.resource] or {}
        Mock.kvp[context.resource][key] = value
    end

    --- Reads a saved int of the current resource, 0 when none.
    ---@param key string
    ---@return integer
    globals.GetResourceKvpInt = function(key)
        return math.tointeger(tonumber((Mock.kvp[context.resource] or {})[key])) or 0
    end

    --- Saves an int for the current resource.
    ---@param key string
    ---@param value integer
    globals.SetResourceKvpInt = function(key, value)
        globals.SetResourceKvp(key, tostring(value))
    end

    --- Deletes a saved value of the current resource.
    ---@param key string
    globals.DeleteResourceKvp = function(key)
        if Mock.kvp[context.resource] then
            Mock.kvp[context.resource][key] = nil
        end
    end

    -- exports(name, handler) registers an export of the current resource;
    -- exports[resource]:GetName(...) calls one, and fails when the resource is not
    -- started or has no such export
    local exportsMT = {
        __call = function(_, exportName, handler)
            resources[context.resource].exports[exportName] = handler
        end,
        __index = function(_, resourceName)
            return setmetatable({}, {
                __index = function(_, exportName)
                    return function(_, ...)
                        local resource = resources[resourceName]
                        if not resource or not resource.started then
                            error(("No such export %s in resource %s"):format(exportName, resourceName))
                        end

                        local handler = resource.exports[exportName]
                        if not handler then
                            error(("No such export %s in resource %s"):format(exportName, resourceName))
                        end

                        return proxy(handler, resourceName)(...)
                    end
                end,
            })
        end,
    }
    globals.exports = setmetatable({}, exportsMT)

    local handlers = {} -- event name -> list of { resource, handler }

    globals.AddEventHandler = function(eventName, handler)
        handlers[eventName] = handlers[eventName] or {}
        local registration = { resource = context.resource, handler = handler, name = eventName }
        table.insert(handlers[eventName], registration)
        return registration
    end

    --- Removes an event handler, by what AddEventHandler returned.
    ---@param registration table
    globals.RemoveEventHandler = function(registration)
        local list = type(registration) == "table" and handlers[registration.name]
        if not list then return end

        for index, entry in ipairs(list) do
            if entry == registration then
                table.remove(list, index)
                return
            end
        end
    end

    globals.RegisterCommand = function(commandName, handler)
        Mock.commands[commandName] = { resource = context.resource, handler = handler }
    end

    Mock.commands = {}

    --- Fires an event: runs each handler of a started resource, in that resource's
    --- context.
    ---@param name string
    ---@param ... any Event arguments.
    function Mock.trigger(name, ...)
        local arguments = table.pack(...)
        for _, registration in ipairs(handlers[name] or {}) do
            if resources[registration.resource] and resources[registration.resource].started then
                -- Another resource gets copies, as the game sends events as msgpack
                if registration.resource ~= context.resource then
                    local copied = table.pack(...)
                    for index = 1, copied.n do
                        copied[index] = copyAcross(copied[index], context.resource)
                    end

                    inContext(registration.resource, nil, registration.handler, table.unpack(copied, 1, copied.n))
                else
                    inContext(registration.resource, nil, registration.handler, table.unpack(arguments, 1, arguments.n))
                end
            end
        end
    end

    --- Fires a local event, as the game's TriggerEvent does.
    ---@param name string
    ---@param ... any Event arguments.
    globals.TriggerEvent = function(name, ...)
        Mock.trigger(name, ...)
    end

    --- Network events from the server arrive as plain events.
    ---@param name string
    ---@param handler function?
    globals.RegisterNetEvent = function(name, handler)
        if handler then
            globals.AddEventHandler(name, handler)
        end
    end

    --- Whether a resource is started, as the game says it: "started", "stopped" or
    --- "missing".
    ---@param name string
    ---@return string
    globals.GetResourceState = function(name)
        local resource = resources[name]
        if not resource then return "missing" end
        return resource.started and "started" or "stopped"
    end

    --- Starts a resource: loads its files in a new environment, then fires
    --- onResourceStart and onClientResourceStart.
    ---@param name string
    ---@param files string[] Paths relative to the repo root.
    ---@return table env The resource's globals.
    function Mock.start(name, files)
        local env = setmetatable({}, { __index = globals })
        env._G = env
        giveLoad(env)
        local resource = { name = name, env = env, exports = {}, started = true }
        resources[name] = resource

        for _, file in ipairs(files) do
            inContext(name, nil, CfxluaCache.LoadFile(file, env))
        end

        Mock.trigger("onResourceStart", name)
        Mock.trigger("onClientResourceStart", name)
        return env
    end

    --- Stops a resource: fires onResourceStop, then drops its threads and event
    --- handlers.
    ---@param name string
    function Mock.stop(name)
        if context.serverResources and context.serverResources[name] then
            Mock.stopServer(name)
        end

        Mock.trigger("onResourceStop", name)
        resources[name].started = false

        for index = #context.threads, 1, -1 do
            if context.threads[index].resource == name then
                table.remove(context.threads, index)
            end
        end

        for _, list in pairs(handlers) do
            for index = #list, 1, -1 do
                if list[index].resource == name then
                    table.remove(list, index)
                end
            end
        end
    end

    --- Runs a function inside a resource, for test commands.
    ---@param resource string
    ---@param body function
    ---@param ... any Arguments for body.
    ---@return any ... What body returns.
    function Mock.run(resource, body, ...)
        return inContext(resource, nil, body, ...)
    end

    --- Runs a function as a thread of a resource, for test code that waits.
    ---@param resource string
    ---@param body function
    function Mock.spawn(resource, body)
        newThread(body, resource)
    end

    context.inContext = inContext
    context.copyAcross = copyAcross
    context.giveLoad = giveLoad
end

return Runtime
