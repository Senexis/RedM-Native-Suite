-- The game's quick select wheels (the hud_quick_select app): the game opens them
-- while the player holds the wheel key and fills them itself. We read the app's
-- channel, tell resources what the player does, follow the highlighted item, and
-- close the wheels for a block, an interrupt or the put away prompt

local Util <const> = NativeLib.Util
local App <const> = NativeLib.App
local UiEvents <const> = NativeLib.UiEvents
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local Watches <const> = NativeLib.Watches
local Items <const> = NativeQuickSelect.Items
local Panels <const> = NativeQuickSelect.Panels

---@class WheelSession
---@field wheel string? The wheel that is in: "weapons", "items", "horse" or
--- "fishing".
---@field item integer The highlighted item's unsigned hash, 0 for none.
---@field watch table The interrupts watch.
---@field closeReason string? Why it is closing, once something closed it.
---@field slot string|integer? The weapon slot last focused.
---@field selected boolean? Whether a select was told.
---@field releasedAt integer? When the player let the wheel key go.

---@class Wheel
---@field session WheelSession? The open wheel; nil while it is shut.
---@field blocks table<string, boolean> The resources keeping the wheels closed.
---@field holdingAfterClose boolean Whether the wheel key is still held after we
--- closed the wheel.
local Wheel = {
    session = nil,
    blocks = {},
    holdingAfterClose = false,
}
NativeQuickSelect.Wheel = Wheel

local APP <const> = "hud_quick_select"
local CHANNEL <const> = `HUD_QUICK_SELECT`

-- The key the player holds to keep the wheel open
local OPEN_CONTROL <const> = `INPUT_OPEN_WHEEL_MENU`

-- How long the wheel's last events are read after the player let the key go, while
-- the app still runs
local RELEASE_EVENTS_MS <const> = 300

-- The app's UI events and the hash parameters of its own, unsigned as
-- NativeLib.UiEvents reads them
local UI <const> = {
    ITEM_FOCUSED = Util.ToUnsigned(`ITEM_FOCUSED`),
    ITEM_UNFOCUSED = Util.ToUnsigned(`ITEM_UNFOCUSED`),
    ITEM_SELECTED = Util.ToUnsigned(`ITEM_SELECTED`),
    FLOW_LAUNCHED = Util.ToUnsigned(`FLOW_LAUNCHED`),
    PUT_AWAY_FISHING_ROD = Util.ToUnsigned(`PUT_AWAY_FISHING_ROD`),
    SATCHEL_HORSE_ITEM_WHEEL = Util.ToUnsigned(`SATCHEL_HORSE_ITEM_WHEEL`),
}

-- The wheels, by the hash their focus events carry
local WHEELS <const> = {
    [Util.ToUnsigned(`WEAPON_WHEEL`)] = "weapons",
    [Util.ToUnsigned(`SATCHEL_ITEM_WHEEL`)] = "items",
    [Util.ToUnsigned(`SATCHEL_HORSE_ITEM_WHEEL`)] = "horse",
    [Util.ToUnsigned(`FISHING_WHEEL`)] = "fishing",
}

-- The weapon wheels' slots, by the hash their focus and select events carry
local SLOTS <const> = {
    [Util.ToUnsigned(`WEAPONS_SIDEARMS`)] = "sidearms",
    [Util.ToUnsigned(`WEAPONS_SIDEARMS_LEFT`)] = "sidearmLeft",
    [Util.ToUnsigned(`WEAPONS_SIDEARMS_RIGHT`)] = "sidearmRight",
    [Util.ToUnsigned(`DUAL_WIELD`)] = "dualWield",
    [Util.ToUnsigned(`OFFHAND`)] = "offhand",
    [Util.ToUnsigned(`WEAPONS_LONGARMS_AND_BOWS`)] = "longarms",
    [Util.ToUnsigned(`WEAPONS_MELEE_NO_UNARMED`)] = "melee",
    [Util.ToUnsigned(`WEAPONS_THROWN`)] = "thrown",
    [Util.ToUnsigned(`WEAPONS_UNARMED`)] = "unarmed",
}

--- Checks whether any resource keeps the wheels closed, or the suite's UIs are off.
---@return boolean
local function isBlocked()
    return next(Wheel.blocks) ~= nil or Interrupts.IsDisabled()
end

