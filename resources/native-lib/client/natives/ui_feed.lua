-- The UIFEED natives: the game's HUD message feed. Every post native takes two
-- struct buffers, a data struct and a display struct, plus the trailing flags
-- the game's scripts pass, and returns the feed message's id (0 when the game
-- refuses the post, so nothing shows). The id goes to GetMessageState,
-- ClearMessage and the find functions. Each kind of message lives on a feed
-- channel: 1 help, 2 location, 3 objective, 4 subtitle, 5 ticker, 6 toast,
-- 7 transaction, 8 transportation, 9 mission name, 10 reticle message,
-- 11 shards, 12 score timer message, 13 voice chat.
--
-- A message's state: 0 initializing, 1 queued, 2 waiting to show, 3 entering,
-- 4 showing, 5 exiting, 6 complete.
--
-- Every struct is an array of 8-byte slots, slot N at byte offset N * 8, built
-- with DataView and passed as view:Buffer(). Allocate the full sizes below: the
-- game reads more slots than the scripts write, and an undersized struct
-- crashes the game. Strings in a slot are var-string pointers; hashes are
-- Int64. The data struct (13 slots) is the same for every post but the sticky
-- ones:
--   +0   duration in ms (-2 lets the feed use its own, -1 shows until cleared)
--   +8   sound set, a string pointer (0 for none)
--   +16  sound name, a string pointer (0 for none; a nonzero integer throws)
--   +24  flags: on an objective 1 fades faster and 2 plays no sound; on a story
--        toast 1 was seen on Mission Complete (the other bits are unverified)
--   +32  UI app hash, for a toast that opens an app
--   +40  UI app entry hash
--   +48  interaction text, a string pointer (toasts); it shows literally, so
--        pass resolved text, not a label key
--   +56  never written by the scripts
--   +64  never written by the scripts
--   +72  UI event channel hash
--   +80  databinding entry, an int
--   +88  event hash
--   +96  event int
--
-- Not wrapped: none. The research suggests leaving out SetChannelValue,
-- FindMessage and IsChannelReady for their unknown meaning and one script
-- caller each, but the library's feed calls them, so the layer wraps them

local Util <const> = NativeLib.Util

---@class NativeLibNativesUiFeed
local UiFeed = {}
NativeLib.Natives.UiFeed = UiFeed

-- ===================================================================
-- Toasts
-- ===================================================================

