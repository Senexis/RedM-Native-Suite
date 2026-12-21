-- UI event channels: what an app tells its script (an item focused, a prompt used,
-- a page turned), read from the channel the app posts to. Each event is four
-- 8-byte fields: its kind (NativeLib.Enums.UiEventTypes), an int, a hash and a
-- datastore id. Like the game's scripts, a reader drains every pending event each
-- frame and acts on the last one of each kind

local Util <const> = NativeLib.Util
local DataView <const> = NativeLib.DataView
local UiEventsNatives <const> = NativeLib.Natives.UiEvents

---@class NativeLibUiEvents
local UiEvents = {}
NativeLib.UiEvents = UiEvents

-- The size of one event as EVENTS_UI_PEEK_MESSAGE writes it
local EVENT_SIZE <const> = 32

-- The event UiEvents.Peek reads into, again for each event: a handler keeps none
-- of it
local peeked = {}

--- Checks whether an event is waiting on a channel.
---@param channel string|integer The channel's name or hash.
---@return boolean
function UiEvents.IsPending(channel)
    return UiEventsNatives.IsPending(channel)
end

--- Reads the event at the front of a channel without popping it. The event table is
--- reused for the next read, so copy what must be kept.
---@param channel string|integer The channel's name or hash.
---@return boolean ok Whether an event was read.
---@return table event { event, intParam, hash, rawHash, datastore }: the kind and
--- hash unsigned, rawHash as the natives take it back (a collection id).
function UiEvents.Peek(channel)
    local buffer = DataView.ArrayBuffer(EVENT_SIZE)
    local ok = UiEventsNatives.PeekMessage(channel, buffer)
    local hash = buffer:GetInt32(16)

    local event = peeked
    event.event = Util.ToUnsigned(buffer:GetInt32(0))
    event.intParam = buffer:GetInt32(8)
    event.hash = Util.ToUnsigned(hash)
    event.rawHash = hash
    event.datastore = buffer:GetInt32(24)
    return ok, event
end

--- Pops the event at the front of a channel.
---@param channel string|integer The channel's name or hash.
function UiEvents.Pop(channel)
    UiEventsNatives.PopMessage(channel)
end

--- Calls an event handler, printing its error when it fails.
---@param handler fun(event: table) The handler.
---@param event table The event.
local function runHandler(handler, event)
    local ok, reason = pcall(handler, event)
    if ok then return end

    Util.Error("A UI event handler failed:", {
        { "Event", Util.ToHex(event.event) },
        tostring(reason),
    })
end

--- Reads and pops every event waiting on a channel, calling handler with each in
--- order. An error in handler is printed and the next event is still read.
---@param channel string|integer The channel's name or hash.
---@param handler fun(event: table) Gets each event, as UiEvents.Peek reads it.
---@return integer count How many events were read.
function UiEvents.Drain(channel, handler)
    local hash = Util.ToHash(channel)
    local count = 0
    while UiEvents.IsPending(hash) do
        local ok, event = UiEvents.Peek(hash)
        UiEventsNatives.PopMessage(hash)
        if ok then
            count = count + 1
            runHandler(handler, event)
        end
    end

    return count
end

--- Pops every event waiting on a channel without acting on any, as when its app
--- opens or was closed from outside.
---@param channel string|integer The channel's name or hash.
---@return integer count How many events were dropped.
function UiEvents.Clear(channel)
    local hash = Util.ToHash(channel)
    local count = 0
    while UiEvents.IsPending(hash) do
        UiEventsNatives.PopMessage(hash)
        count = count + 1
    end

    if count > 0 then
        Util.Trace("Dropped stale UI events:", {
            { "Channel", Util.ToHex(hash) },
            { "Events", count },
        })
    end

    return count
end
