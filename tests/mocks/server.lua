-- The server side as the one player sees it: server resources in their own
-- environments, events both ways (copied as msgpack would) and aces

local CfxluaCache = require("support.cfxlua_cache")

local Server = {}

--- Installs the server side into the mock.
---@param Mock table The mock, from require("mocks").
---@param context table The state the mock's parts share.
function Server.Install(Mock, context)
    local globals = context.globals
    local inContext = context.inContext
    local copyAcross = context.copyAcross
    local giveLoad = context.giveLoad

    -- The ace permissions the mock's server gives the player, by name; others are
    -- denied
    Mock.aces = {}

    -- The player's server id
    Mock.serverId = 1

    -- Whether the server is reachable; false drops every event sent to it, as a lost
    -- connection
    Mock.serverOnline = true

    -- Every event the client sent to the server: { name, args }
    Mock.serverEvents = {}

    local serverHandlers = {} -- event name -> list of { resource, handler }
    local serverResources = {} -- name -> env
    context.serverResources = serverResources

    --- Fires an event on the server: runs each handler of a server resource, with
    --- source set.
    ---@param name string
    ---@param sourceId any What the handlers read as source.
    ---@param ... any Event arguments.
    local function triggerServer(name, sourceId, ...)
        for _, registration in ipairs(serverHandlers[name] or {}) do
            local env = serverResources[registration.resource]
            if env then
                local previous = rawget(env, "source")
                rawset(env, "source", sourceId)
                inContext("server:" .. registration.resource, nil, registration.handler, ...)
                rawset(env, "source", previous)
            end
        end
    end

    --- Copies event arguments as the network does, which is msgpack too.
    ---@param ... any
    ---@return table arguments Packed.
    local function copyEventArgs(...)
        local arguments = table.pack(...)
        for index = 1, arguments.n do
            arguments[index] = copyAcross(arguments[index], context.resource)
        end

        return arguments
    end

    --- Sends an event from the client to the server, unless the server is offline.
    ---@param name string
    ---@param ... any The event's arguments.
    function Mock.sendToServer(name, ...)
        local arguments = copyEventArgs(...)
        Mock.serverEvents[#Mock.serverEvents + 1] = { name = name, args = arguments }
        if Mock.serverOnline then
            triggerServer(name, Mock.serverId, table.unpack(arguments, 1, arguments.n))
        end
    end

    globals.TriggerServerEvent = Mock.sendToServer

    --- Writes a value as JSON, enough for the server's log lines.
    ---@param value any
    ---@return string
    local function encodeJson(value)
        local valueType = type(value)
        if valueType == "string" then return ("%q"):format(value) end
        if valueType ~= "table" then return tostring(value) end

        local parts = {}
        if value.n or #value > 0 then
            for index = 1, value.n or #value do
                parts[#parts + 1] = encodeJson(value[index])
            end
            return "[" .. table.concat(parts, ",") .. "]"
        end

        for key, item in pairs(value) do
            parts[#parts + 1] = ("%q:%s"):format(tostring(key), encodeJson(item))
        end
        table.sort(parts)
        return "{" .. table.concat(parts, ",") .. "}"
    end

    --- Starts a resource's server side: loads its server files in their own
    --- environment, with the server's natives.
    ---@param name string
    ---@param files string[] Paths relative to the repo root.
    ---@return table env The server side's globals.
    function Mock.startServer(name, files)
        local env = setmetatable({}, { __index = globals })
        env._G = env
        giveLoad(env)
        env.IsDuplicityVersion = function()
            return true
        end
        env.GetCurrentResourceName = function()
            return name
        end
        env.AddEventHandler = function(eventName, handler)
            serverHandlers[eventName] = serverHandlers[eventName] or {}
            table.insert(serverHandlers[eventName], { resource = name, handler = handler })
        end
        env.RegisterNetEvent = function(eventName, handler)
            if handler then
                env.AddEventHandler(eventName, handler)
            end
        end
        env.TriggerEvent = function(eventName, ...)
            triggerServer(eventName, "", ...)
        end
        env.TriggerClientEvent = function(eventName, target, ...)
            if target == Mock.serverId or target == -1 then
                local arguments = copyEventArgs(...)
                Mock.trigger(eventName, table.unpack(arguments, 1, arguments.n))
            end
        end
        env.IsPlayerAceAllowed = function(_, ace)
            return Mock.aces[ace] == true
        end
        env.GetPlayerName = function()
            return "Sim Player"
        end
        env.GetPlayers = function()
            return { tostring(Mock.serverId) }
        end
        env.exports = Server.NewExports(Mock, name)
        env.json = { encode = encodeJson }
        env.os = os
        serverResources[name] = env

        for _, file in ipairs(files) do
            inContext("server:" .. name, nil, CfxluaCache.LoadFile(file, env))
        end

        return env
    end

    --- Stops a resource's server side: drops its event handlers and threads.
    ---@param name string
    function Mock.stopServer(name)
        serverResources[name] = nil
        for _, list in pairs(serverHandlers) do
            for index = #list, 1, -1 do
                if list[index].resource == name then
                    table.remove(list, index)
                end
            end
        end

        for index = #context.threads, 1, -1 do
            if context.threads[index].resource == "server:" .. name then
                table.remove(context.threads, index)
            end
        end
    end

    --- Calls a server resource's export as another resource would, which its
    --- GetInvokingResource reads.
    ---@param invoker string? The calling resource.
    ---@param resource string The server resource.
    ---@param exportName string
    ---@param ... any The export's arguments.
    ---@return any ... What the export returns.
    function Mock.callServerExport(invoker, resource, exportName, ...)
        local handler = (Mock.serverExports[resource] or {})[exportName]
        if not handler then
            error(("No such server export %s in resource %s"):format(exportName, resource))
        end

        return inContext("server:" .. resource, invoker, handler, ...)
    end
end

--- Makes a server resource's exports: exports(name, handler) registers one in
--- Mock.serverExports, and exports[resource]:Name(...) calls one as this resource.
---@param Mock table The mock.
---@param owner string The server resource the exports belong to.
---@return table exports
function Server.NewExports(Mock, owner)
    -- Each server resource's exports by name
    Mock.serverExports = Mock.serverExports or {}
    Mock.serverExports[owner] = {}

    return setmetatable({}, {
        __call = function(_, exportName, handler)
            Mock.serverExports[owner][exportName] = handler
        end,
        __index = function(_, resource)
            return setmetatable({}, {
                __index = function(_, exportName)
                    return function(_, ...)
                        return Mock.callServerExport(owner, resource, exportName, ...)
                    end
                end,
            })
        end,
    })
end

return Server
