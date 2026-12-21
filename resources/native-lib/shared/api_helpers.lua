-- The helpers every suite resource's API file (client/api.lua, which other
-- resources load) shares. An API file runs in the resource that loads it, so it
-- loads the library there first. ApiHelpers.Create gives one API its helpers

---@class NativeLibApiHelpers
local ApiHelpers = {}
NativeLib.ApiHelpers = ApiHelpers

-- The warning for a phase other than "before" or "after"
local PHASE_MESSAGE <const> = 'The phase option is "before" or "after". Not listening.'

-- The scopes whose listeners hear an event about this resource's own thing, and
-- about another resource's
local OWN_SCOPES <const> = { "own", "all" }
local ALL_SCOPES <const> = { "all" }

-- An empty set of handlers, for an event nobody listens to
local NOTHING <const> = {}

--- Creates the registry of one API's event listeners (see helpers.CreateListeners).
---@param helpers table The API's helpers.
---@param apiOptions table The options the helpers were made with.
---@param options table The registry's options.
---@return table listeners
local function createListeners(helpers, apiOptions, options)
    local listeners = {}
    local cancelable = options.cancelable or NOTHING
    local localEvents = options.localEvents or NOTHING
    local handlerMessage = options.handlerMessage or ("%s.AddEventHandler needs a handler function. Not listening."):format(apiOptions.logName)

    -- The kept handlers, by "phase:scope:name": { name, phase, all, handlers }
    local records = {}

    --- Checks whether a name is one of the API's events.
    ---@param name any The name.
    ---@return boolean
    local function isEvent(name)
        if type(options.events) == "function" then return options.events(name) == true end
        if options.events[name] then return true end
        return false
    end

    --- Gets the warning that refuses a listener, or nil for one we keep.
    ---@param name any The event's name.
    ---@param handler any The handler.
    ---@param phase any The phase.
    ---@return string? message
    local function getRefusal(name, handler, phase)
        if not isEvent(name) then return options.unknownMessage end
        if type(handler) ~= "function" then return handlerMessage end
        if phase ~= "before" and phase ~= "after" then return PHASE_MESSAGE end
        if phase == "before" and not cancelable[name] then return options.beforeMessage end
        return nil
    end

    --- Tells the suite resource whether we listen to a record's event, unless
    --- the API raises that event itself or the suite resource doesn't ask.
    ---@param record table The record.
    ---@param on boolean Whether we listen.
    local function tellCore(record, on)
        if not options.listening or localEvents[record.name] then return end
        if not helpers.IsRunning() then return end

        if options.listening == "name" then
            helpers.GetCore():SetListening(record.name, on)
        else
            helpers.GetCore():SetListening(record.name, record.phase, record.all, on)
        end
    end

    --- Checks and keeps a handler, warning when it is refused. The suite resource
    --- hears of an event when its first handler comes and its last one goes.
    ---@param name any The event's name.
    ---@param handler any The handler.
    ---@param phase string? "before" or "after" (the default).
    ---@param all boolean? Whether it hears every resource's things, not only ours.
    ---@return fun() off Stops listening; does nothing for a refused handler.
    ---@return boolean added False when the handler was refused.
    function listeners.Add(name, handler, phase, all)
        phase = phase or "after"
        local refusal = getRefusal(name, handler, phase)
        if refusal then
            helpers.PrintWarning(refusal, { { "Event", tostring(name) } })
            return function() end, false
        end

        -- Keep the handler, telling the suite resource when it is the first of its kind
        local key = ("%s:%s:%s"):format(phase, all and "all" or "own", name)
        if not records[key] then
            records[key] = { name = name, phase = phase, all = all == true, handlers = {} }
            tellCore(records[key], true)
        end

        records[key].handlers[handler] = true
        return function()
            local record = records[key]
            if not record then return end

            record.handlers[handler] = nil
            if next(record.handlers) == nil then
                records[key] = nil
                tellCore(record, false)
            end
        end, true
    end

    --- Gets the handlers of an event in one phase and scope.
    ---@param name string The event's name.
    ---@param phase string "before" or "after".
    ---@param scope string "own" or "all".
    ---@return table<function, boolean> handlers
    function listeners.GetHandlers(name, phase, scope)
        local record = records[("%s:%s:%s"):format(phase, scope, name)]
        if not record then return NOTHING end
        return record.handlers
    end

    --- Runs every after handler of an event, each in a thread of its own. An
    --- event about our own thing reaches the handlers of every resource's too.
    ---@param name string The event's name.
    ---@param event table|fun(): table The event, or a function that makes one
    --- for each handler.
    ---@param all boolean? Whether the event is about another resource's thing.
    ---@param what string? What runs, for the error; "An event handler" by default.
    function listeners.RunAfter(name, event, all, what)
        for _, scope in ipairs(all and ALL_SCOPES or OWN_SCOPES) do
            for handler in pairs(listeners.GetHandlers(name, "after", scope)) do
                if type(event) == "function" then
                    helpers.RunInThread(handler, event(), what)
                else
                    helpers.RunInThread(handler, event, what)
                end
            end
        end
    end

    --- Runs every before handler of an event at once, until one cancels it by
    --- returning false or calling event:Cancel().
    ---@param name string The event's name.
    ---@param event table The event; it gets Cancel.
    ---@param all boolean? Whether the event is about another resource's thing.
    ---@param onCancel fun(reason: any)? Gets what event:Cancel(reason) was given.
    ---@return boolean continue False when a handler canceled the event.
    function listeners.RunBefore(name, event, all, onCancel)
        local canceled = false
        event.Cancel = function(_, reason)
            canceled = true
            if onCancel then
                onCancel(reason)
            end
        end

        for _, scope in ipairs(all and ALL_SCOPES or OWN_SCOPES) do
            for handler in pairs(listeners.GetHandlers(name, "before", scope)) do
                local ok, result = pcall(handler, event)
                if not ok then
                    helpers.PrintError("A before handler", result)
                elseif result == false then
                    canceled = true
                end

                if canceled then return false end
            end
        end

        return true
    end

    --- Answers a message of the suite resource that carries an event: "event" runs
    --- the after handlers, "before" runs the before handlers and answers whether
    --- the event goes on. Any other call is ignored.
    ---@param message table { call = "event" | "before", name, event, all }.
    ---@param makeEvent fun(event: table?): table Makes the event the handlers get
    --- from the one the suite resource sent; an after handler gets one of its own.
    ---@return boolean? continue False from "before" when a handler canceled the
    --- event; nil for any other call.
    function listeners.Dispatch(message, makeEvent)
        -- Happens after an event, for our listeners
        if message.call == "event" then
            listeners.RunAfter(message.name, function()
                return makeEvent(message.event)
            end, message.all)

        -- Happens before a cancelable event; the handlers run at once and may cancel it
        elseif message.call == "before" then
            return listeners.RunBefore(message.name, makeEvent(message.event), message.all)
        end

        return nil
    end

    --- Tells the suite resource again of every event we listen to, as after it
    --- restarted.
    function listeners.ResendListening()
        for _, record in pairs(records) do
            tellCore(record, true)
        end
    end

    return listeners
