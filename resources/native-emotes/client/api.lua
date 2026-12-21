-- Native Emotes API, loaded in any resource with:
--     client_script "@native-emotes/client/api.lua"
-- It defines the global NativeEmotes in that resource. The wheel shows the emotes
-- resources add, each a handle with a setter for every field the wheel shows, plus
-- a handle for the wheel and for each of its four slots. What the player does (use
-- an emote, favor it, press Manage) arrives as an event and changes nothing until
-- a handler sets it: playing the emote, keeping favorites and anything the people
-- around do are your own. Emote definitions are copied into native-emotes, but
-- functions stay here: native-emotes calls our dispatcher when one of our emotes
-- is used or an event we listen to happens. When native-emotes restarts, we give
-- it everything again

if NativeEmotes and NativeEmotes.__api then return end

-- This resource, and the resource we talk to
local RESOURCE <const> = GetCurrentResourceName()
local CORE <const> = "native-emotes"

-- The categories, which are the slots
local CATEGORIES <const> = { actions = true, taunts = true, reactions = true, greets = true }

-- The events: the wheel's, and "start", which this API raises when native-emotes
-- starts again
local EVENTS <const> = {
    open = true,
    close = true,
    focus = true,
    cycle = true,
    use = true,
    favorite = true,
    manage = true,
    start = true,
}

-- The events that have a before phase
local CANCELABLE <const> = { open = true, use = true }

NativeEmotes = { __api = true }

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

        error(("[NativeEmotes] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeEmotes",
    namespace = NativeEmotes,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local runInThread <const> = helpers.RunInThread
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- Clears a key when it is a patch's value:
--- `emote:Update({ description = NativeEmotes.unset })`. A nil in a patch leaves
--- the key as it is; emote:Set(key, nil) clears it too.
NativeEmotes.unset = { __nativeEmotesUnset = true }

-- Our event listeners; "start" is raised here, not by native-emotes
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    cancelable = CANCELABLE,
    localEvents = { start = true },
    listening = "phase",
    unknownMessage = "There is no such event. Not listening.",
    beforeMessage = 'Only "open" and "use" have a "before" phase. Not listening.',
})

-- Our emotes by id, in the order they were added, the wheel's and slots' keys we
-- set, and whether we have the wheel off
local emotes = {}
local order = {}
local wheelKeys = {}
local slotKeys = {}
local enabled = true

for category in pairs(CATEGORIES) do
    slotKeys[category] = {}
end

--- Marks a text the game already has, by its text key, for any text key of an
--- emote, the wheel or a slot.
---@param key string The game's text key.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeEmotes.GetGameText(key)
    return { __nativeGameText = key }
end

--- Copies a definition or patch without its functions, as native-emotes takes it.
---@param definition table The definition or patch.
---@return table copy
local function copyDefinition(definition)
    local copy = {}
    for key, value in pairs(definition) do
        if type(value) ~= "function" then
            copy[key] = value
        end
    end

    copy.onUse = nil
    return copy
end

-- ===================================================================
-- Emotes
-- ===================================================================

local Emote = {}
local EmoteMetatable = { __index = createDynamicIndex(Emote) }

--- Sets one key of the emote, or several from a table. Same as
--- emote:Set<Key>(value), such as SetLabel or SetFavorite; nil clears a key.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Emote:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    if emotes[self.id] ~= self then return false end

    local details = {
        { "Emote", self.id },
        { "Key", tostring(key) },
    }
    if key == "id" then
        printWarning("An emote's id can't change. Ignoring it.", details)
        return false
    end

    -- The handler stays here; native-emotes only learns whether there is one
    local patch = {}
    if key == "onUse" then
        if value ~= nil and type(value) ~= "function" then
            printWarning("An emote's onUse is a function. Ignoring it.", details)
            return false
        end

        self.onUse = value
        patch.hasHandler = value ~= nil
    else
        patch[key] = value == nil and NativeEmotes.unset or value
    end

    if isRunning() and getCore():UpdateEmote(self.id, patch) ~= true then return false end

    if key ~= "onUse" then
        self.definition[key] = value
    end

    return true
end

--- Changes several keys of the emote at once. NativeEmotes.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Emote:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the emote, as this resource set it. Same as emote:Get<Key>().
---@param key string The key.
---@return any value
function Emote:Get(key)
    if key == "onUse" then return self.onUse end
    if key == "id" then return self.id end
    return self.definition[key]
end

--- Removes the emote from the wheel.
function Emote:Remove()
    if emotes[self.id] ~= self then return end

    emotes[self.id] = nil
    for index, id in ipairs(order) do
        if id == self.id then
            table.remove(order, index)
            break
        end
    end

    if isRunning() then
        getCore():RemoveEmote(self.id)
    end
end

--- Sends an emote's definition to native-emotes.
---@param emote table The emote.
---@return boolean ok
local function sendEmote(emote)
    if not isRunning() then return true end

    local copy = copyDefinition(emote.definition)
    copy.hasHandler = emote.onUse ~= nil
    return getCore():AddEmote(copy) == true
