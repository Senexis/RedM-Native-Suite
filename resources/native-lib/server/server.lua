-- Named server callbacks, the server side of NativeLib.Server: each answers a
-- client's NativeLib.Server.Request. Each call is checked here before its handler
-- runs: its rate limit, its ace permission and its own check, so a modified client
-- can't skip them. Refusals go back as a status that the client turns into a text
-- in the player's language
--
-- The channel: a client sends "<resource>:lib:request" to the resource with the
-- callback, with a request id, the callback's name, its arguments and the resource
-- to answer, and gets "<that resource>:lib:answer" with the id, a status ("ok",
-- "denied", "limited", "missing" or "error") and what the handler returned.
-- Resources never see each other's calls

local Util <const> = NativeLib.Util

---@class NativeLibServer
local Server = NativeLib.Server or {}
NativeLib.Server = Server

-- This resource
local RESOURCE <const> = NativeLib.RESOURCE

-- The most calls of one player that may run here at once; more are refused as
-- limited
local MAX_RUNNING <const> = 8

-- The most arguments one call may send
local MAX_ARGUMENTS <const> = 32

-- The callbacks, by name: { handler, ace, check, reason, rateLimit, queue, audit,
-- busy }
local callbacks = {}

-- When each player's last calls ran, by player, then callback name: a list of
-- GetGameTimer times
local recentCalls = {}

-- How many calls of each player are running, by player
local running = {}

--- Checks whether a player has an ace permission.
---@param player integer The player's server id.
---@param ace string The ace permission.
---@return boolean
local function hasAce(player, ace)
    local result = IsPlayerAceAllowed(tostring(player), ace)
    return result == true or result == 1
end

