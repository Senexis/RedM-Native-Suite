-- The resources that use a suite resource through its API (its consumers), from
-- the suite resource's side: each consumer registers one dispatcher function, as
-- functions don't cross resources as data, and the suite resource calls it to run
-- that consumer's handlers. A consumer listens to events in the "after" phase
-- (told once it happened) or the "before" phase (asked first, and can cancel it),
-- for its own things ("own") or every resource's ("all")

local Util <const> = NativeLib.Util

---@class NativeLibConsumers
---@field dispatchers table<string, function> The dispatcher each consumer
--- registered, by resource.
---@field listening table<string, table<string, boolean>> The resources listening
--- to each event, by "phase:scope:name" ("before:own:use", "after:all:close"), then
--- resource.
local Consumers = {
    dispatchers = {},
    listening = {},
}
NativeLib.Consumers = Consumers

-- An empty set of resources, for an event nobody listens to
local NOBODY <const> = {}

-- The listening keys made so far, by phase, scope and name, so no frame builds a
-- string
local listKeys = {
    before = { own = {}, all = {} },
    after = { own = {}, all = {} },
}

--- Gets the resource that invoked the current export, or this resource when called
--- locally.
---@return string resource The resource's name.
function Consumers.GetCaller()
    local resource = GetInvokingResource()
    if resource == nil or resource == "" then return NativeLib.RESOURCE end
    return resource
end

