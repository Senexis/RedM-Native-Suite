-- The only reader of the UI event channel. Each event becomes a named flag with
-- its latest value; nothing here touches the databinding, the menus or a handler.
-- Every pending event is drained each frame, which keeps up with flywheel
-- scrolling, and render.lua takes the whole set once per tick

local Util <const> = NativeLib.Util
local DataView <const> = NativeLib.DataView
local NativeUiEvents <const> = NativeLib.Natives.UiEvents
local UiEventFlags <const> = NativeShop.UiEventFlags
local UiEvents <const> = NativeShop.UiEvents

local Events = {}
NativeShop.Events = Events

local FLAGS <const> = UiEventFlags
Events.FLAGS = FLAGS

local CHANNEL <const> = `generic_shop_ui_events`

local HASHES <const> = UiEvents

--- Creates an empty event set.
---@return table set A set with no flags raised.
local function createSet()
    return { flags = 0 }
end

Events.set = createSet()

-- How many events were read since the core started, and the game time of the last
-- one
Events.count = 0
Events.readAt = nil

--- Takes every flag and value raised since the last call, leaving a fresh set
--- behind.
---@return table set Flags (a bitmask of Events.FLAGS) and the latest value of each
--- kind of event.
function Events.Take()
    -- A set with no flag raised holds nothing, so it stays for the next frame
    local taken = Events.set
    if taken.flags == 0 then return taken end

    Events.set = createSet()
    return taken
end

--- Checks whether a set has a flag raised.
---@param set table The event set.
---@param flag integer One of Events.FLAGS.
---@return boolean
function Events.HasFlag(set, flag)
    return set.flags & flag ~= 0
end

--- Raises a flag in a set, along with DIRTY.
---@param set table The event set.
---@param flag integer One of Events.FLAGS.
local function raiseFlag(set, flag)
    set.flags = set.flags | flag | FLAGS.DIRTY
end

-- The event peekEvent() reads into, again for each event: Events.Read keeps none
-- of it
local peeked = {}

--- Reads the event at the front of the queue without popping it.
---@return boolean ok Whether the native read an event.
---@return table event The event hash, int value, prompt hash, raw collection id
--- and datastore.
local function peekEvent()
    local buffer = DataView.ArrayBuffer(32)
    local ok = NativeUiEvents.PeekMessage(CHANNEL, buffer)
    local hash = buffer:GetInt32(16)

    -- Keep the raw hash too, the collection id the natives take back as it came
    local event = peeked
    event.event = Util.ToUnsigned(buffer:GetInt32(0))
    event.intParam = buffer:GetInt32(8)
    event.hash = Util.ToUnsigned(hash)
    event.rawHash = hash
    event.datastore = buffer:GetInt32(24)
    return ok, event
end

--- Gets the direction of a Modify select. Modify fires one select event for both
--- buttons, so the direction is the button pressed this frame.
---@return integer direction -1 or 1.
local function getModifyDirection()
    if IsControlJustPressed(0, Util.GetHash("INPUT_GAME_MENU_TAB_LEFT")) then return -1 end
    if IsControlJustPressed(0, Util.GetHash("INPUT_GAME_MENU_TAB_RIGHT")) then return 1 end
    return 1
end

--- Reads an adjustable's or palette's change, by a step or to a value; the steps
--- of a frame add up.
---@param set table The event set to raise flags in.
---@param event table The event.
local function readAdjust(set, event)
    local eventHash = event.event
    local promptHash = event.hash
    local absolute = eventHash ~= HASHES.ADJUSTABLE or promptHash == Util.GetHash("GENERIC_SHOP_UI_PALETTE_FOCUSLESS")
    local adjust = set.adjust or { delta = 0 }
    if absolute then
        adjust.absolute = event.intParam
        adjust.delta = 0
    else
        adjust.delta = adjust.delta + event.intParam
    end

    adjust.palette = adjust.palette or promptHash == HASHES.PALETTE_FOCUS or promptHash == Util.GetHash("GENERIC_SHOP_UI_PALETTE_FOCUSLESS")
    set.adjust = adjust
    if promptHash == HASHES.PALETTE_FOCUS then
        raiseFlag(set, FLAGS.PALETTE)
    end

    raiseFlag(set, FLAGS.ADJUST)
end

