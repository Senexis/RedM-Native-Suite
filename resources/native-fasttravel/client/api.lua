-- Native Fast Travel API, loaded in any resource with:
--     client_script "@native-fasttravel/client/api.lua"
-- It defines the global NativeFastTravel in that resource. The menu this
-- resource opens is copied into native-fasttravel and belongs to this resource;
-- event handlers stay here, and native-fasttravel calls our dispatcher when one
-- of our events happens

if NativeFastTravel and NativeFastTravel.__api then return end

-- The resource we talk to
local CORE <const> = "native-fasttravel"

-- The events, and those that have a before phase
local EVENTS <const> = {
    open = true,
    close = true,
    focus = true,
    region = true,
    select = true,
}
local CANCELABLE <const> = { select = true }

NativeFastTravel = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeFastTravel] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeFastTravel",
    namespace = NativeFastTravel,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local copy <const> = NativeLib.Util.Copy
local registerWithCore <const> = helpers.Register

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    cancelable = CANCELABLE,
    listening = "phase",
    unknownMessage = "The fast travel menu has no event by this name. Not listening.",
    beforeMessage = 'Only "select" has a "before" phase. Not listening.',
})

-- The menu's keys as this resource last set them
local menuKeys = {}

---@class FastTravelDestination
---@field id any The destination's id.
local Destination = {}

--- Reads a position: a vector3, or a table with x, y and z.
---@param value any
---@return table? position { x, y, z }; nil when it isn't one.
local function readPosition(value)
    if value == nil then return nil end

    local ok, x, y, z = pcall(function()
        return tonumber(value.x), tonumber(value.y), tonumber(value.z)
    end)
    if not ok or not x or not y or not z then return nil end
    return { x = x, y = y, z = z }
end

--- Copies destinations to send, with their positions as plain tables.
---@param destinations any The destinations.
---@return any destinations
local function copyDestinations(destinations)
    if type(destinations) ~= "table" then return destinations end

    local result = {}
    for index, destination in ipairs(destinations) do
        local entry = copy(destination)
        if type(destination) == "table" and destination.position ~= nil then
            entry.position = readPosition(destination.position) or false
        end

        result[index] = entry
    end

    return result
end

--- Marks a text the game already has, by its text key, for a label, description
--- or footer.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text.
function NativeFastTravel.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- The menu
-- ===================================================================

--- Opens the fast travel menu, owned by this resource. Call it from a thread: it
--- waits for the game to let the menu's UI app launch.
---@param options table destinations (required), header, regions, region,
--- bounty, interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "empty",
--- "busy", "options", "stopped" or an interrupt's reason.
function NativeFastTravel.Open(options)
    if not isRunning() then return false, "stopped" end
    if type(options) ~= "table" then
        printWarning("NativeFastTravel.Open needs an options table. Not opening.")
        return false, "options"
    end

    local sent = copy(options)
    sent.destinations = copyDestinations(options.destinations)
    local ok, reason = getCore():Open(sent)
    if ok then
        menuKeys = copy(options)
    end

    return ok, reason
end

--- Merges keys into the menu this resource has open. A new destinations list
--- replaces the old one, and false clears bounty.
---@param keys table Any of header, destinations, bounty.
---@return boolean ok False when this resource has no menu open.
function NativeFastTravel.Update(keys)
    if not isRunning() or type(keys) ~= "table" then return false end

    local sent = copy(keys)
    if keys.destinations ~= nil then
        sent.destinations = copyDestinations(keys.destinations)
    end

    if getCore():Update(sent) ~= true then return false end

    for key, value in pairs(keys) do
        if value == false then
            menuKeys[key] = nil
        else
            menuKeys[key] = copy(value)
        end
    end

    return true
end

--- Sets one key of the menu this resource has open, or several with a table.
--- Same as NativeFastTravel.Set<Key>(value).
---@param key string|table header, destinations or bounty, or a table of them.
---@param value any Its new value; false clears bounty.
---@return boolean ok False when this resource has no menu open.
function NativeFastTravel.Set(key, value)
    if type(key) == "table" then return NativeFastTravel.Update(key) end
    return NativeFastTravel.Update({ [key] = value })
end

