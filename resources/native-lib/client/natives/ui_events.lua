-- The UIEVENTS natives: the event queues UI apps post to. The UI flow posts an
-- event to a channel (a hash such as GENERIC_SHOP_UI_EVENTS); a script reads a
-- channel by looping while an event is pending: peek the front event, act on it,
-- pop it. An event is the struct below, filled by PeekMessage and GetMessage.
--
-- UI_SCRIPT_EVENT, 32 bytes, four 8-byte fields:
--   0x00 eventType: an eUIScriptEventType hash, such as NEW_ACTIVITY
--   0x08 intParam: an int, such as a palette or list index
--   0x10 hashParam: a hash, such as the entry of a NEW_ACTIVITY event
--   0x18 datastoreParam: a databinding entry id, checked with
--     Databinding.IsEntryValid
--
-- Not wrapped: none

local Util <const> = NativeLib.Util

---@class NativeLibNativesUiEvents
local UiEvents = {}
NativeLib.Natives.UiEvents = UiEvents

-- ===================================================================
-- Reading
-- ===================================================================

--- Checks whether an event waits on a channel.
---
--- Native: `EVENTS_UI_IS_PENDING` (0x67ED5A7963F2F722).
--- It is the loop condition of every reader.
---@param channel string|integer The channel's name or hash.
---@return boolean pending Whether an event waits.
function UiEvents.IsPending(channel)
    return Util.IsTrue(EventsUiIsPending(Util.ToHash(channel)))
end

--- Copies the event at the front of a channel into a struct, without removing it.
---
--- Native: `EVENTS_UI_PEEK_MESSAGE` (0x90237103F27F7937).
--- Writes 32 bytes, the UI_SCRIPT_EVENT in this file's header, so the view needs
--- at least 32. Callers then pop the event with PopMessage.
---@param channel string|integer The channel's name or hash.
---@param view table A DataView of at least 32 bytes the event is written to.
---@return boolean read Whether an event was read.
function UiEvents.PeekMessage(channel, view)
    return Util.IsTrue(Citizen.InvokeNative(0x90237103F27F7937, Util.ToHash(channel), view:Buffer())) -- EVENTS_UI_PEEK_MESSAGE
end

--- Copies the event at the front of a channel into a struct.
---
--- Native: `EVENTS_UI_GET_MESSAGE` (0xE24E957294241444).
--- Writes the same UI_SCRIPT_EVENT as PeekMessage, 32 bytes, and removes the
--- event, as a peek and a pop together: a second call gives false.
---@param channel string|integer The channel's name or hash.
---@param view table A DataView of at least 32 bytes the event is written to.
---@return boolean read Whether an event was read.
function UiEvents.GetMessage(channel, view)
    return Util.IsTrue(Citizen.InvokeNative(0xE24E957294241444, Util.ToHash(channel), view:Buffer())) -- EVENTS_UI_GET_MESSAGE
end

-- ===================================================================
-- Removing
-- ===================================================================

--- Removes the event at the front of a channel.
---
--- Native: `EVENTS_UI_POP_MESSAGE` (0x8E8A2369F48EC839).
--- Alone in a loop it drops the events left on a channel: it dropped two queued
--- events one at a time until IsPending was false.
---@param channel string|integer The channel's name or hash.
function UiEvents.PopMessage(channel)
    EventsUiPopMessage(Util.ToHash(channel))
end