--- Keeps the wheel key from opening the wheel this frame while it is blocked, and
--- after we closed the wheel until the player lets the key go.
local function holdShut()
    if Wheel.holdingAfterClose and not Util.IsTrue(IsDisabledControlPressed(0, OPEN_CONTROL)) then
        Wheel.holdingAfterClose = false
    end

    DisableControlAction(0, OPEN_CONTROL, true)
end

local startShutLoop = Util.CreateLoop("wheel block", function()
    return Wheel.holdingAfterClose or isBlocked()
end, holdShut, 0)

--- Gets the highlighted item's unsigned hash; 0 for none.
---@return integer
local function readHighlighted()
    return Util.ToUnsigned(Citizen.InvokeNative(0x9C409BBC492CB5B1, Citizen.ResultAsInteger())) -- _HUD_GET_INVENTORY_WHEEL_CURRENTLY_HIGHLIGHTED
end

-- ===================================================================
-- Events
-- ===================================================================

--- Tells the listeners of an event about an item: its owner first, as its own.
---@param name string The event's name.
---@param event table The event, without its item.
---@param itemHash integer? The item's hash.
---@param itemKey string? The field the item goes in, "item" by default.
local function emitWithItem(name, event, itemHash, itemKey)
    local item, owner = Items.Describe(itemHash)
    event[itemKey or "item"] = item
    Consumers.Emit(owner, name, event)
end

--- Ends the session once the wheel is shut, and tells everyone. Letting the key go
--- on a weapon or an item picks it, as the game does, without a select event of the
--- app's own, so that is told as a select.
---@param reason string Why it closed.
local function finish(reason)
    local session = Wheel.session
    if not session then return end

    if reason == "released" and not session.selected and session.item ~= 0 then
        session.selected = true
        emitWithItem("select", {
            wheel = session.wheel,
            slot = session.slot,
            released = true,
        }, session.item)
    end

    Wheel.session = nil
    StopItemPreview()
    emitWithItem("close", { wheel = session.wheel, reason = reason }, session.item)
    Util.Trace("The wheel closed:", { { "Reason", reason } })
    Watches.Start()
end

--- Starts a session for a wheel the game just opened.
local function open()
    local enabled = Interrupts.GetEnabled()
    Wheel.session = {
        wheel = nil,
        item = 0,
        watch = Interrupts.Watch(enabled),
    }

    Items.Sync()
    Panels.WritePutAway()
    Consumers.Emit(nil, "open", { wheel = nil })
    Util.Trace("The wheel opened.")

    if Interrupts.IsDisabled() then
        Wheel.Close("disabled")
    elseif next(Wheel.blocks) ~= nil then
        Wheel.Close("blocked")
    elseif Interrupts.GetReason(PlayerPedId(), enabled) then
        Wheel.Close("interrupt")
    end
end

--- Moves the session to a wheel the player turned to, and tells the listeners.
---@param session WheelSession
---@param wheel string The wheel's name.
local function switchWheel(session, wheel)
    if wheel == session.wheel then return end

    local previous = session.wheel
    session.wheel = wheel
    if wheel == "horse" then
        Panels.FillHorse()
    end

    Consumers.Emit(nil, "wheel", { wheel = wheel, previous = previous })
end

--- Handles a wheel or weapon slot coming in.
---@param session WheelSession
---@param event table The UI event.
local function onFocused(session, event)
    -- After the key went up the app falls back to the item wheel; that isn't the
    -- player's
    if session.releasedAt then return end

    local wheel = WHEELS[event.hash]
    if wheel then
        switchWheel(session, wheel)
        return
    end

    session.slot = SLOTS[event.hash] or event.hash
    Consumers.Emit(nil, "slot", {
        wheel = session.wheel,
        slot = session.slot,
        index = event.intParam,
    })
end

--- Handles the put away prompt: asks first, then puts the rod away as the game does
--- and closes the wheel, which doesn't close by itself after it.
---@param session WheelSession
local function onPutAway(session)
    local details = { wheel = session.wheel }
    if not Consumers.Check(nil, "putAway", details) then return end

    SetCurrentPedWeapon(PlayerPedId(), `WEAPON_UNARMED`, true, 0, false, false)
    Wheel.Close("putAway")
    Consumers.Emit(nil, "putAway", details)
end