--- Gets one key of the menu as this resource last set it. Same as
--- NativeFastTravel.Get<Key>().
---@param key string An Open option, such as header, destinations or bounty.
---@return any value A copy.
function NativeFastTravel.Get(key)
    return copy(menuKeys[key])
end

local DestinationMetatable <const> = { __index = createDynamicIndex(Destination) }

--- Finds a destination in the menu's keys.
---@param id any The destination's id.
---@return table? destination
local function findDestination(id)
    for _, destination in ipairs(menuKeys.destinations or {}) do
        if destination.id == id then return destination end
    end

    return nil
end

--- Gets the handle of a destination in the menu this resource has open.
---@param id any The destination's id.
---@return FastTravelDestination? destination Nil when the menu doesn't have it.
function NativeFastTravel.GetDestination(id)
    if not findDestination(id) then return nil end
    return setmetatable({ id = id }, DestinationMetatable)
end

--- Sets one key of the destination, or several with a table; nil clears a key.
--- The menu gets its destinations again, and the focus stays.
---@param key string|table The destination key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the destination or the menu is gone.
function Destination:Set(key, value)
    local patch = type(key) == "table" and key or { [key] = value }
    local list = copy(menuKeys.destinations or {})
    for _, destination in ipairs(list) do
        if destination.id == self.id then
            for name, entry in pairs(patch) do
                if name ~= "id" then
                    destination[name] = entry
                end
            end

            if type(key) ~= "table" and value == nil then
                destination[key] = nil
            end

            return NativeFastTravel.Update({ destinations = list })
        end
    end

    return false
end

--- Sets several keys at once, as destination:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function Destination:Update(patch)
    return self:Set(type(patch) == "table" and patch or {})
end

--- Gets one key of the destination as this resource last set it. Same as
--- destination:Get<Key>().
---@param key string? The destination key; nil gives a copy of the destination.
---@return any value
function Destination:Get(key)
    local destination = findDestination(self.id)
    if not destination or key == nil then return copy(destination) end
    return copy(destination[key])
end

-- NativeFastTravel.Set<Key>(value) as NativeFastTravel.Set("<key>", value), and
-- NativeFastTravel.Get<Key>() as NativeFastTravel.Get("<key>")
setmetatable(NativeFastTravel, { __index = ApiHelpers.CreateNamespaceIndex(NativeFastTravel) })

--- Closes the menu this resource has open.
---@return boolean ok False when this resource has no menu open.
function NativeFastTravel.Close()
    return isRunning() and getCore():Close() == true
end

--- Checks whether a fast travel menu is open, this resource's or another's.
---@return boolean open
function NativeFastTravel.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Gets the focused destination of the open menu, as events describe it.
---@return table? destination { destination, price, region, data }; nil when no
--- menu is open or nothing is focused.
function NativeFastTravel.GetFocused()
    if not isRunning() then return nil end
    return getCore():GetFocused()
end

--- Turns native-fasttravel's debug printing on or off, as the
--- native_fasttravel_debug convar does.
---@param on boolean True turns it on.
function NativeFastTravel.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to a menu event: "open", "close", "focus", "region" or "select". A
--- "before" handler ("select" only) cancels the pick with false or
--- event:Cancel(reason), and must not wait.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@param options table? { phase = "before" | "after", allResources = boolean }.
---@return fun() off Stops listening.
function NativeFastTravel.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local off = listeners.Add(name, handler, options.phase, options.allResources == true)
    return off
end

--- Runs what native-fasttravel asks of this resource.
---@param message table { call = "event" | "before", name, event, all }.
---@return any result False from "before" when a handler canceled the event.
local function dispatch(message)
    -- Happens after an event, for our listeners
    if message.call == "event" then
        listeners.RunAfter(message.name, function()
            return copy(message.event or {})
        end, message.all)

    -- Happens before a pick; the handlers run at once and may cancel it, with a reason
    -- to show
    elseif message.call == "before" then
        return listeners.RunBefore(message.name, copy(message.event or {}), message.all, function(reason)
            if reason ~= nil and not message.all then
                getCore():Refuse(reason)
            end
        end)
    end

    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-fasttravel and tells it which events we listen to.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, listeners.ResendListening)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE then
        register()
    end
end)

register()