--- Checks that a call from another resource is about something it owns, such as
--- a menu it opened. Otherwise it warns once per call in the caller's debug mode.
---@param record table? The thing the call is about, with its owner; nil when it is
--- gone.
---@param call string The call's name, for the warning.
---@param message string The warning.
---@param details table? Rows added to the warning.
---@return boolean owned
function Consumers.CheckOwner(record, call, message, details)
    local caller = Consumers.GetCaller()
    if record and record.owner == caller then return true end

    local rows = { { "Call", call } }
    for _, row in ipairs(details or {}) do
        rows[#rows + 1] = row
    end

    Util.DebugWarn(caller, message, rows, "stale:" .. call)
    return false
end

--- Keeps a consumer's dispatcher, in place of one it registered before.
---@param resource string The consumer.
---@param dispatcher function Gets each message, and returns what the call asks
--- for.
function Consumers.Register(resource, dispatcher)
    Consumers.dispatchers[resource] = dispatcher
end

--- Adds the Register(dispatcher) and IsRegistered() exports. The start event can
--- arrive after a consumer registered, so its API asks IsRegistered first.
function Consumers.AddExports()
    exports("Register", function(dispatcher)
        Consumers.Register(Consumers.GetCaller(), dispatcher)
    end)

    exports("IsRegistered", function()
        return Consumers.Has(Consumers.GetCaller())
    end)
end

--- Adds an export that prints its errors instead of raising them in the caller,
--- naming the resource that called it.
---@param name string The export's name.
---@param handler function What the export runs.
---@param ... any What the export returns when the handler failed; nothing when
--- none are given.
function Consumers.AddExport(name, handler, ...)
    local failed = table.pack(...)
    exports(name, function(...)
        local results = table.pack(pcall(handler, ...))
        if not results[1] then
            Util.Error("A call from another resource failed:", {
                { "Call", ("%s.%s"):format(NativeLib.names.logName, name) },
                { "Resource", Consumers.GetCaller() },
                tostring(results[2]),
            })
            return table.unpack(failed, 1, failed.n)
        end

        return table.unpack(results, 2, results.n)
    end)
end

--- Checks whether a consumer has a dispatcher.
---@param resource string The consumer.
---@return boolean
function Consumers.Has(resource)
    return Consumers.dispatchers[resource] ~= nil
end

--- Forgets a consumer's dispatcher and which events it listens to, as when it
--- stops.
---@param resource string The consumer.
function Consumers.Forget(resource)
    Consumers.dispatchers[resource] = nil
    Consumers.ForgetListening(resource)
end

--- Checks whether a consumer is stopping or stopped, leaving a dead dispatcher.
--- This resource calls its own dispatcher locally, so it is never gone.
---@param resource string The consumer.
---@return boolean
local function isGone(resource)
    if resource == NativeLib.RESOURCE then return false end

    local state = GetResourceState(resource)
    return state == "stopping" or state == "stopped"
end

--- Calls a consumer's dispatcher, printing its errors and skipping a stopped one.
--- In debug mode the message is marked timed for the slow warnings.
---@param resource string The consumer.
---@param message table The call, such as { call = "event", name, event }.
---@return any result What the dispatcher returned; nil when it failed, none is
--- registered or the consumer is gone.
function Consumers.Call(resource, message)
    local dispatcher = Consumers.dispatchers[resource]
    if not dispatcher or isGone(resource) then return nil end

    if Util.IsDebug(resource) then
        message.timed = true
    end

    local ok, result = pcall(dispatcher, message)
    if not ok then
        -- It stopped while its handlers ran
        if isGone(resource) then return nil end

        Util.Error("A consumer's dispatcher failed:", {
            { "Resource", resource },
            tostring(result),
        })
        return nil
    end

    return result
end

--- Gets the resources listening to an event in a phase and scope.
---@param phase string "before" or "after".
---@param scope string "own" or "all".
---@param name string The event's name.
---@return table<string, boolean> resources
function Consumers.GetListening(phase, scope, name)
    local byScope = listKeys[phase][scope]
    local listKey = byScope[name]
    if not listKey then
        listKey = phase .. ":" .. scope .. ":" .. name
        byScope[name] = listKey
    end

    return Consumers.listening[listKey] or NOBODY
end

--- Starts or stops sending a consumer an event.
---@param resource string The consumer.
---@param name string The event's name.
---@param phase string "before" or "after".
---@param all boolean True for every resource's things, false for its own.
---@param on boolean Whether it listens.
function Consumers.SetListening(resource, name, phase, all, on)
    local listKey = ("%s:%s:%s"):format(phase, all and "all" or "own", name)
    local resources = Consumers.listening[listKey] or {}
    resources[resource] = on and true or nil
    Consumers.listening[listKey] = next(resources) and resources or nil
end

--- Forgets which events a consumer listens to, as when it stops or registers again.
---@param resource string The consumer.
function Consumers.ForgetListening(resource)
    for listKey, resources in pairs(Consumers.listening) do
        resources[resource] = nil
        if not next(resources) then
            Consumers.listening[listKey] = nil
        end
    end
end

--- Gets who hears an event in a phase: the owner first, then every resource
--- listening to all, each with whether it hears it as another's.
---@param phase string "before" or "after".
---@param name string The event's name.
---@param owner string? The resource whose thing it is; nil for an event of the
--- suite resource's own, which every listener hears as its own.
---@param toOwner boolean? Whether the owner gets it even when it doesn't listen.
---@return table hearers A list of { resource, all }.
local function getHearers(phase, name, owner, toOwner)
    local hearers = {}
    local listeningAll = Consumers.GetListening(phase, "all", name)
    if owner == nil then
        for resource in pairs(Consumers.GetListening(phase, "own", name)) do
            hearers[#hearers + 1] = { resource, false }
        end
    elseif toOwner or listeningAll[owner] or Consumers.GetListening(phase, "own", name)[owner] then
        hearers[1] = { owner, false }
    end

    for resource in pairs(listeningAll) do
        if resource ~= owner and not (owner == nil and Consumers.GetListening(phase, "own", name)[resource]) then
            hearers[#hearers + 1] = { resource, true }
        end
    end

    return hearers
end

--- Tells the "after" listeners of an event: the owner once (also when it listens to
--- every resource's), then every resource listening to all.
---@param owner string? The resource whose thing it is; nil for the suite
--- resource's own events.
---@param name string The event's name, such as "close".
---@param event table The event.
---@param toOwner boolean? Whether the owner gets it even when it doesn't listen,
--- as for events its API follows.
function Consumers.Emit(owner, name, event, toOwner)
    for _, hearer in ipairs(getHearers("after", name, owner, toOwner)) do
        Consumers.Call(hearer[1], {
            call = "event",
            name = name,
            event = event,
            all = hearer[2] or nil,
        })
    end
end

--- Asks the "before" listeners of an event, owner first; any of them can cancel
--- it. In debug mode a slow listener is warned about.
---@param owner string? The resource whose thing it is; nil for the suite
--- resource's own events.
---@param name string The event's name.
---@param event table The event.
---@param details table? Detail lines that say where it happened, for the warnings
--- and the trace.
---@return boolean allowed False when a listener canceled the event.
function Consumers.Check(owner, name, event, details)
    for _, hearer in ipairs(getHearers("before", name, owner)) do
        local resource = hearer[1]
        local startMs = Util.GetClockMs()
        local allowed = Consumers.Call(resource, {
            call = "before",
            name = name,
            event = event,
            all = hearer[2] or nil,
        })

        local lines = { { "Event", name } }
        for index, detail in ipairs(details or {}) do
            table.insert(lines, index, detail)
        end

        Util.WarnIfSlow(resource, 'A "before" handler', Util.GetClockMs() - startMs, lines)
        if allowed == false then
            lines[#lines + 1] = { "Canceled by", resource }
            Util.Trace('A "before" handler canceled an event:', lines)
            return false
        end
    end

    return true
end