--- Handles the player picking something: a weapon slot, an item, or the horse
--- wheel's item.
---@param session WheelSession
---@param event table The UI event.
local function onSelected(session, event)
    if event.hash == UI.FLOW_LAUNCHED then return end
    if event.hash == UI.PUT_AWAY_FISHING_ROD then
        onPutAway(session)
        return
    end

    local slot = SLOTS[event.hash]
    local itemHash = event.hash
    if slot or event.hash == UI.SATCHEL_HORSE_ITEM_WHEEL then
        itemHash = readHighlighted()
    end

    session.selected = true
    emitWithItem("select", {
        wheel = session.wheel,
        slot = slot,
        index = event.intParam,
    }, itemHash)
end

--- Handles one of the app's UI events. An event while no session is open and the
--- wheel key is held means the wheel opened (as when this resource started while it
--- was open); without the key it is the closed wheel's last event.
---@param event table The UI event.
local function handleEvent(event)
    Util.Trace("The wheel sent an event:", {
        { "Event", Util.ToHex(event.event) },
        { "Hash", Util.ToHex(event.hash) },
        { "Int", tostring(event.intParam) },
    })

    if not Wheel.session then
        if event.event == UI.ITEM_UNFOCUSED then return end
        if not Util.IsTrue(IsDisabledControlPressed(0, OPEN_CONTROL)) then return end

        open()
    end

    local session = Wheel.session
    if not session then return end

    if event.event == UI.ITEM_FOCUSED then
        onFocused(session, event)
    elseif event.event == UI.ITEM_UNFOCUSED then
        StopItemPreview()
    elseif event.event == UI.ITEM_SELECTED then
        onSelected(session, event)
    end
end

-- ===================================================================
-- The loop while it is open
-- ===================================================================

--- Runs every frame while the wheel is open.
local function tick()
    UiEvents.Drain(CHANNEL, handleEvent)

    local session = Wheel.session
    if not session then return end

    if session.closeReason then
        if App.IsRunning(APP) then
            App.Close(APP)
        end

        Wheel.holdingAfterClose = Util.IsTrue(IsDisabledControlPressed(0, OPEN_CONTROL))
        startShutLoop()
        finish(session.closeReason)
        return
    end

    -- Once the key is let go, read the wheel's last events while the app still runs
    if session.releasedAt or not Util.IsTrue(IsDisabledControlPressed(0, OPEN_CONTROL)) then
        local now = GetGameTimer()
        session.releasedAt = session.releasedAt or now
        if not App.IsRunning(APP) or now - session.releasedAt >= RELEASE_EVENTS_MS then
            finish("released")
        end

        return
    end

    local item = readHighlighted()
    if item ~= session.item then
        local previous = Items.Describe(session.item)
        session.item = item
        emitWithItem("highlight", { wheel = session.wheel, previous = previous }, item)
    end

    if isBlocked() then
        Wheel.Close(Interrupts.IsDisabled() and "disabled" or "blocked")
    elseif Interrupts.Check(session.watch) then
        Wheel.Close("interrupt")
    end
end

local startLoop = Util.CreateLoop("wheel", function()
    return Wheel.session ~= nil
end, tick, 0)

-- ===================================================================
-- Calls
-- ===================================================================

--- Closes the open wheel.
---@param reason string? Why: "script" by default.
function Wheel.Close(reason)
    local session = Wheel.session
    if not session or session.closeReason then return end

    session.closeReason = reason or "script"
end

--- Closes the wheel at once, as when the resource stops.
function Wheel.CloseNow()
    if Wheel.session and App.IsRunning(APP) then
        App.Close(APP, true)
    end

    finish("stopped")
end

--- Starts or ends a resource's block on the wheels.
---@param resource string The resource.
---@param on boolean Whether it keeps them closed.
function Wheel.SetBlocked(resource, on)
    Wheel.blocks[resource] = on and true or nil
    if on then
        startShutLoop()
        Wheel.Close("blocked")
    end
end

--- Checks whether any resource keeps the wheels closed.
---@return boolean
function Wheel.IsBlocked()
    return isBlocked()
end

--- Gets the highlighted item, as events name it.
---@return any item Nil for none.
function Wheel.GetHighlighted()
    if not Wheel.session then return nil end
    return (Items.Describe(Wheel.session.item))
end

-- Close the wheel and keep it shut while any resource turns the suite's UIs off
Interrupts.OnDisable = function()
    Wheel.Close("disabled")
    startShutLoop()
end

-- Read the channel until the wheel opens; the loop above reads it every frame
-- while it is open
Watches.Add("wheel opening", function()
    return Wheel.session == nil
end, function()
    UiEvents.Drain(CHANNEL, handleEvent)
    if Wheel.session then
        startLoop()
    end
end)

Panels.WritePutAway()
Watches.Start()