--- Reads a select or a prompt used on an item: Back raises the exit flag, and the
--- rest the select flag with the prompt.
---@param set table The event set to raise flags in.
---@param event table The event.
local function readSelect(set, event)
    -- Select on a palette row arrives with its own hash and the swatch's index; the
    -- game treats it as Select on the focused row
    local promptHash = event.hash
    if promptHash == HASHES.PALETTE_SELECT then
        set.select = { index = -1, prompt = HASHES.SELECT, datastore = event.datastore }
        raiseFlag(set, FLAGS.SELECT)
        return
    end

    if promptHash == HASHES.EXIT or promptHash == Util.GetHash("GENERIC_SHOP_UI_EXIT") then
        raiseFlag(set, FLAGS.EXIT)
        return
    end

    local direction
    if promptHash == Util.GetHash("GENERIC_SHOP_UI_SELECT_MODIFY") then
        direction = getModifyDirection()
    end

    set.select = {
        index = event.intParam,
        prompt = promptHash,
        datastore = event.datastore,
        direction = direction,
    }
    raiseFlag(set, FLAGS.SELECT)
end

--- Turns one event into flags and values.
---@param set table The event set to raise flags in.
---@param event table An event, as peekEvent() reads it.
function Events.Read(set, event)
    local eventHash = event.event
    local promptHash = event.hash

    -- Happens when the tab changes
    if eventHash == HASHES.TAB_INCREMENT or eventHash == HASHES.TAB_DECREMENT then
        raiseFlag(set, FLAGS.TAB)
        set.tab = eventHash == HASHES.TAB_INCREMENT and 1 or -1

    -- Happens when an adjustable or palette changes, by a step or to a value
    elseif eventHash == HASHES.ADJUSTABLE or eventHash == Util.GetHash("DATA_ADJUSTABLE_CHANGED_ABSOLUTE") then
        readAdjust(set, event)

    -- Happens when an item is focused
    elseif eventHash == Util.GetHash("ITEM_FOCUSED") then
        -- Many focus events can arrive in one frame while scrolling fast; the last one
        -- wins
        local focus = set.focus or {}
        focus.index = event.intParam
        focus.datastore = event.datastore
        set.focus = focus
        raiseFlag(set, promptHash == HASHES.NEXT_PAGE and FLAGS.FOCUS_BY_PAGE or FLAGS.FOCUS)

    -- Happens when an item loses focus
    elseif eventHash == Util.GetHash("ITEM_UNFOCUSED") then
        local unfocus = set.unfocus or {}
        unfocus.index = event.intParam
        set.unfocus = unfocus
        raiseFlag(set, FLAGS.UNFOCUS)

    -- Happens when an item is selected or a prompt is used on it
    elseif eventHash == Util.GetHash("ITEM_SELECTED") then
        readSelect(set, event)

    -- Happens when the page or scene turns
    elseif eventHash == HASHES.NEW_PAGE then
        if promptHash == HASHES.NEXT_SCENE or promptHash == HASHES.NEXT_PAGE then
            raiseFlag(set, FLAGS.NEXT)
        elseif promptHash == HASHES.PREV_SCENE or promptHash == HASHES.PREV_PAGE then
            raiseFlag(set, FLAGS.PREV)
        end

    -- Happens when a collection is made or reset
    elseif eventHash == HASHES.COLLECTION_INITIALIZED or eventHash == HASHES.COLLECTION_RESET then
        set.collection = event.rawHash or promptHash
        raiseFlag(set, FLAGS.COLLECTION)

    -- Happens when a collection asks for rows
    -- Several requests can arrive in one frame, and the last one wins
    elseif eventHash == HASHES.COLLECTION_REQUEST then
        local request = set.request or {}
        request.start = event.intParam
        request.range = promptHash
        set.request = request
        raiseFlag(set, FLAGS.REQUEST)
    end
end

--- Drains the queue into the current set, up to 256 events.
---@return integer count How many events were popped.
function Events.Drain()
    local count = 0
    while NativeUiEvents.IsPending(CHANNEL) and count < 256 do
        count = count + 1
        Events.count = Events.count + 1
        Events.readAt = GetGameTimer()
        local ok, event = peekEvent()
        if ok then
            Events.Read(Events.set, event)
        end

        NativeUiEvents.PopMessage(CHANNEL)
    end

    return count
end

--- Drops what is queued without reading it: events left from a shop that has
--- closed.
function Events.Discard()
    local count = 0
    while NativeUiEvents.IsPending(CHANNEL) and count < 256 do
        count = count + 1
        NativeUiEvents.PopMessage(CHANNEL)
    end

    Events.set = createSet()
end
