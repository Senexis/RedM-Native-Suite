-- Native Locker API, loaded in any resource with:
--     client_script "@native-locker/client/api.lua"
-- It defines the global NativeLocker in that resource. The weapons are
-- copied into native-locker, each a handle with a setter for every key the
-- locker shows; event handlers stay here, and native-locker calls our
-- dispatcher when one of our events happens. A move the player asks for is the
-- "move" event with the game's plan: nothing moves until a handler moves it
-- (NativeLocker.ApplyMoves, or a weapon's place). Call Open from a thread:
-- it waits for the game's app

if NativeLocker and NativeLocker.__api then return end

-- The resource we talk to
local CORE <const> = "native-locker"

-- The events, and those that have a before phase
local EVENTS <const> = {
    open = true,
    close = true,
    focus = true,
    tab = true,
    move = true,
}
local CANCELABLE <const> = { open = true }

NativeLocker = { __api = true }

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

        error(("[NativeLocker] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeLocker",
    namespace = NativeLocker,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local registerWithCore <const> = helpers.Register

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    cancelable = CANCELABLE,
    listening = "phase",
    unknownMessage = "NativeLocker.AddEventHandler needs a known event and a handler function. Not listening.",
    handlerMessage = "NativeLocker.AddEventHandler needs a known event and a handler function. Not listening.",
    beforeMessage = "Only open has a before phase. Not listening.",
})

--- Marks a text the game already has, by its text key, for a title or a weapon's
--- label.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text.
function NativeLocker.GetGameText(key)
    return { __nativeGameText = key }
end

--- Opens the weapon locker. Call it from a thread: it waits for the game's app.
---@param definition table weapons, title, tab, offhand, horse, ticker, interrupts.
---@return boolean ok
---@return string? reason Why it didn't open, such as "open" or "busy".
function NativeLocker.Open(definition)
    if not isRunning() then return false, "notRunning" end
    return getCore():Open(definition)
end

--- Closes the locker this resource opened.
function NativeLocker.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether a weapon locker is open, whoever opened it.
---@return boolean
function NativeLocker.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Replaces the weapons of the locker this resource opened.
---@param weapons table[] The weapons, as Open takes them.
---@return boolean ok False when this resource's locker isn't open.
function NativeLocker.SetWeapons(weapons)
    if not isRunning() then return false end
    return getCore():SetWeapons(weapons)
end

--- Changes keys of one weapon of the locker this resource opened. Same as
--- NativeLocker.GetWeapon(id):Update(patch).
---@param id any The weapon's id.
---@param patch table The keys to change.
---@return boolean ok
function NativeLocker.UpdateWeapon(id, patch)
    if not isRunning() then return false end
    return getCore():UpdateWeapon(id, patch)
end

--- Moves weapons as a move's plan says, with the game's sound and ticker. A "move"
--- handler calls it to allow the move.
---@param moves table[] { id, place, slot? } for each weapon: event.moves.
---@return boolean ok False when the locker isn't open or a weapon is unknown.
function NativeLocker.ApplyMoves(moves)
    if not isRunning() then return false end
    return getCore():ApplyMoves(moves) == true
end

--- Shows why a move didn't happen in the locker's footer, for a while, with the
--- refused sound. Same as event.Refuse(reason) in a "move" handler.
---@param reason any The text; nil plays only the sound.
---@return boolean ok False when this resource's locker isn't open.
function NativeLocker.ShowReason(reason)
    if not isRunning() then return false end
    return getCore():ShowReason(reason) == true
end

-- ===================================================================
-- Weapons
-- ===================================================================

local Weapon = {}
local WeaponMetatable = { __index = createDynamicIndex(Weapon) }

-- The handles made, by id
local handles = {}

--- Clears a key when it is a patch's value: `weapon:Update({ mark =
--- NativeLocker.unset })` gives the mark back to the game's.
NativeLocker.unset = { __nativeLockerUnset = true }

--- Sets one key of the weapon, or several from a table, and the locker shows it at
--- once. Same as weapon:Set<Key>(value), such as SetPlace ("locker", "horse" or
--- "equipped") or SetSlot.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when this resource's locker isn't open.
function Weapon:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    return self:Update({ [key] = value == nil and NativeLocker.unset or value })
end

--- Changes several keys of the weapon at once. NativeLocker.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Weapon:Update(patch)
    if not isRunning() or type(patch) ~= "table" then return false end

    local send = {}
    local clear = false
    for key, value in pairs(patch) do
        if value == NativeLocker.unset then
            clear = true
        else
            send[key] = value
        end
    end

    -- A cleared key goes back through the whole list, as UpdateWeapon leaves nil
    -- keys as they are
    if clear then
        local weapons = getCore():GetWeapons()
        if not weapons then return false end

        for _, weapon in ipairs(weapons) do
            if weapon.id == self.id then
                for key, value in pairs(patch) do
                    if value == NativeLocker.unset then
                        weapon[key] = nil
                    else
                        weapon[key] = value
                    end
                end
            end
        end

        return getCore():SetWeapons(weapons) == true
    end

    return getCore():UpdateWeapon(self.id, send) == true
end

--- Gets one key of the weapon as the locker shows it. Same as weapon:Get<Key>().
---@param key string The key.
---@return any value Nil when this resource's locker isn't open.
function Weapon:Get(key)
    for _, weapon in ipairs(NativeLocker.GetWeapons() or {}) do
        if weapon.id == self.id then return weapon[key] end
    end

    return nil
end

--- Gets the handle of a weapon of the locker this resource opened.
---@param id any The weapon's id.
---@return table weapon
function NativeLocker.GetWeapon(id)
    handles[id] = handles[id] or setmetatable({
        __nativeLockerWeapon = true,
        id = id,
    }, WeaponMetatable)
    return handles[id]
end

--- Moves the locker this resource opened to a filter tab.
---@param tab string "all", "locker", "horse" or "equipped".
---@return boolean ok
function NativeLocker.SetTab(tab)
    if not isRunning() then return false end
    return getCore():SetTab(tab)
end

--- Gets the weapons of the locker this resource opened, where each one is now.
---@return table[]? weapons Each { id, weapon, label, place, slot, stats, mark,
--- color, prompts, placeIcon, footer }.
function NativeLocker.GetWeapons()
    if not isRunning() then return nil end
    return getCore():GetWeapons()
end

--- Turns native-locker's debug mode on or off.
---@param on boolean
function NativeLocker.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

--- Listens to one of the locker's events: open, close, focus, tab or move. Nothing
--- moves until a move handler calls NativeLocker.ApplyMoves(event.moves) or sets
--- the places; a before handler (open only) cancels with event.Cancel() or false.
---@param name string The event's name.
---@param handler function Gets the event.
---@param options table? before and allResources (see Events).
---@return function? remove Stops listening; nil when nothing was added.
function NativeLocker.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local phase = options.before == true and "before" or "after"
    local off, added = listeners.Add(name, handler, phase, options.allResources == true)
    if not added then return nil end
    return off
end

--- Gets an event for handlers: a weapon of this resource's locker becomes its
--- handle, and a move gets Refuse.
---@param name string The event's name.
---@param event table? The event.
---@param scope string "own" or "all".
---@return table event
local function completeEvent(name, event, scope)
    local complete = {}
    for key, value in pairs(event or {}) do
        complete[key] = value
    end

    event = complete
    if scope == "own" and event.weapon ~= nil then
        event.weapon = NativeLocker.GetWeapon(event.weapon)
    end

    if name == "move" and scope == "own" then
        event.Refuse = function(reason)
            return NativeLocker.ShowReason(reason)
        end
    end

    return event
end

--- Runs what native-locker asks of this resource.
---@param message table { call = "event" | "before", name, event, all }.
---@return any result False from "before" when a handler canceled the event.
local function dispatch(message)
    -- Whose things the event is about: our own become handles for the handlers
    local scope = message.all and "all" or "own"

    -- Happens after an event, for our listeners
    if message.call == "event" then
        listeners.RunAfter(message.name, function()
            return completeEvent(message.name, message.event, scope)
        end, message.all)

    -- Happens before a cancelable event; the handlers run at once and may cancel it
    elseif message.call == "before" then
        return listeners.RunBefore(message.name, message.event or {}, message.all)
    end

    return nil
end

--- Registers with native-locker and tells it what we listen to, as after it
--- restarted.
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