end

--- Creates the helpers of one API, bound to its suite resource.
---@param options table { core, logName, namespace }: the suite resource's name,
--- its log name (such as "NativeWanted") and the API's global table, whose unset
--- value clears a key.
---@return table helpers GetCore, IsRunning, PrintWarning, PrintError, RunInThread,
--- Register, SetThroughCore, SetIfRunning, SetEach and CreateListeners.
function ApiHelpers.Create(options)
    local helpers = {}
    local resource = GetCurrentResourceName()

    --- Gets the suite resource's exports.
    ---@return table exports
    function helpers.GetCore()
        return exports[options.core]
    end

    --- Checks whether the suite resource runs, so calls made before it started
    --- don't raise errors.
    ---@return boolean
    function helpers.IsRunning()
        return GetResourceState(options.core) == "started"
    end

    --- Prints a warning in the suite resource's shape, naming this resource.
    ---@param message string A sentence saying what is wrong and what we do about it.
    ---@param details table? Detail lines: { label, value } pairs.
    function helpers.PrintWarning(message, details)
        local lines = {
            ("[%s] Warning: %s"):format(options.logName, message),
            ("  Resource: %s"):format(resource),
        }
        for _, detail in ipairs(details or {}) do
            lines[#lines + 1] = ("  %s: %s"):format(detail[1], tostring(detail[2]))
        end

        print(table.concat(lines, "\n"))
    end

    --- Prints an error raised by one of this resource's handlers.
    ---@param what string What failed, such as "An event handler".
    ---@param reason any The error.
    function helpers.PrintError(what, reason)
        print(("[%s] Error: %s failed:\n  Resource: %s\n  %s"):format(options.logName, what, resource, tostring(reason)))
    end

    --- Runs a handler in a thread of its own, printing what it raised.
    ---@param handler function The handler.
    ---@param event table Its event.
    ---@param what string? What runs, for the error; "An event handler" by default.
    function helpers.RunInThread(handler, event, what)
        CreateThread(function()
            local ok, reason = pcall(handler, event)
            if not ok then
                helpers.PrintError(what or "An event handler", reason)
            end
        end)
    end

    --- Sets a key through one of the suite resource's setter exports, warning when
    --- it refused the value.
    ---@param call string The export, such as "SetCardKey".
    ---@param details table Detail lines that say what was set; the problem is
    --- added to them.
    ---@param ... any The export's arguments.
    ---@return boolean ok False when the suite resource is stopped or refused it.
    function helpers.SetThroughCore(call, details, ...)
        if not helpers.IsRunning() then return false end

        local core = helpers.GetCore()
        local ok, problem = core[call](core, ...)
        if not ok then
            details[#details + 1] = { "Problem", problem }
            helpers.PrintWarning("A value was refused. Ignoring it.", details)
            return false
        end

        return true
    end

    --- Sets a key through one of the suite resource's setter exports like
    --- SetThroughCore, except that a stopped suite resource takes it: the API keeps
    --- the value and gives it again when the suite resource registers.
    ---@param call string The export, such as "SetCardKey".
    ---@param details table Detail lines that say what was set; the problem is
    --- added to them.
    ---@param ... any The export's arguments.
    ---@return boolean ok False when the suite resource refused the value.
    function helpers.SetIfRunning(call, details, ...)
        if not helpers.IsRunning() then return true end
        return helpers.SetThroughCore(call, details, ...)
    end

    --- Registers this resource with the suite resource and runs what gives it the
    --- values we set. It does nothing when the suite resource isn't running or has
    --- this resource registered already, as when a late start event arrives after
    --- the player joined.
    ---@param handler (fun(message: table): any)? Gets what the suite resource asks
    --- of this resource; one that ignores it all when nil.
    ---@param restore fun()? Runs once registered, to give the suite resource the
    --- keys, events and state we kept.
    ---@return boolean registered Whether it registered now.
    function helpers.Register(handler, restore)
        if not helpers.IsRunning() then return false end

        local core = helpers.GetCore()
        if core:IsRegistered() then return false end

        core:Register(handler or function() end)
        if restore then
            restore()
        end

        return true
    end

    --- Sets keys through Set(key, value) one at a time, as Update and Set(table) do.
    ---@param handle table The handle.
    ---@param patch any Key -> new value; the API's unset value clears one.
    ---@return boolean ok False when any key was refused.
    function helpers.SetEach(handle, patch)
        local ok = true
        for key, value in pairs(type(patch) == "table" and patch or {}) do
            if value == options.namespace.unset then
                value = nil
            end

            if not handle:Set(key, value) then
                ok = false
            end
        end

        return ok
    end

    --- Creates the registry of this API's event listeners. It checks and keeps
    --- each handler by event, phase and scope, tells the suite resource which
    --- events we listen to, and runs the handlers of an event.
    ---@param listenerOptions table events (the API's set of event names, or a
    --- function that checks a name), cancelable (the events with a before
    --- phase), localEvents (the events the API raises itself, such as "start"),
    --- listening ("phase" for SetListening(name, phase, all, on), "name" for
    --- SetListening(name, on), nil when the suite resource doesn't ask), and the
    --- warnings unknownMessage, beforeMessage and handlerMessage.
    ---@return table listeners Add, GetHandlers, RunAfter, RunBefore, Dispatch and
    --- ResendListening.
    function helpers.CreateListeners(listenerOptions)
        return createListeners(helpers, options, listenerOptions)
    end

    return helpers
end

--- Lowers a name's first letter, so SetTitle sets the title key.
---@param text string The name after Set or Get, such as "Title".
---@return string key
function ApiHelpers.LowerFirstLetter(text)
    return text:sub(1, 1):lower() .. text:sub(2)
end

--- Makes an __index function that makes Set<Key> and Get<Key> methods on the fly.
--- Named methods win.
---@param methods table The named methods of the handle's kind.
---@return fun(handle: table, key: any): any index
function ApiHelpers.CreateDynamicIndex(methods)
    return function(_, key)
        -- Use the named method when there is one
        local method = methods[key]
        if method then return method end
        if type(key) ~= "string" then return nil end

        -- Make Set<Key>(value) as Set("<key>", value), and Get<Key>() as Get("<key>")
        local name = key:match("^Set(%u.*)$")
        if name then
            return function(handle, value)
                return handle:Set(ApiHelpers.LowerFirstLetter(name), value)
            end
        end

        name = key:match("^Get(%u.*)$")
        if name then
            return function(handle)
                return handle:Get(ApiHelpers.LowerFirstLetter(name))
            end
        end
    end
end

--- Makes an __index function for an API's own table that makes Set<Key>(value)
--- and Get<Key>() on the fly, as API.Set("<key>", value) and API.Get("<key>").
---@param namespace table The API's table, with Set and Get.
---@return fun(namespace: table, name: any): function? index
function ApiHelpers.CreateNamespaceIndex(namespace)
    return function(_, name)
        if type(name) ~= "string" then return nil end

        -- Make Set<Key>(value) as Set("<key>", value), and Get<Key>() as Get("<key>")
        local key = name:match("^Set(%u.*)$")
        if key then
            return function(value)
                return namespace.Set(ApiHelpers.LowerFirstLetter(key), value)
            end
        end

        key = name:match("^Get(%u.*)$")
        if key then
            return function()
                return namespace.Get(ApiHelpers.LowerFirstLetter(key))
            end
        end
    end
end
