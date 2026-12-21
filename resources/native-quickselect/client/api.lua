-- Native Quick Select API, loaded in any resource with:
--     client_script "@native-quickselect/client/api.lua"
-- It defines the global NativeQuickSelect in that resource. Items are copied into
-- native-quickselect and belong to this resource; event handlers stay here, and
-- native-quickselect calls our dispatcher when one of our events happens. When
-- native-quickselect restarts, we give it everything again

if NativeQuickSelect and NativeQuickSelect.__api then return end

-- This resource, and the resource we talk to
local RESOURCE <const> = GetCurrentResourceName()
local CORE <const> = "native-quickselect"

-- The events, and those that have a before phase
local EVENTS <const> = {
    open = true,
    close = true,
    wheel = true,
    slot = true,
    highlight = true,
    select = true,
    putAway = true,
}
local CANCELABLE <const> = { putAway = true }

NativeQuickSelect = { __api = true }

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

        error(("[NativeQuickSelect] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeQuickSelect",
    namespace = NativeQuickSelect,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local copy <const> = NativeLib.Util.Copy
local registerWithCore <const> = helpers.Register

-- What we gave native-quickselect, to give it again after it restarts
local items = {}
local horses = {}
local tackle = nil
local blocked = false
local putAway = nil
local horsePanel = nil

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    cancelable = CANCELABLE,
    listening = "phase",
    unknownMessage = "The wheels have no event by this name. Not listening.",
    beforeMessage = 'Only "putAway" has a "before" phase. Not listening.',
})

--- Marks a text the game already has, by its text key, for a horse's name, coat or
--- handling.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text.
function NativeQuickSelect.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Items
-- ===================================================================

--- Sets this resource's item's count in the item wheels or, for fishing tackle, the
--- fishing wheel; 0 takes it out. The count is the player's whole count of that
--- item in the game inventory.
---@param item string|integer The item's name, such as CONSUMABLE_BREAD_ROLL or
--- UPGRADE_FSH_BAIT_WORM.
---@param count integer The count, 0 or more.
---@return boolean ok False when the item or count isn't valid, or
--- native-quickselect isn't running (it gets the item once it starts).
function NativeQuickSelect.SetItem(item, count)
    local number = tonumber(count)
    if (type(item) ~= "string" and math.type(item) ~= "integer") or not number or number < 0 then
        printWarning("An item wheel item is an item name or hash, with a count of 0 or more. Ignoring it.", {
            { "Item", tostring(item) },
            { "Count", tostring(count) },
        })
        return false
    end

    items[item] = number > 0 and math.floor(number) or nil
    if not isRunning() then return false end
    return getCore():SetItem(item, number) == true
end

--- Gets this resource's items in the item wheel.
---@return table<string|integer, integer> counts By the item's name.
function NativeQuickSelect.GetItems()
    return copy(items)
end

--- Takes every item of this resource out of the item wheel.
function NativeQuickSelect.ClearItems()
    items = {}
    if isRunning() then
        getCore():ClearItems()
    end
end

-- ===================================================================
-- Panels
-- ===================================================================

--- Tells the horse item wheel's info panel about a horse: what only the server
--- knows of it.
---@param horse integer The horse's entity.
---@param info table? name, coat, handling, owned, speed, acceleration, bonding.
---@return boolean ok False when the horse isn't an entity, or native-quickselect
--- isn't running (it gets the info once it starts).
function NativeQuickSelect.SetHorseInfo(horse, info)
    if math.type(horse) ~= "integer" or horse == 0 then
        printWarning("SetHorseInfo needs the horse's entity. Ignoring it.", {
            { "Horse", tostring(horse) },
        })
        return false
    end

    horses[horse] = type(info) == "table" and copy(info) or nil
    if not isRunning() then return false end
    return getCore():SetHorseInfo(horse, horses[horse]) == true
end

--- Marks the fishing wheel's bait or lure slot as the one on the line. The slots
--- show tackle items set with SetItem.
---@param kind string? "bait" (a bobber) or "lure"; nil marks neither.
---@return boolean ok False for another kind of tackle.
function NativeQuickSelect.SetTackle(kind)
    if kind ~= nil and kind ~= "bait" and kind ~= "lure" then
        printWarning('The tackle is "bait", "lure" or nil. Ignoring it.', {
            { "Tackle", tostring(kind) },
        })
        return false
    end

    tackle = kind
    if not isRunning() then return false end
    return getCore():SetTackle(kind) == true
end

--- Shows or hides the fishing wheel's put away prompt.
---@param on boolean? Nil shows it.
---@return boolean ok False when native-quickselect isn't running.
function NativeQuickSelect.SetPutAway(on)
    if on ~= nil then
        on = on == true
    end

    putAway = on
    if not isRunning() then return false end
    getCore():SetPutAway(on)
    return true
end

--- Sets whether native-quickselect fills the horse item wheel's info panel with
--- the closest horse.
---@param on boolean? False leaves the panel to another resource; nil fills it.
---@return boolean ok False when native-quickselect isn't running.
function NativeQuickSelect.SetHorsePanel(on)
    if on ~= nil then
        on = on == true
    end

    horsePanel = on
    if not isRunning() then return false end
    getCore():SetHorsePanel(on)
    return true
end

-- ===================================================================
-- Setter forms
-- ===================================================================

