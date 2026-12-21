-- The UISTICKYFEED natives: the game's modal alerts, which stay on screen until
-- a script clears them. Every create native takes two struct buffers, an alert
-- data struct and a display struct, plus a trailing flag, and returns the
-- sticky message's id (0 when refused). The id goes to GetMessageState,
-- UpdateMessage and ClearMessage. A button press arrives as a UI event on the
-- alert's channel (STATUS_ALERT_FEED, WARNING_FEED) and as an INPUT_STICKY_FEED_*
-- control, and STICKY_FEED_CLEARED reports the alert gone.
--
-- A sticky message's state is the feed's: 0 initializing, 1 queued, 2 waiting to
-- show, 3 entering, 4 showing, 5 exiting, 6 complete. The sticky channels the
-- scripts query are 1 (status alert) and 2 (warning).
--
-- Every struct is an array of 8-byte slots, slot N at byte offset N * 8, built
-- with DataView and passed as view:Buffer(). Strings in a slot are var-string
-- pointers; button texts are hashes of text keys (a literal shows blank). The
-- alert data struct (19 slots) is the same for every alert:
--   +0   sound set, a string pointer (0 for none)
--   +8   sound name, a string pointer (0 for none)
--   +16  an int; 0, or 4 on the story's mission-fail alert (its meaning is
--        unverified)
--   +24  accept button text hash
--   +32  0
--   +40  0
--   +48  accept button held flag (1 on every button of the mission-fail alert;
--        what it changes is unverified)
--   +56  back button text hash
--   +64  0
--   +72  0
--   +80  back button held flag
--   +88  option button text hash
--   +96  0
--   +104 0
--   +112 option button held flag
--   +120 option-alt button text hash
--   +128 0
--   +136 0
--   +144 option-alt button held flag
--
-- Not wrapped: none

local Util <const> = NativeLib.Util

---@class NativeLibNativesUiStickyFeed
local UiStickyFeed = {}
NativeLib.Natives.UiStickyFeed = UiStickyFeed

-- ===================================================================
-- Alerts
-- ===================================================================

--- Creates the status alert, a blocking full-screen modal with a title, a text
--- and up to four buttons.
---
--- Native: `_UI_STICKY_FEED_CREATE_ERROR_MESSAGE` (0x9F2CC2439A04E7BA). Its
--- buttons arrive on STATUS_ALERT_FEED. Display struct (3 slots): +0 0, +8 the
--- title, +16 the text.
---@param data DataView The alert data struct (19 slots, see the file header).
---@param display DataView The error display struct (3 slots).
---@param flag boolean The trailing flag; true in every script call. What false
--- changes is unverified.
---@return integer id The sticky message's id, or 0 when refused.
function UiStickyFeed.CreateErrorMessage(data, display, flag)
    return Citizen.InvokeNative(0x9F2CC2439A04E7BA, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_STICKY_FEED_CREATE_ERROR_MESSAGE
end

--- Creates the death alert, a large title with buttons and no body text.
---
--- Native: `_UI_STICKY_FEED_CREATE_DEATH_FAIL_MESSAGE` (0x815C4065AE6E6071). The
--- story's DEAD screen; its scripts never run online, but it works there.
--- Display struct (2 slots): +0 0, +8 the title.
---@param data DataView The alert data struct (19 slots, see the file header).
---@param display DataView The death display struct (2 slots).
---@param flag boolean The trailing flag; true in every script call.
---@return integer id The sticky message's id, or 0 when refused.
function UiStickyFeed.CreateDeathFailMessage(data, display, flag)
    return Citizen.InvokeNative(0x815C4065AE6E6071, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_STICKY_FEED_CREATE_DEATH_FAIL_MESSAGE
end

--- Creates the warning alert, the full-screen "WARNING" or "ALERT" screen with a
--- title, a text and buttons.
---
--- Native: `_UI_STICKY_FEED_CREATE_WARNING_MESSAGE` (0x339E16B41780FC35). Its
--- buttons arrive on WARNING_FEED. Display struct (4 slots): +0 0, +8 an int (0,
--- or 2 on the jail warning; its meaning is unverified), +16 the title, +24 the
--- text.
---@param data DataView The alert data struct (19 slots, see the file header).
---@param display DataView The warning display struct (4 slots).
---@param flag boolean The trailing flag; true in every script call.
---@return integer id The sticky message's id, or 0 when refused.
function UiStickyFeed.CreateWarningMessage(data, display, flag)
    return Citizen.InvokeNative(0x339E16B41780FC35, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_STICKY_FEED_CREATE_WARNING_MESSAGE
end

--- Rewrites the title and the text of a live alert.
---
--- Native: `_UI_STICKY_FEED_UPDATE_MESSAGE` (0xBC6F454E310124DA). The one script
--- caller updates an error-shaped alert: its title changes live, a warning's does
--- not. Display struct (3 slots): +0 an int, +8 the title, +16 the text.
---@param id integer The sticky message's id, as a create gives it.
---@param display DataView The error display struct (3 slots).
---@param flag boolean The trailing flag; true in the script.
function UiStickyFeed.UpdateMessage(id, display, flag)
    Citizen.InvokeNative(0xBC6F454E310124DA, id, display:Buffer(), flag == true) -- _UI_STICKY_FEED_UPDATE_MESSAGE
end

--- Takes an alert off the screen.
---
--- Native: `_UI_STICKY_FEED_CLEAR_MESSAGE` (0x00A15B94CBA4F76F). The scripts call
--- it right after reading their answer. The alert exits in about 780 ms and no
--- STICKY_FEED_CLEARED event stays pending.
---@param id integer The sticky message's id, as a create gives it.
function UiStickyFeed.ClearMessage(id)
    UiStickyFeedClearMessage(id)
end

-- ===================================================================
-- State
-- ===================================================================

--- Checks whether a sticky channel shows a message.
---
--- Native: `_UI_STICKY_FEED_IS_CHANNEL_ACTIVE` (0xC5C395C60B542A3C). The scripts
--- only pass 1 (status alert, a test for a blocked player) and 2 (warning).
---@param channel integer The sticky feed channel.
---@return boolean active
function UiStickyFeed.IsChannelActive(channel)
    return Util.IsTrue(Citizen.InvokeNative(0xC5C395C60B542A3C, channel, Citizen.ResultAsInteger())) -- _UI_STICKY_FEED_IS_CHANNEL_ACTIVE
end

--- Checks whether any alert screen, a warning, a status alert or a death alert,
--- shows.
---
--- Native: `_UI_STICKY_FEED_IS_ALERT_SCREEN_ACTIVE` (0xF8806EC3FF840FDC).
---@return boolean active
function UiStickyFeed.IsAlertScreenActive()
    return Util.IsTrue(UiStickyFeedIsAlertScreenActive())
end

--- Gets the state of a sticky message: 0 initializing, 1 queued, 2 waiting to
--- show, 3 entering, 4 showing, 5 exiting, 6 complete.
---
--- Native: `_UI_STICKY_FEED_GET_MESSAGE_STATE` (0x07954320D77F6A3D). The scripts
--- fade the screen in once the state is 3 or more after a death alert. An id of 0
--- or an unknown id gives 6 (complete).
---@param id integer The sticky message's id, as a create gives it.
---@return integer state The message's state.
function UiStickyFeed.GetMessageState(id)
    return Citizen.InvokeNative(0x07954320D77F6A3D, id, Citizen.ResultAsInteger()) -- _UI_STICKY_FEED_GET_MESSAGE_STATE
end