--- Posts the game's standard toast at the top left: an icon, a title, a text
--- and an optional prompt line that opens a UI app or sends a UI event.
---
--- Native: `_UI_FEED_POST_SAMPLE_TOAST` (0x26E87218390E6729). The name is
--- misleading, since it is the game's plain toast (feed channel 6). Toast display
--- struct (8 slots): +0 the feed message category index (0 to 7 draw in free roam,
--- 8 and above and -1 stay queued without a sound; the scripts write 0, and 1 on
--- invite toasts, which draws over the pause menu and the player menus while the
--- others wait), +8 title, +16 text, +24 0, +32 icon dictionary hash, +40 icon
--- texture hash, +48 icon color hash, +56 1 (0 for ped headshots).
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The toast display struct (8 slots).
---@param first boolean The first trailing flag; true in nearly every script call.
---@param second boolean The second trailing flag; true in nearly every script
--- call. What false changes is unverified.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostToast(data, display, first, second)
    return Citizen.InvokeNative(0x26E87218390E6729, data:Buffer(), display:Buffer(), first == true, second == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_SAMPLE_TOAST
end

--- Posts a toast that opens the collector's bag on a collectable category.
---
--- Native: `_0xAFF5BE9BA496CE40` (0xAFF5BE9BA496CE40). Online scripts only.
--- Data struct: duration 8000, the sounds Mission_Complete_Sounds and
--- Mission_Complete_Enter, app hash COLLECTORS, entry hash COLLECTORS_BAG_DETAILS
--- and the interaction text. Display struct: the toast display (8 slots). The
--- text line scrolls to "Hold [F1] for details" and holding opens the collector's
--- bag.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The toast display struct (8 slots).
---@param first boolean The first trailing flag; true in the scripts.
---@param second boolean The second trailing flag; true in the scripts.
---@param category string|integer The collectable category, such as
--- WEEKLY_COLLECTABLES, a hash and not a string slot.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostCollectorToast(data, display, first, second, category)
    return Citizen.InvokeNative(0xAFF5BE9BA496CE40, data:Buffer(), display:Buffer(), first == true, second == true, Util.ToHash(category), Citizen.ResultAsInteger()) -- _0xAFF5BE9BA496CE40
end

--- Posts a toast that links to a naturalist app tab, as the Animal Field Guide
--- updates do.
---
--- Native: `_UI_FEED_POST_SAMPLE_TOAST_WITH_APP_LINK` (0x38838A646FB30AAE).
--- Online scripts only; the name is misleading, since every toast can carry an
--- app link. Data struct: app hash at +32, entry at +40 and the interaction
--- text at +48. Display struct: the toast display (8 slots).
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The toast display struct (8 slots).
---@param first boolean The first trailing flag; true in the scripts.
---@param second boolean The second trailing flag; true in the scripts.
---@param third boolean The last flag, a boolean and not a hash; false in the
--- scripts. What true changes is unverified.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostCompendiumToast(data, display, first, second, third)
    return Citizen.InvokeNative(0x38838A646FB30AAE, data:Buffer(), display:Buffer(), first == true, second == true, third == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_SAMPLE_TOAST_WITH_APP_LINK
end

--- Posts the ability-card style toast: a foreground icon over a card background.
---
--- Native: `_UI_FEED_POST_SAMPLE_NOTIFICATION` (0xC927890AA64E9661). The name is
--- misleading, since it is a dual-layer texture toast (feed channel 6). Dual-layer
--- display struct (10 slots): +0 category index, +8 title, +16 text, +24 0, +32
--- icon dictionary hash, +40 icon texture hash, +48 background dictionary hash, +56
--- background texture hash, +64 background color hash, +72 1. Its enter animation
--- always scrolls to the interaction text, so repeat the text there.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The dual-layer display struct (10 slots).
---@param first boolean The first trailing flag; true in the scripts.
---@param second boolean The second trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostDualLayerToast(data, display, first, second)
    return Citizen.InvokeNative(0xC927890AA64E9661, data:Buffer(), display:Buffer(), first == true, second == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_SAMPLE_NOTIFICATION
end

--- Posts a toast with a colored badge that holds a short text, such as a rank.
---
--- Native: `_UI_FEED_POST_RANKUP_TOAST` (0x3F9FDDBA79117C69). Online scripts only.
--- Display struct: the toast display (8 slots) with the badge text, a string
--- pointer, at +24 instead of 0. The icon color at +48 is never set by the
--- scripts; a color hash there colors the badge (blue and red were seen).
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The toast display struct (8 slots).
---@param first boolean The first trailing flag; true in the scripts.
---@param second boolean The second trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostRankupToast(data, display, first, second)
    return Citizen.InvokeNative(0x3F9FDDBA79117C69, data:Buffer(), display:Buffer(), first == true, second == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_RANKUP_TOAST
end

--- Posts the tip toast variant.
---
--- Native: `_0x18D6869FBFFEC0F8` (0x18D6869FBFFEC0F8). Story scripts only; what it
--- shows differently from a plain toast is unverified. Data struct: as the
--- plain toast. Display struct: the toast display (8 slots).
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The toast display struct (8 slots).
---@param first boolean The first trailing flag; true in the scripts.
---@param second boolean The second trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostTipToast(data, display, first, second)
    return Citizen.InvokeNative(0x18D6869FBFFEC0F8, data:Buffer(), display:Buffer(), first == true, second == true, Citizen.ResultAsInteger()) -- _0x18D6869FBFFEC0F8
end

-- ===================================================================
-- Notices & Tickers
-- ===================================================================

--- Posts a short tip at the top left (feed channel 1).
---
--- Native: `_UI_FEED_POST_HELP_TEXT` (0x049D5C615BD38BAD). Data struct: the
--- duration at +0, with the full 13 slots. Display struct (at least 2 slots): +8
--- the text, a game text key or a var string. Not shown while a shop is open.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The line display struct.
---@param flag boolean The trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostHelpText(data, display, flag)
    return Citizen.InvokeNative(0x049D5C615BD38BAD, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_HELP_TEXT
end

--- Posts a one-line ticker at the middle right of the screen (feed channel 5).
---
--- Native: `_UI_FEED_POST_FEED_TICKER` (0xB2920B9760F0F36B). Data struct: 7
--- slots, the duration at +0. Display struct: 3 slots, +8 the text. These are
--- the sizes tested in game: other sizes crashed the game on post. Every positive
--- duration, and nil, showed for a fixed 3.1 s; only -1 keeps it until cleared.
---@param data DataView The data struct (7 slots, see the file header).
---@param display DataView The line display struct (3 slots).
---@param flag boolean The trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostTicker(data, display, flag)
    return Citizen.InvokeNative(0xB2920B9760F0F36B, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_FEED_TICKER
end

--- Posts the current objective line (feed channel 3).
---
--- Native: `_UI_FEED_POST_OBJECTIVE` (0xCEDBF17EFCC0E4A4). Data struct: the
--- duration at +0 (-1 shows until cleared), sounds at +8 and +16 (0 or a valid
--- string pointer) and the flags at +24 (1 fades faster, 2 plays no sound).
--- Display struct: +8 the text.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The line display struct.
---@param flag boolean The trailing flag; true in the library's calls.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostObjective(data, display, flag)
    return Citizen.InvokeNative(0xCEDBF17EFCC0E4A4, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_OBJECTIVE
end

-- ===================================================================
-- Shards & Banners
-- ===================================================================

--- Posts the place-name card for a location, with a line under it (feed
--- channel 2).
---
--- Native: `_UI_FEED_POST_LOCATION_SHARD` (0xD05590C1AB38F068). The database
--- names the first two parameters duration and data, but they are the data
--- struct and the display struct. Data struct: the duration at +0 (4000 in the
--- scripts) with the full 13 slots. Display struct: +8 a `feed_location` texture
--- name such as TOWN_VALENTINE (a plain place string shows a blank title), +16 the
--- line under it.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The location display struct (3 slots).
---@param first boolean The first trailing flag; false in the scripts.
---@param second boolean The second trailing flag; true in the scripts. What
--- either changes is unverified.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostLocationShard(data, display, first, second)
    return Citizen.InvokeNative(0xD05590C1AB38F068, data:Buffer(), display:Buffer(), first == true, second == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_LOCATION_SHARD
end

--- Posts the mission title at the bottom right (feed channel 9).
---
--- Native: `_UI_FEED_POST_MISSION_NAME` (0x2024F4F333095FB1). Display struct: +8
--- the text.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The line display struct.
---@param flag boolean The trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostMissionName(data, display, flag)
    return Citizen.InvokeNative(0x2024F4F333095FB1, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_MISSION_NAME
end

--- Posts a short text near the reticle (feed channel 10), such as "+5 s".
---
--- Native: `_UI_FEED_POST_RETICLE_MESSAGE` (0x893128CDB4B81FBB). Online scripts
--- only. Display struct (3 slots): +8 the text, +16 the template (0 simple, 1
--- special, as the races' points use). The simple template draws the text on a
--- dark rounded box; the special one draws the text alone with a soft shadow.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The reticle display struct (3 slots).
---@param flag boolean The trailing flag; true in the scripts, false in races.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostReticleMessage(data, display, flag)
    return Citizen.InvokeNative(0x893128CDB4B81FBB, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_RETICLE_MESSAGE
end

--- Posts a shard at the top center with one heading (feed channel 11).
---
--- Native: `_UI_FEED_POST_ONE_TEXT_SHARD` (0x860DDFE97CC94DF0). Online scripts
--- only. Display struct (2 slots): +8 the heading.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The shard display struct (2 slots).
---@param flag boolean The trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostOneTextShard(data, display, flag)
    return Citizen.InvokeNative(0x860DDFE97CC94DF0, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_ONE_TEXT_SHARD
end

--- Posts a shard with a heading and a line under it (feed channel 11).
---
--- Native: `_UI_FEED_POST_TWO_TEXT_SHARD` (0xA6F4216AB10EB08E). Online scripts
--- only. Display struct (3 slots): +8 the heading, +16 the line.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The shard display struct (3 slots).
---@param first boolean The first trailing flag; true in the scripts.
---@param second boolean The second trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostTwoTextShard(data, display, first, second)
    return Citizen.InvokeNative(0xA6F4216AB10EB08E, data:Buffer(), display:Buffer(), first == true, second == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_TWO_TEXT_SHARD
end

--- Posts a shard with a heading and two lines under it (feed channel 11).
---
--- Native: `_UI_FEED_POST_THREE_TEXT_SHARD` (0x02BCC0FE9EBA3529). Online scripts
--- only. Display struct (4 slots): +8 the heading, +16 line 1, +24 line 2; the two
--- lines alternate under the heading instead of showing together.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The shard display struct (4 slots).
---@param first boolean The first trailing flag; true in the scripts.
---@param second boolean The second trailing flag; true in the scripts.
---@param third boolean The third trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostThreeTextShard(data, display, first, second, third)
    return Citizen.InvokeNative(0x02BCC0FE9EBA3529, data:Buffer(), display:Buffer(), first == true, second == true, third == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_THREE_TEXT_SHARD
end

--- Posts a line under the score timer (feed channel 12), such as "RIVAL TOOK
--- THE LEAD".
---
--- Native: `_UI_FEED_POST_GAME_UPDATE_SHARD` (0x8D1249BD28791878). Online scripts
--- only; the id is 0 unless a score-timer HUD scene (mp_hud/central_info_scene)
--- is loaded. Display struct (3 slots): +8 the text, +16 the color hash.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The game update display struct (3 slots).
---@param flag boolean The trailing flag; true in the scripts.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostGameUpdateShard(data, display, flag)
    return Citizen.InvokeNative(0x8D1249BD28791878, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_GAME_UPDATE_SHARD
end

--- Posts a speaker icon with the talker's name (feed channel 13).
---
--- Native: `_UI_FEED_POST_VOICE_CHAT_FEED` (0xC48152BC6B3E821C). Online scripts
--- only; refused (id 0) while the voice chat setting is off, shown at the right
--- when it is on. Data struct: the
--- duration at +0 (-1 in the script). Display struct (3 slots): +8 the name,
--- +16 the color hash.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The voice chat display struct (3 slots).
---@param flag boolean The trailing flag; false in the one script call.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostVoiceChatFeed(data, display, flag)
    return Citizen.InvokeNative(0xC48152BC6B3E821C, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_VOICE_CHAT_FEED
end

-- ===================================================================
-- Transactions
-- ===================================================================

--- Posts a transaction line at the right, such as "$12.50" or "Lost 5 Arrows"
--- (feed channel 7).
---
--- Native: `_UI_FEED_POST_SAMPLE_TOAST_RIGHT` (0xB249EBCB30DD88E0). The name is
--- misleading, since it is the transaction feed. Data struct: the duration 450
--- at +0, the sound set and name at +8 and +16 (such as Transaction_Feed_Sounds
--- and Transaction_Positive) and 0 at +24. Transaction display struct (7
--- slots): +8 text, +16 icon dictionary as a string pointer (not a hash; it
--- picks the icon style), +24 icon texture hash, +32 negative flag (1 shows it
--- red), +40 color hash, +48 0.
---@param data DataView The data struct (13 slots, see the file header).
---@param display DataView The transaction display struct (7 slots).
---@param flag boolean The trailing flag; true in nearly every script call.
---@return integer id The feed message's id, or 0 when refused.
function UiFeed.PostTransaction(data, display, flag)
    return Citizen.InvokeNative(0xB249EBCB30DD88E0, data:Buffer(), display:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _UI_FEED_POST_SAMPLE_TOAST_RIGHT
end

-- ===================================================================
-- Clearing & Finding
-- ===================================================================

--- Removes the current and the queued messages of a feed channel.
---
--- Native: `UI_FEED_CLEAR_CHANNEL` (0xDD1232B332CBB9E7). What the two flags change
--- is unverified; (true, false) removed a toast with nothing queued after it.
---@param channel integer The feed channel (see the file header).
---@param first boolean The first flag; true in nearly every script call.
---@param second boolean The second flag; true when a script moves on from an
--- objective or a shard, false in most calls.
function UiFeed.ClearChannel(channel, first, second)
    UiFeedClearChannel(channel, first == true, second == true)
end

--- Removes every message of every feed channel, including the library's own
--- objective and location messages.
---
--- Native: `_UI_FEED_CLEAR_ALL_CHANNELS` (0x6035E8FBCA32AC5E).
--- Every message went to state 6 and every channel's current message to 0.
function UiFeed.ClearAllChannels()
    Citizen.InvokeNative(0x6035E8FBCA32AC5E) -- _UI_FEED_CLEAR_ALL_CHANNELS
end

--- Removes one feed message by its id.
---
--- Native: `_UI_FEED_CLEAR_HELP_TEXT_FEED` (0x2F901291EF177B02). The name says
--- help text, but the library clears every kind with it, toasts and location
--- shards included.
---@param id integer The feed message's id, as a post gives it.
---@param flag boolean The flag; false in most script calls, true in the
--- databinding-driven clears. What it changes is unverified.
function UiFeed.ClearMessage(id, flag)
    UiFeedClearHelpTextFeed(id, flag == true)
end

--- Finds the id of a help notice that shows or waits to show by its text key.
---
--- Native: `_0x4E88A65968A55C78` (0x4E88A65968A55C78). It matches the game text
--- key, so a notice posted as a literal var string is not found. Which channel
--- it searches is unverified. Struct (2 slots): +8 the text key, a string
--- pointer.
---@param struct DataView The text struct (2 slots).
---@param flag boolean The flag; true in every script call.
---@return integer id The message's id, or 0 when none shows.
function UiFeed.FindHelpText(struct, flag)
    return Citizen.InvokeNative(0x4E88A65968A55C78, struct:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _0x4E88A65968A55C78
end

--- Finds the id of a message of another feed by its text key.
---
--- Native: `_0x0FD07141AD048AAE` (0x0FD07141AD048AAE). Used once, in a story
--- script; which feed it searches (the subtitles, perhaps) is unverified.
--- Struct (2 slots): +8 the text key, a string pointer.
---@param struct DataView The text struct (2 slots).
---@param flag boolean The flag; true in the script.
---@return integer id The message's id, or 0 when none shows.
function UiFeed.FindMessage(struct, flag)
    return Citizen.InvokeNative(0x0FD07141AD048AAE, struct:Buffer(), flag == true, Citizen.ResultAsInteger()) -- _0x0FD07141AD048AAE
end

-- ===================================================================
-- State & Channels
-- ===================================================================

--- Gets the state of a feed message: 0 initializing, 1 queued, 2 waiting to
--- show, 3 entering, 4 showing, 5 exiting, 6 complete.
---
--- Native: `_UI_FEED_GET_MESSAGE_STATE` (0x59FA676177DBE4C9). An id of 0 or an
--- unknown id gives 6 (complete).
---@param id integer The feed message's id, as a post gives it.
---@return integer state The message's state.
function UiFeed.GetMessageState(id)
    return UiFeedGetMessageState(id)
end

--- Gets the id of the message a feed channel shows now.
---
--- Native: `UI_FEED_GET_CURRENT_MESSAGE` (0xC17F69E1418CD11F).
---@param channel integer The feed channel (see the file header).
---@return integer id The message's id, or 0 when none shows.
function UiFeed.GetCurrentMessage(channel)
    return UiFeedGetCurrentMessage(channel)
end

--- Sets an unknown integer value on a feed channel.
---
--- Native: `_0x6D85126F6CCF02C9` (0x6D85126F6CCF02C9). The scripts only call it
--- as (10, 7, true) during cleanup. It completes every message of a feed message
--- category (the toast display's +0 field) on the channel: the flag true ends it
--- at once, false with its exit animation.
---@param channel integer The feed channel (see the file header).
---@param value integer The feed message category; 7 in the scripts.
---@param flag boolean The flag; true in the scripts.
function UiFeed.SetChannelValue(channel, value, flag)
    Citizen.InvokeNative(0x6D85126F6CCF02C9, channel, value, flag == true) -- _0x6D85126F6CCF02C9
end

--- Checks a boolean about a feed channel that the scripts read as "may the next
--- shard replace this one".
---
--- Native: `_0xB7223B91CD6B7E07` (0xB7223B91CD6B7E07). Only channel 11 is passed
--- in the scripts; the meaning is unverified (unclear). The one script that reads
--- it, the online fetch missions, waits while its shard is live and the channel is
--- not ready, so ready probably means the next shard may follow. It read false
--- for channels 0 to 14 in every state tried, including channel 11 through a
--- whole shard's life, a queued second shard, other flags and a hidden HUD.
---@param channel integer The feed channel (see the file header).
---@return boolean ready
function UiFeed.IsChannelReady(channel)
    return Util.IsTrue(Citizen.InvokeNative(0xB7223B91CD6B7E07, channel, Citizen.ResultAsInteger())) -- _0xB7223B91CD6B7E07
end