--- Counts a call against a callback's rate limit, unless the limit is reached.
---@param player integer The player's server id.
---@param name string The callback's name.
---@param limit table { count, perMs }
---@return boolean allowed Whether the call is within the limit.
---@return integer? waitMs How long until the next call is allowed, when it is not.
local function countCall(player, name, limit)
    local now = GetGameTimer()
    recentCalls[player] = recentCalls[player] or {}
    local times = recentCalls[player][name] or {}
    recentCalls[player][name] = times

    -- Forget the calls older than the window
    while times[1] and now - times[1] >= limit.perMs do
        table.remove(times, 1)
    end

    if #times >= limit.count then return false, limit.perMs - (now - times[1]) end

    times[#times + 1] = now
    return true
end

--- Gets what a text reads as in the server console: a string as it is, or the key
--- of a marked text.
---@param text any
---@return string?
local function getLogText(text)
    if text == nil then return nil end
    if type(text) == "table" then
        return text.__nativeText or (text.__nativeGameText and tostring(text.__nativeGameText)) or json.encode(text)
    end
    return tostring(text)
end

--- Writes an audit entry for a call: prints it to the server console when audit is
--- true, or hands it to the callback's audit function, and fires the
--- "native-lib:audit" server event for logging resources either way.
---@param callback table The callback.
---@param entry table { resource, name, player, playerName, arguments, status, ok,
--- reason, time }
local function audit(callback, entry)
    if type(callback.audit) == "function" then
        local ok, failure = pcall(callback.audit, entry)
        if not ok then
            Util.Warn("A callback's audit function failed.", {
                { "Callback", entry.name },
                { "Error", failure },
            })
        end
    else
        local list = {}
        for index = 1, entry.arguments.n or #entry.arguments do
            list[index] = entry.arguments[index]
        end

        local arguments = #list > 0 and json.encode(list) or "[]"
        local outcome = entry.status == "ok" and (entry.ok and "ok" or "refused") or entry.status
        local reason = getLogText(entry.reason)
        print(("[%s] Audit: %s (%d) used %s %s: %s%s"):format(NativeLib.names.logName, entry.playerName, entry.player, entry.name, arguments, outcome, reason and (" (" .. reason .. ")") or ""))
    end

    TriggerEvent("native-lib:audit", entry)
end

--- Answers a call and audits it when its callback asks for that.
---@param call table { player, id, name, arguments, from, callback }
---@param status string "ok", "denied", "limited", "missing" or "error".
---@param results table? What the handler returned, packed, for "ok"; the reason,
--- packed, for "denied".
---@param waitMs integer? How long until the next call is allowed, for "limited".
local function answer(call, status, results, waitMs)
    TriggerClientEvent(call.from .. ":lib:answer", call.player, call.id, status, results, waitMs)

    if call.callback and call.callback.audit then
        local ok = status == "ok" and results[1] ~= false
        local reason = (status == "ok" or status == "denied") and results[2] or nil
        audit(call.callback, {
            resource = RESOURCE,
            name = call.name,
            player = call.player,
            playerName = GetPlayerName(tostring(call.player)) or tostring(call.player),
            arguments = call.arguments,
            status = status,
            ok = ok,
            reason = reason,
            time = os.time(),
        })
    end
end

--- Runs a call: checks it against its callback's rate limit, ace and check, then
--- runs the handler in a thread so it may wait, and answers with what it returned.
---@param call table { player, id, name, arguments, from }
local function runCall(call)
    local callback = callbacks[call.name]
    call.callback = callback
    if not callback then
        Util.Warn("A player asked for a callback that is not registered.", {
            { "Callback", call.name },
            { "Player", call.player },
        })
        return answer(call, "missing")
    end

    -- Refuse calls past the rate limit, then calls the player may not make
    if callback.rateLimit then
        local allowed, waitMs = countCall(call.player, call.name, callback.rateLimit)
        if not allowed then return answer(call, "limited", nil, waitMs) end
    end

    if callback.ace and not hasAce(call.player, callback.ace) then
        return answer(call, "denied", { n = 2, false, callback.reason })
    end

    local arguments = call.arguments
    if callback.check then
        local ok, allowed, reason = pcall(callback.check, call.player, table.unpack(arguments, 1, arguments.n))
        if not ok then
            Util.Warn("A callback's check failed. Refusing the call.", {
                { "Callback", call.name },
                { "Error", allowed },
            })
            return answer(call, "error")
        end

        if not allowed then
            return answer(call, "denied", { n = 2, false, reason or callback.reason })
        end
    end

    -- A handler that returns nothing answers true. A queued callback runs one call
    -- of each player at a time, in the order they came
    running[call.player] = (running[call.player] or 0) + 1
    Citizen.CreateThreadNow(function()
        if callback.queue then
            while callback.busy[call.player] do
                Wait(0)
            end

            callback.busy[call.player] = true
        end

        local results = table.pack(pcall(callback.handler, call.player, table.unpack(arguments, 1, arguments.n)))
        running[call.player] = math.max((running[call.player] or 1) - 1, 0)
        if callback.queue then
            callback.busy[call.player] = nil
        end

        if not results[1] then
            Util.Warn("A callback's handler failed.", {
                { "Callback", call.name },
                { "Player", call.player },
                { "Error", results[2] },
            })
            return answer(call, "error")
        end

        local returned = table.pack(table.unpack(results, 2, results.n))
        if returned.n == 0 or returned[1] == nil then
            returned[1] = true
            returned.n = math.max(returned.n, 1)
        end

        answer(call, "ok", returned)
    end)
end

RegisterNetEvent(RESOURCE .. ":lib:request", function(id, name, arguments, from)
    local player = source
    if math.type(id) ~= "integer" or type(name) ~= "string" or type(from) ~= "string" then
        return
    end
    if type(arguments) ~= "table" then
        arguments = { n = 0 }
    end

    arguments.n = math.min(math.type(arguments.n) == "integer" and arguments.n or #arguments, MAX_ARGUMENTS)
    local call = { player = player, id = id, name = name, arguments = arguments, from = from }
    if (running[player] or 0) >= MAX_RUNNING then return answer(call, "limited", nil, 1000) end

    runCall(call)
end)

-- Forget what a player who left called
AddEventHandler("playerDropped", function()
    recentCalls[source] = nil
    running[source] = nil
    for _, callback in pairs(callbacks) do
        callback.busy[source] = nil
    end
end)

--- Checks a callback's options, warning about the first one that is not valid.
---@param name string The callback's name, for the warning.
---@param options table The options.
---@return boolean ok
local function checkOptions(name, options)
    local where = { { "Callback", name } }
    if options.ace ~= nil and (type(options.ace) ~= "string" or options.ace == "") then
        Util.Warn("A callback's ace must be the ace permission's name. Not registering it.", where)
        return false
    end

    if options.check ~= nil and type(options.check) ~= "function" then
        Util.Warn("A callback's check must be a function. Not registering it.", where)
        return false
    end

    local limit = options.rateLimit
    if limit ~= nil and (type(limit) ~= "table" or math.type(limit.count) ~= "integer" or limit.count < 1 or type(limit.perMs) ~= "number" or limit.perMs <= 0) then
        Util.Warn("A callback's rateLimit must be { count = calls, perMs = milliseconds }. Not registering it.", where)
        return false
    end

    if options.queue ~= nil and type(options.queue) ~= "boolean" then
        Util.Warn("A callback's queue must be true or false. Not registering it.", where)
        return false
    end

    if options.audit ~= nil and type(options.audit) ~= "boolean" and type(options.audit) ~= "function" then
        Util.Warn("A callback's audit must be true or a function. Not registering it.", where)
        return false
    end

    return true
end

--- Registers a callback that clients call with NativeLib.Server.Request(name, ...).
--- Registering a name again replaces the callback.
---@param name string The callback's name, without a colon.
---@param handler fun(player: integer, ...): boolean?, ... The handler.
---@param options table? { ace?, check?, reason?, rateLimit?, queue?, audit? }: ace
--- is an ace permission the player needs; check is a function given the player and
--- the arguments that returns ok and a reason; reason is what a refused player is
--- told (the game's "This option is not available right now." by default);
--- rateLimit = { count, perMs } refuses calls past count per perMs milliseconds for
--- each player; queue = true runs one call of each player at a time, the later ones
--- waiting their turn; audit = true prints every call to the server console, or a
--- function gets each call's entry instead. Audited calls fire the
--- "native-lib:audit" server event too.
---@return boolean ok Whether the callback is registered.
function Server.RegisterCallback(name, handler, options)
    if type(name) ~= "string" or name == "" or name:find(":", 1, true) then
        Util.Warn("A callback needs a name without a colon. Not registering it.", {
            { "Callback", tostring(name) },
        })
        return false
    end

    if type(handler) ~= "function" then
        Util.Warn("A callback needs a handler function. Not registering it.", {
            { "Callback", name },
        })
        return false
    end

    options = options or {}
    if type(options) ~= "table" or not checkOptions(name, options) then return false end

    callbacks[name] = {
        handler = handler,
        ace = options.ace,
        check = options.check,
        reason = options.reason,
        rateLimit = options.rateLimit,
        queue = options.queue == true,
        audit = options.audit,
        busy = {},
    }
    return true
end

--- Removes a callback. Calls to it are answered as missing from then on.
---@param name string The callback's name.
function Server.RemoveCallback(name)
    callbacks[name] = nil
end