-- The keys Set and Get take, and the named setter each one goes through
local SETTERS <const> = {
    tackle = function(value)
        return NativeQuickSelect.SetTackle(value)
    end,
    blocked = function(value)
        NativeQuickSelect.SetBlocked(value)
        return true
    end,
    putAway = function(value)
        return NativeQuickSelect.SetPutAway(value)
    end,
    horsePanel = function(value)
        return NativeQuickSelect.SetHorsePanel(value)
    end,
    items = function(counts)
        if type(counts) ~= "table" then return false end

        local ok = true
        for item, count in pairs(counts) do
            if not NativeQuickSelect.SetItem(item, count) then
                ok = false
            end
        end

        return ok
    end,
}

--- Sets one key, or several with a table, in every form the suite's handles take:
--- Set("tackle", "lure"), Set({ tackle = "lure" }) and SetTackle("lure") do the
--- same. The keys are tackle, blocked, putAway, horsePanel and items (item ->
--- count, merged).
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when a key is unknown or refused.
function NativeQuickSelect.Set(key, value)
    if type(key) == "table" then
        local ok = true
        for name, entry in pairs(key) do
            if not NativeQuickSelect.Set(name, entry) then
                ok = false
            end
        end

        return ok
    end

    local setter = SETTERS[key]
    if not setter then
        printWarning("Set has no such key. Ignoring it.", { { "Key", tostring(key) } })
        return false
    end

    return setter(value)
end

--- Sets several keys at once, as NativeQuickSelect.Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function NativeQuickSelect.Update(patch)
    return NativeQuickSelect.Set(type(patch) == "table" and patch or {})
end

--- Gets one key as this resource set it. Same as NativeQuickSelect.Get<Key>().
---@param key string tackle, blocked, putAway, horsePanel or items.
---@return any value
function NativeQuickSelect.Get(key)
    if key == "tackle" then return tackle end
    if key == "putAway" then return putAway end
    if key == "horsePanel" then return horsePanel end
    if key == "blocked" then return blocked end
    if key == "items" then return copy(items) end
    return nil
end

-- NativeQuickSelect.Set<Key>(value) as NativeQuickSelect.Set("<key>", value), and
-- NativeQuickSelect.Get<Key>() as NativeQuickSelect.Get("<key>")
setmetatable(NativeQuickSelect, { __index = ApiHelpers.CreateNamespaceIndex(NativeQuickSelect) })

-- ===================================================================
-- The wheel
-- ===================================================================

--- Keeps the wheels closed while on: the wheel key does nothing and an open wheel
--- closes. Each resource's block is its own.
---@param on boolean
function NativeQuickSelect.SetBlocked(on)
    blocked = on == true
    if isRunning() then
        getCore():SetBlocked(blocked)
    end
end

--- Checks whether any resource keeps the wheels closed, or the suite's UIs are off.
---@return boolean
function NativeQuickSelect.IsBlocked()
    return isRunning() and getCore():IsBlocked() == true
end

--- Checks whether a wheel is open.
---@return boolean
function NativeQuickSelect.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Gets the wheel that is in: "weapons", "items", "horse" or "fishing".
---@return string? wheel Nil while the wheel is shut.
function NativeQuickSelect.GetWheel()
    if not isRunning() then return nil end
    return getCore():GetWheel()
end

--- Turns an item from native-quickselect into what handlers get: this resource's
--- items become their names, another's become { resource, id }; the game's items
--- stay hashes.
---@param item any
---@return any item
local function completeItem(item)
    if type(item) ~= "table" or item[1] == nil then return item end
    if item[1] == RESOURCE then return item[2] end
    return { resource = item[1], id = item[2] }
end

--- Gets the item under the wheel's pointer, named as events name it.
---@return any item Nil for none, or while the wheel is shut.
function NativeQuickSelect.GetHighlighted()
    if not isRunning() then return nil end
    return completeItem(getCore():GetHighlighted())
end

--- Closes the open wheel.
function NativeQuickSelect.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Turns native-quickselect's debug printing on or off, as the
--- native_quickselect_debug convar does.
---@param on boolean
function NativeQuickSelect.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to a wheel event: "open", "close", "wheel", "slot", "highlight",
--- "select" or "putAway". A "before" handler ("putAway" only) cancels it by
--- returning false or calling event:Cancel(), and must not wait.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@param options table? { phase = "before" | "after", allResources = boolean }.
---@return fun() off Stops listening.
function NativeQuickSelect.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local off = listeners.Add(name, handler, options.phase, options.allResources == true)
    return off
end

--- Turns an event from native-quickselect into what handlers get, with items named
--- as this resource knows them.
---@param event table The event.
---@return table event
local function completeEvent(event)
    local complete = copy(event or {})
    complete.item = completeItem(complete.item)
    complete.previous = completeItem(complete.previous)
    return complete
end

--- Runs what native-quickselect asks of this resource.
---@param message table { call = "event" | "before", name, event, all }.
---@return any result False from "before" when a handler canceled the event.
local function dispatch(message)
    return listeners.Dispatch(message, completeEvent)
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-quickselect and gives it everything this resource set, as
--- after it restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        local core = getCore()
        for item, count in pairs(items) do
            core:SetItem(item, count)
        end

        for horse, info in pairs(horses) do
            core:SetHorseInfo(horse, info)
        end

        if tackle then
            core:SetTackle(tackle)
        end

        if blocked then
            core:SetBlocked(true)
        end

        if putAway ~= nil then
            core:SetPutAway(putAway)
        end

        if horsePanel ~= nil then
            core:SetHorsePanel(horsePanel)
        end

        listeners.ResendListening()
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE then
        register()
    end
end)

register()