end

--- Adds an emote to the wheel.
---@param definition table The emote: id, category, label, emote and more.
---@return table? emote The emote's handle; nil when it wasn't added.
function NativeEmotes.AddEmote(definition)
    if type(definition) ~= "table" then
        printWarning("NativeEmotes.AddEmote needs a definition table. Not adding it.")
        return nil
    end

    if definition.onUse ~= nil and type(definition.onUse) ~= "function" then
        printWarning("An emote's onUse is a function. Not adding it.", {
            { "Emote", tostring(definition.id) },
        })
        return nil
    end

    local emote = setmetatable({
        id = definition.id,
        definition = copyDefinition(definition),
        onUse = definition.onUse,
    }, EmoteMetatable)
    if not sendEmote(emote) then return nil end

    emotes[emote.id] = emote
    order[#order + 1] = emote.id
    return emote
end

--- Adds several emotes, in order.
---@param definitions table[] The emotes' definitions.
---@return table[] emotes The emotes that were added, in order.
function NativeEmotes.AddEmotes(definitions)
    local added = {}
    for _, definition in ipairs(definitions or {}) do
        local emote = NativeEmotes.AddEmote(definition)
        if emote then
            added[#added + 1] = emote
        end
    end

    return added
end

--- Gets one of this resource's emotes.
---@param id string The emote's id.
---@return table? emote
function NativeEmotes.GetEmote(id)
    return emotes[id]
end

--- Gets this resource's emotes, in wheel order.
---@param category string? Only this category's.
---@return table[] emotes
function NativeEmotes.GetEmotes(category)
    local list = {}
    if not isRunning() then return list end

    for _, id in ipairs(getCore():GetEmoteIds(category) or {}) do
        if emotes[id] then
            list[#list + 1] = emotes[id]
        end
    end

    return list
end

--- Removes all of this resource's emotes.
function NativeEmotes.ClearEmotes()
    emotes = {}
    order = {}
    if isRunning() then
        getCore():ClearEmotes()
    end
end

--- Turns a reference native-emotes gives, { resource, id }, into this resource's
--- emote handle, or { resource, id } for another resource's.
---@param reference table? The reference.
---@return table? emote
local function getEmote(reference)
    if type(reference) ~= "table" or not reference[1] then return nil end
    if reference[1] == RESOURCE and emotes[reference[2]] then return emotes[reference[2]] end

    return { resource = reference[1], id = reference[2] }
end

--- Gets the emote a slot shows now: its favorite, or the one the player cycled to.
---@param category string "actions", "taunts", "reactions" or "greets".
---@return table? emote Its handle, or { resource, id } for another resource's.
---@return integer? kit Its kit emote's hash, unsigned; nil when it has none.
---@return boolean usable False while the emote is disabled.
function NativeEmotes.GetShown(category)
    if not isRunning() then return nil, nil, false end

    local shown = getCore():GetShown(category)
    if not shown then return nil, nil, false end

    return getEmote(shown), shown[3], shown[4] == true
end

-- ===================================================================
-- The Wheel & Its Slots
-- ===================================================================

local Wheel = {}
local Slot = {}
local WheelMetatable = { __index = createDynamicIndex(Wheel) }
local SlotMetatable = { __index = createDynamicIndex(Slot) }

local wheelHandle = setmetatable({ __nativeEmotesWheel = true }, WheelMetatable)
local slotHandles = {}
for category in pairs(CATEGORIES) do
    slotHandles[category] = setmetatable({
        __nativeEmotesSlot = true,
        category = category,
    }, SlotMetatable)
end

--- Sets one key of the wheel, or several from a table. Same as
--- wheel:Set<Key>(value): SetManage or SetHint; nil gives the field back to the
--- wheel.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Wheel:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    if not setIfRunning("SetWheelKey", { { "Key", tostring(key) } }, key, value) then
        return false
    end

    wheelKeys[key] = value
    return true
end

--- Changes several keys of the wheel at once. NativeEmotes.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Wheel:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the wheel, as this resource set it. Same as wheel:Get<Key>().
---@param key string The key.
---@return any value
function Wheel:Get(key)
    return wheelKeys[key]
end

--- Sets one key of the slot, or several from a table. Same as
--- slot:Set<Key>(value), such as SetName; nil gives the field back to the wheel.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Slot:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    local details = {
        { "Slot", self.category },
        { "Key", tostring(key) },
    }
    if not setIfRunning("SetSlotKey", details, self.category, key, value) then return false end

    slotKeys[self.category][key] = value
    return true
end

--- Changes several keys of the slot at once. NativeEmotes.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Slot:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the slot, as this resource set it. Same as slot:Get<Key>().
---@param key string The key.
---@return any value
function Slot:Get(key)
    return slotKeys[self.category][key]
end

--- Gets the wheel's handle, for the fields that aren't a slot's or an emote's.
---@return table wheel
function NativeEmotes.GetWheel()
    return wheelHandle
end

--- Gets the handle of one of the wheel's slots, for the fields it shows when it is
--- empty or focused.
---@param category string "actions", "taunts", "reactions" or "greets".
---@return table? slot Nil for an unknown category.
function NativeEmotes.GetSlot(category)
    return slotHandles[category]
end

--- Opens the wheel. A wheel opened while the emote control isn't held closes with
--- Back.
---@return boolean ok
---@return string reason "open" (it opens, or already is), or why it didn't:
--- "stopped", "loading", "busy", "canceled" or an interrupt's name.
function NativeEmotes.Open()
    if not isRunning() then return false, "stopped" end
    return getCore():Open()
end

--- Closes the wheel.
function NativeEmotes.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether the wheel is open.
---@return boolean
function NativeEmotes.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Keeps the wheel closed (and closes it) while this resource has it off.
---@param on boolean Whether this resource lets the wheel open.
function NativeEmotes.SetEnabled(on)
    enabled = on ~= false
    if isRunning() then
        getCore():SetEnabled(enabled)
    end
end

--- Checks whether no resource has the wheel off.
---@return boolean
function NativeEmotes.IsEnabled()
    return isRunning() and getCore():IsEnabled() == true
end

--- Turns native-emotes' debug printing on or off, as the native_emotes_debug convar
--- does.
---@param on boolean
function NativeEmotes.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- The Game's Inventory & Equipping
-- ===================================================================

--- Puts a kit emote in the player's inventory (CHARACTER > EMOTE_ITEM > its
--- slot), where the game looks for owned emotes. The game equips and plays only
--- those from the slot buttons.
---@param emote string|integer The kit emote's name or hash.
---@param slot string A category, or an inventory slot id.
---@return boolean added False when the game didn't take it.
function NativeEmotes.AddToInventory(emote, slot)
    return isRunning() and getCore():AddToInventory(emote, slot) == true
end

--- Equips a kit emote for a slot, so the slot's button plays it with the wheel
--- open or shut. The emote must be in the inventory (NativeEmotes.AddToInventory).
---@param category string "actions", "taunts", "reactions" or "greets".
---@param emote string|integer? The kit emote's name or hash; nil equips none.
---@return boolean ok False when the game won't equip it.
function NativeEmotes.Equip(category, emote)
    if not CATEGORIES[category] then
        printWarning('NativeEmotes.Equip needs a category: "actions", "taunts", "reactions" or "greets". Ignoring it.', {
            { "Category", tostring(category) },
        })
        return false
    end

    return isRunning() and getCore():Equip(category, emote) == true
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "open", "close", "focus", "cycle", "use", "favorite",
--- "manage" or "start". A "before" handler ("open" and "use" only) cancels by
--- returning false or calling event:Cancel(), and must not wait.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@param options table? phase ("before" or "after") and allResources.
---@return fun() off Stops listening.
function NativeEmotes.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local off = listeners.Add(name, handler, options.phase, options.allResources == true)
    return off
end

--- Turns an event from native-emotes into what handlers get: this resource's emotes
--- become their handles, another's become { resource, id }.
---@param event table The event.
---@return table event
local function completeEvent(event)
    local complete = {}
    for key, value in pairs(event or {}) do
        complete[key] = value
    end

    complete.emote = getEmote(complete.emote)
    return complete
end

--- Runs what native-emotes asks of this resource.
---@param message table { call = "use" | "event" | "before", ... }.
---@return any result False from "before" when a handler canceled the event.
local function dispatch(message)
    -- Happens when one of our emotes is used
    if message.call == "use" then
        local emote = emotes[message.id]
        if emote and emote.onUse then
            runInThread(emote.onUse, completeEvent(message.event), "An onUse handler")
        end

    -- Happens after an event, for our listeners
    elseif message.call == "event" then
        listeners.RunAfter(message.name, completeEvent(message.event), message.all)

    -- Happens before a cancelable event; the handlers run at once and may cancel it
    elseif message.call == "before" then
        return listeners.RunBefore(message.name, completeEvent(message.event), message.all)
    end

    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-emotes and gives it everything this resource set. A late
--- start event (as when the player joins) finds us registered and changes nothing.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        for _, id in ipairs(order) do
            if emotes[id] then
                sendEmote(emotes[id])
            end
        end

        listeners.ResendListening()

        for key, value in pairs(wheelKeys) do
            getCore():SetWheelKey(key, value)
        end

        for category, keys in pairs(slotKeys) do
            for key, value in pairs(keys) do
                getCore():SetSlotKey(category, key, value)
            end
        end

        if not enabled then
            getCore():SetEnabled(false)
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    for handler in pairs(listeners.GetHandlers("start", "after", "own")) do
        runInThread(handler, {}, "A start handler")
    end
end)

register()
