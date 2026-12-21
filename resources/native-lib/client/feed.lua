-- The game's feed: toasts and notices at the top left, tickers at the middle
-- right, transactions at the right, shards, game updates and mission names in
-- the middle, reticle messages, and sticky alerts the player answers with a
-- button. Every post returns the feed message's id, which Feed.Remove takes.
--
-- Every post also takes the native's unknown parameters, filled as the game's
-- scripts fill them: dataSlots and displaySlots set a struct slot by its
-- 1-based number ({ [4] = 1 }), and flags sets the true-or-false arguments
-- after the structs, in order (true unless given)

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local DataView <const> = NativeLib.DataView
local UiFeed <const> = NativeLib.Natives.UiFeed
local UiStickyFeed <const> = NativeLib.Natives.UiStickyFeed

---@class NativeLibFeed
local Feed = {}
NativeLib.Feed = Feed

-- A toast's duration when it gives none
local DEFAULT_DURATION_MS <const> = 5000

-- A ticker's duration, and a toast prompt's text, when they give none
local DEFAULT_TICKER_MS <const> = 3000
local DEFAULT_INTERACTION_TEXT <const> = Text.GetGameText("INPUT_FEED_INTERACT_GENERIC")

-- What a shard, a game update, a mission name and a reticle message show when
-- they give no duration: -2 lets the feed use its own, as the game's scripts do
local FEED_DURATION <const> = -2

-- What a transaction shows when it gives no duration, as the game's scripts post
-- every one
local DEFAULT_TRANSACTION_MS <const> = 450

-- The slots in a feed message's data struct, as the game's scripts make it
local DATA_SLOTS <const> = 13

-- The slots in a sticky alert's data struct: two sound slots, a slot, then four
-- buttons of four slots each
local ALERT_SLOTS <const> = 19

-- The alert's buttons, by the 1-based slot their text's hash goes in; whether
-- the player holds it goes three slots after
local ALERT_BUTTONS <const> = {
    { name = "accept", slot = 4 },
    { name = "back", slot = 8 },
    { name = "option", slot = 12 },
    { name = "optionAlt", slot = 16 },
}

-- The button a sticky alert's ITEM_SELECTED event names, by its unsigned hash,
-- as NativeLib.UiEvents reads it
local ALERT_BUTTON_TYPES <const> = {
    [Util.ToUnsigned(`UI_STICKY_FEED_BUTTON_TYPE_ACCEPT`)] = "accept",
    [Util.ToUnsigned(`UI_STICKY_FEED_BUTTON_TYPE_BACK`)] = "back",
    [Util.ToUnsigned(`UI_STICKY_FEED_BUTTON_TYPE_OPTION`)] = "option",
    [Util.ToUnsigned(`UI_STICKY_FEED_BUTTON_TYPE_OPTION_ALT`)] = "optionAlt",
}

-- The event a sticky alert sends when the player presses one of its buttons,
-- unsigned as NativeLib.UiEvents reads it
local ITEM_SELECTED <const> = Util.ToUnsigned(`ITEM_SELECTED`)

-- The event the game sends when it clears a sticky alert itself (no game
-- script reads it)
local STICKY_FEED_CLEARED <const> = Util.ToUnsigned(`STICKY_FEED_CLEARED`)

-- How long after an alert shows its buttons start to count, as the game's
-- scripts ignore a press in the first 250 ms (often the press that opened it)
local ALERT_INPUT_DELAY_MS <const> = 250

-- The UI event channels the game's scripts read the sticky alerts' buttons on:
-- warnings on WARNING_FEED, the online tutorial's alert on STATUS_ALERT_FEED
local ALERT_CHANNELS <const> = {
    "STATUS_ALERT_FEED",
    "WARNING_FEED",
}

---@class NativeLibFeedState
---@field alerts table<integer, table> The sticky alerts that show, by id: their
--- onButton, onCleared and when they were posted.
---@field watching boolean Whether a thread reads the alerts' channels.
---@field notices table<string, integer> The help notices Feed.PostHelp posted:
--- their id by their text, for Feed.FindHelp.
local State = {
    alerts = {},
    watching = false,
    notices = {},
}

-- The last message state in which a feed or sticky feed message still shows or
-- waits to (see Feed.GetMessageState); later states are exiting and complete
local LAST_SHOWN <const> = 4

-- The state a sticky alert is in once it is gone
local ALERT_COMPLETE <const> = 6

--- Packs values into a struct of 8-byte slots, as the feed natives read it. Missing
--- values are 0.
---@param values table<integer, integer> The values, by 1-based slot.
---@param count integer The number of slots in the struct.
---@return table struct The packed struct, a DataView.
local function packSlots(values, count)
    local buffer = DataView.ArrayBuffer(count * 8)
    for index = 1, count do
        buffer:SetInt64((index - 1) * 8, values[index] or 0)
    end

    return buffer
end

--- Gets a var string for a text, or 0 for none.
---@param text any The text.
---@return integer varString
local function toVarString(text)
    if text == nil or text == "" then return 0 end
    return Text.CreateVarString(text)
end

--- Packs a struct's values with a post's own slot values over them, for the
--- slots whose meaning isn't known: the game's scripts leave them at 0.
---@param values table<integer, integer> The values, by 1-based slot.
---@param overrides table<integer, integer>? The post's own values, by slot.
---@param count integer The number of slots in the struct.
---@return table struct The packed struct, a DataView.
local function packWith(values, overrides, count)
    for slot, value in pairs(overrides or {}) do
        if slot >= 1 and slot <= count then
            values[slot] = math.floor(value)
        end
    end

    return packSlots(values, count)
end

--- Gets the true-or-false arguments a post native takes after its structs, true
--- each unless the post gives its own, as the game's scripts pass them.
---@param flags boolean[]? The post's own, in order.
---@param count integer How many the native takes.
---@return boolean[] arguments The arguments.
local function toFlags(flags, count)
    local values = {}
    for index = 1, count do
        local flag = flags and flags[index]
        values[index] = flag ~= false
    end

    return values
end

--- Gets a toast's feed message category from its options. Only 0 to 7 show, so
--- anything else is an error; highPriority gives 1 unless category is set.
---@param options table The toast's options.
---@return integer category The category index.
local function toCategory(options)
    local category = options.category
    if category == nil then return options.highPriority and 1 or 0 end

    if math.type(category) ~= "integer" or category < 0 or category > 7 then
        error(("category must be a whole number from 0 to 7, got %s"):format(tostring(category)), 0)
    end

    return category
end

--- Gets the two var strings of a sound, or none.
---@param sound table|false|nil { name, soundSet }, or false or nil for none.
---@return integer soundSet
---@return integer name
local function toSound(sound)
    if not sound then return 0, 0 end
    return toVarString(sound.soundSet), toVarString(sound.name)
end

--- Packs the data struct a feed message starts with: how long it shows and its
--- sound, then a toast's prompt (the app it launches and the script event it
--- sends).
---@param options table durationMs, sound, immediate, app, entry,
--- interactionText, lineText, channel, datastore, hash, int and dataSlots.
---@param durationMs integer How long it shows when options gives no time.
---@return table data The data struct, a DataView.
local function packData(options, durationMs)
    local soundSet, soundName = toSound(options.sound)
    local hasPrompt = options.app ~= nil or options.channel ~= nil
    local interactionText = options.lineText
    if hasPrompt then
        interactionText = options.interactionText or DEFAULT_INTERACTION_TEXT
    end

    return packWith({
        math.floor(options.durationMs or durationMs),
        soundSet,
        soundName,
        options.immediate and 1 or 0,
        Util.ToHash(options.app),
        Util.ToHash(options.entry),
        toVarString(interactionText),
        0,
        0,
        Util.ToHash(options.channel),
        math.floor(options.datastore or 0),
        Util.ToHash(options.hash),
        math.floor(options.int or 0),
    }, options.dataSlots, DATA_SLOTS)
end

--- Gets a message's sound: the given one, or false for none, or the default.
---@param sound table|false|nil
---@param default table The sound when it gives none.
---@return table|false sound
local function withSound(sound, default)
    if sound == nil then return default end

    return sound
end

-- The sound of a toast that gives none, as Red Dead Online's toasts play
local TOAST_SOUND <const> = { name = "Toast_On", soundSet = "HUD_Toast_Soundset" }

-- The sound of a transaction that gives none, as the game's item transactions
-- play
local TRANSACTION_SOUND <const> = {
    name = "Transaction_Positive",
    soundSet = "Transaction_Feed_Sounds",
}

--- Gets an icon's dictionary and texture from { dict, texture } or
--- { dictionary, texture }.
---@param icon table? The icon.
---@param dict string The dictionary when it gives none.
---@param texture string The texture when it gives none.
---@return string|integer dict
---@return string|integer texture
local function toIcon(icon, dict, texture)
    icon = type(icon) == "table" and icon or {}
    return icon.dict or icon.dictionary or icon[1] or dict, icon.texture or icon[2] or texture
end

--- Packs the data struct of a toast or a rank-up toast: its time, sound and
--- prompt.
---@param options table The post's options.
---@param lineText string? The interaction text line when the toast has no prompt.
---@return table data The data struct, a DataView.
local function packToastData(options, lineText)
    return packData({
        durationMs = options.durationMs,
        sound = withSound(options.sound, TOAST_SOUND),
        immediate = options.immediate,
        app = options.app,
        entry = options.entry,
        interactionText = options.interactionText,
        lineText = lineText,
        channel = options.channel,
        datastore = options.datastore,
        hash = options.hash,
        int = options.int,
        dataSlots = options.dataSlots,
    }, DEFAULT_DURATION_MS)
end

--- Shows a toast at the top left: an icon, a title and a text under it. Its
--- options pick which of the game's toast kinds it posts as.
---
--- The category option (0 to 7, default 0; highPriority gives 1) is the feed
--- message category. Observed in game: 1 draws over the menus, and 3 is
--- dropped while the HUD is hidden.
---@param options table title, text, icon, background, app, entry, collection,
--- appLink, tip, immediate, category and more; see the Feed Messages guide.
---@return integer id The feed message's id, for Feed.Remove.
function Feed.PostToast(options)
    local dualLayer = type(options.background) == "table"
    -- The dual-layer toast's only enter animation always scrolls to the
    -- interaction text, so without a prompt that line repeats the text
    local data = packToastData(options, dualLayer and (options.interactionText or options.text) or nil)
    local icon = type(options.icon) == "table" and options.icon or {}
    local dict, texture = toIcon(icon, "menu_textures", "menu_icon_alert")
    local category = toCategory(options)

    if dualLayer then
        local background = options.background
        local backgroundDict, backgroundTexture = toIcon(background, "", "")
        local display = packWith({
            category,
            toVarString(options.title),
            toVarString(options.text),
            0,
            Util.ToHash(dict),
            Util.ToHash(texture),
            Util.ToHash(backgroundDict),
            Util.ToHash(backgroundTexture),
            Util.ToHash(background.color or background[3] or "COLOR_WHITE"),
            1,
        }, options.displaySlots, 10)

        local flags = toFlags(options.flags, 2)

        return UiFeed.PostDualLayerToast(data, display, flags[1], flags[2])
    end

    local display = packWith({
        category,
        toVarString(options.title),
        toVarString(options.text),
        0,
        Util.ToHash(dict),
        Util.ToHash(texture),
        Util.ToHash(icon.color or icon[3] or "COLOR_WHITE"),
        1,
    }, options.displaySlots, 8)

    if options.collection ~= nil then
        local flags = toFlags(options.flags, 2)
        local collectorData = packToastData(setmetatable({
            app = options.app or "COLLECTORS",
            entry = options.entry or "COLLECTORS_BAG_DETAILS",
        }, { __index = options }))

        return UiFeed.PostCollectorToast(collectorData, display, flags[1], flags[2], options.collection)
    end

    if options.appLink then
        local flags = toFlags(options.flags, 2)
        local last = options.flags ~= nil and options.flags[3] == true

        return UiFeed.PostCompendiumToast(data, display, flags[1], flags[2], last)
    end

    if options.tip then
        local flags = toFlags(options.flags, 2)

        return UiFeed.PostTipToast(data, display, flags[1], flags[2])
    end

    local flags = toFlags(options.flags, 2)

    return UiFeed.PostToast(data, display, flags[1], flags[2])
end

--- Shows a rank-up toast at the top left: the rank on the icon, a title and a
--- text. Its prompt works as a toast's, and category is as there.
---@param options table title, text, rank, icon and Feed.PostToast's prompt keys;
--- see the Feed Messages guide.
---@return integer id The feed message's id, for Feed.Remove.
function Feed.PostRankUp(options)
    local data = packToastData(options)
    local icon = type(options.icon) == "table" and options.icon or {}
    local dict, texture = toIcon(icon, "TOASTS_MP_GENERIC", "MP_RANK_TOAST")
    local display = packWith({
        toCategory(options),
        toVarString(options.title),
        toVarString(options.text),
        toVarString(options.rank),
        Util.ToHash(dict),
        Util.ToHash(texture),
        Util.ToHash(icon.color or icon[3] or "COLOR_WHITE"),
        1,
    }, options.displaySlots, 8)

    local flags = toFlags(options.flags, 2)

    return UiFeed.PostRankupToast(data, display, flags[1], flags[2])
end

--- Shows a transaction at the right: an icon with a line beside it, as the
--- game posts an item gained or lost, a payment or a reward.
---@param options table text, icon, negative, color, quality, durationMs, sound;
--- see the Feed Messages guide.
---@return integer id The feed message's id, for Feed.Remove.
function Feed.PostTransaction(options)
    local data = packData({
        durationMs = options.durationMs,
        sound = withSound(options.sound, TRANSACTION_SOUND),
        dataSlots = options.dataSlots,
    }, DEFAULT_TRANSACTION_MS)

    local dict, texture = toIcon(options.icon, "itemtype_textures", "itemtype_cash")
    local display = packWith({
        0,
        toVarString(options.text),
        toVarString(dict),
        Util.ToHash(texture),
        options.negative and 1 or 0,
        Util.ToHash(options.color or "COLOR_PURE_WHITE"),
        math.floor(options.quality or 0),
    }, options.displaySlots, 7)

    local flags = toFlags(options.flags, 1)

    return UiFeed.PostTransaction(data, display, flags[1])
end

--- Shows a shard in the middle of the screen: a heading with up to two lines
--- under it.
---@param options table title, subtitle, text, durationMs and sound.
---@return integer id The feed message's id, for Feed.Remove.
function Feed.PostShard(options)
    local data = packData(options, FEED_DURATION)
    local hasSubtitle = options.subtitle ~= nil and options.subtitle ~= ""
    local hasText = options.text ~= nil and options.text ~= ""

    -- The line under the heading takes the text when there is only one
    local subtitle = options.subtitle
    local text = options.text
    if hasText and not hasSubtitle then
        subtitle = text
        text = nil
    end

    local display = packWith({
        0,
        toVarString(options.title),
        toVarString(subtitle),
        toVarString(text),
    }, options.displaySlots, 7)
    if hasSubtitle and hasText then
        local flags = toFlags(options.flags, 3)

        return UiFeed.PostThreeTextShard(data, display, flags[1], flags[2], flags[3])
    end

    if hasSubtitle or hasText then
        local flags = toFlags(options.flags, 2)

        return UiFeed.PostTwoTextShard(data, display, flags[1], flags[2])
    end

    local flags = toFlags(options.flags, 1)

    return UiFeed.PostOneTextShard(data, display, flags[1])
end

--- Shows a game update in the middle of the screen, such as who took the lead.
--- Only the central info scene's feed (scoretimer_preloader_flow, shown by
--- native-hud) takes it; without that scene the id is 0.
---@param options table text, color (COLOR_PURE_WHITE by default), durationMs
--- and sound.
---@return integer id The feed message's id, for Feed.Remove.
function Feed.PostGameUpdate(options)
    local data = packData(options, FEED_DURATION)
    local display = packWith({
        0,
        toVarString(options.text),
        Util.ToHash(options.color or "COLOR_PURE_WHITE"),
    }, options.displaySlots, 3)
    local flags = toFlags(options.flags, 1)

    return UiFeed.PostGameUpdateShard(data, display, flags[1])
end

--- Shows a mission's name.
---@param options table text, durationMs and sound.
---@return integer id The feed message's id, for Feed.Remove.
function Feed.PostMissionName(options)
    local data = packData(options, FEED_DURATION)
    local display = packWith({ 0, toVarString(options.text) }, options.displaySlots, 3)
    local flags = toFlags(options.flags, 1)

    return UiFeed.PostMissionName(data, display, flags[1])
end

--- Shows a short message by the reticle, such as points gained or a time
--- penalty.
---@param options table text, special (true for a background), durationMs, sound.
---@return integer id The feed message's id, for Feed.Remove.
function Feed.PostReticleMessage(options)
    local data = packData(options, FEED_DURATION)
    local display = packWith({
        0,
        toVarString(options.text),
        options.special and 1 or 0,
    }, options.displaySlots, 3)
    local flags = toFlags(options.flags, 1)

    return UiFeed.PostReticleMessage(data, display, flags[1])
end

--- Shows who is talking on voice chat: a speaker icon and a name. The game
--- takes it only while the voice chat setting is on; otherwise the id is 0.
---@param options table text (the name), color, durationMs and sound.
---@return integer id The feed message's id, for Feed.Remove.
function Feed.PostVoiceChat(options)
    local data = packData(options, FEED_DURATION)
    local display = packWith({
        0,
        toVarString(options.text),
        Util.ToHash(options.color or "COLOR_PURE_WHITE"),
    }, options.displaySlots, 3)
    local flags = toFlags(options.flags, 1)
    return UiFeed.PostVoiceChatFeed(data, display, flags[1])
end

--- Packs the structs of a one-line notice or ticker: 7 data slots with the
--- duration first, 3 display slots with the text second. Smaller structs crash
--- the game.
---@param text any A string, a number or a game text.
---@param durationMs integer How long it shows.
---@return table data The data struct, a DataView.
---@return table display The display struct, a DataView.
local function packLine(text, durationMs)
    local data = packSlots({ math.floor(durationMs) }, 7)
    local display = packSlots({ 0, Text.CreateVarString(text) }, 3)
    return data, display
end

--- Shows a short notice at the top left.
---@param text any A string, a number or a game text.
---@param durationMs integer? How long it shows.
---@return integer id The notice's id, for Feed.Remove and Feed.FindHelp.
function Feed.PostHelp(text, durationMs)
    local data, display = packLine(text, durationMs or DEFAULT_DURATION_MS)
    local id = UiFeed.PostHelpText(data, display, true)
    if id and id ~= 0 then
        State.notices[Text.ToString(text)] = id
    end

    return id
end

--- Shows a ticker at the middle right. Only -1 keeps it up; any other duration
--- shows for about 3 s.
---@param text any A string, a number or a game text.
---@param durationMs integer? How long it shows.
---@return integer id The ticker's id, for Feed.Remove (0 when the game refused
--- it).
function Feed.PostTicker(text, durationMs)
    local data, display = packLine(text, durationMs or DEFAULT_TICKER_MS)
    return UiFeed.PostTicker(data, display, true) or 0
end

--- Takes a feed message off the screen when it still shows or waits to.
---@param id integer? The feed message's id, as a Feed.Post function gives it.
function Feed.Remove(id)
    if not id or id == 0 then return end
    if UiFeed.GetMessageState(id) > LAST_SHOWN then return end

    UiFeed.ClearMessage(id, false)
    Util.Trace("A feed message was taken off the screen:", { { "Id", id } })
end

-- ===================================================================
-- Channels & Messages
-- ===================================================================

--- Gets a feed channel's number from its NativeLib.Enums.FeedChannels name or
--- its number. Names match with or without a trailing S; others warn and give 0.
---@param channel string|integer The channel.
---@return integer channel
local function toChannel(channel)
    if type(channel) ~= "string" then return channel end

    local channels = NativeLib.Enums.FeedChannels
    local name = channel:upper()
    local number = rawget(channels, name) or rawget(channels, name .. "S")
    if not number and name:sub(-1) == "S" then
        number = rawget(channels, name:sub(1, -2))
    end

    if not number then
        Util.Warn("No feed channel has this name:", { { "Channel", channel } })
        return 0
    end

    return number
end

--- Gets a feed message's state: 0 initializing, 1 in the queue, 2 waiting to show,
--- 3 entering, 4 showing, 5 exiting, 6 complete.
---@param id integer The feed message's id.
---@return integer state
function Feed.GetMessageState(id)
    return UiFeed.GetMessageState(id)
end

--- Gets the id of the message a feed channel shows now, or 0.
---@param channel string|integer The channel, by its name in
--- NativeLib.Enums.FeedChannels or its number.
---@return integer id
function Feed.GetCurrentMessage(channel)
    return UiFeed.GetCurrentMessage(toChannel(channel))
end

--- Takes every message of a feed channel off the screen and out of its queue.
---@param channel string|integer The channel, by its name in
--- NativeLib.Enums.FeedChannels or its number.
---@param flags boolean[]? The native's last two arguments; { true, false } by
--- default.
function Feed.ClearChannel(channel, flags)
    local first = not (flags and flags[1] == false)
    local second = flags ~= nil and flags[2] == true
    UiFeed.ClearChannel(toChannel(channel), first, second)
end

--- Takes every feed message of every channel off the screen.
function Feed.ClearAll()
    UiFeed.ClearAllChannels()
end

--- Checks whether a feed channel can likely show a message now (unconfirmed).
---@param channel string|integer The channel, by its name in
--- NativeLib.Enums.FeedChannels or its number.
---@return boolean
function Feed.IsChannelReady(channel)
    return UiFeed.IsChannelReady(toChannel(channel))
end

--- Calls _0x6D85126F6CCF02C9 on a feed channel; what it sets is unknown.
---@param channel string|integer The channel, by its name in
--- NativeLib.Enums.FeedChannels or its number.
---@param value integer The second argument; 7 in the scripts.
---@param flag boolean? The third argument; true in the scripts.
function Feed.SetChannelValue(channel, value, flag)
    UiFeed.SetChannelValue(toChannel(channel), math.floor(value), flag ~= false)
end

--- Finds a help notice that shows or waits to show by its text: one Feed.PostHelp
--- posted, or a game text key.
---@param text any The notice's text, as Feed.PostHelp got it.
---@param flag boolean? The native's last argument; true in the scripts.
---@return integer id The notice's id, for Feed.Remove, or 0 when none shows.
function Feed.FindHelp(text, flag)
    -- A notice we posted that still shows or waits to
    local shownText = Text.ToString(text)
    local posted = State.notices[shownText]
    if posted then
        if UiFeed.GetMessageState(posted) <= LAST_SHOWN then return posted end
        State.notices[shownText] = nil
    end

    local struct = packSlots({ 0, toVarString(text) }, 2)
    return UiFeed.FindHelpText(struct, flag ~= false)
end

--- Finds a feed message by its text with _0x0FD07141AD048AAE. Which feed it
--- searches is unknown.
---@param text any The message's text.
---@param flag boolean? The native's last argument; true in the script.
---@return integer id The message's id, or 0 when none shows.
function Feed.FindMessage(text, flag)
    local struct = packSlots({ 0, toVarString(text) }, 2)
    return UiFeed.FindMessage(struct, flag ~= false)
end

-- ===================================================================
-- Sticky Alerts
-- ===================================================================

--- Checks whether a sticky alert still shows or waits to.
---@param id integer? The alert's id, as Feed.PostAlert gives it.
---@return boolean showing
function Feed.IsAlertShowing(id)
    if not id or id == 0 then return false end
    return Feed.GetAlertState(id) <= LAST_SHOWN
end

--- Gets a sticky alert's state, from 0 (initializing) to 6 (complete).
---@param id integer? The alert's id, as Feed.PostAlert gives it.
---@return integer state The alert's state; 6 when there is no id.
function Feed.GetAlertState(id)
    if not id or id == 0 then return ALERT_COMPLETE end
    return UiStickyFeed.GetMessageState(id)
end

--- Takes a sticky alert off the screen.
---@param id integer? The alert's id, as Feed.PostAlert gives it.
function Feed.RemoveAlert(id)
    if not id or id == 0 then return end

    State.alerts[id] = nil
    if not Feed.IsAlertShowing(id) then return end

    UiStickyFeed.ClearMessage(id)
    Util.Trace("A sticky alert was taken off the screen:", { { "Id", id } })
end

--- Handles an event from a sticky alert's channel. A press takes the alert off
--- and calls onButton (not in its first moments); a clear calls onCleared.
---@param event table The event, as NativeLib.UiEvents reads it.
local function handleAlertEvent(event)
    local id = event.intParam
    local alert = State.alerts[id]
    if not alert then return end

    if event.event == STICKY_FEED_CLEARED then
        State.alerts[id] = nil
        if alert.onCleared then
            alert.onCleared(id)
        end
        return
    end

    if event.event ~= ITEM_SELECTED then return end
    if GetGameTimer() - alert.postedAt <= ALERT_INPUT_DELAY_MS then return end

    local button = ALERT_BUTTON_TYPES[event.hash]
    Feed.RemoveAlert(id)
    if button and alert.onButton then
        alert.onButton(button, id)
    end
end

--- Reads the sticky alerts' channels while one of ours shows.
local function watchAlerts()
    if State.watching then return end

    State.watching = true
    CreateThread(function()
        while next(State.alerts) do
            for _, channel in ipairs(ALERT_CHANNELS) do
                NativeLib.UiEvents.Drain(channel, handleAlertEvent)
            end

            for id in pairs(State.alerts) do
                if not Feed.IsAlertShowing(id) then
                    State.alerts[id] = nil
                end
            end

            Wait(0)
        end

        State.watching = false
    end)
end

--- Packs the data struct of a sticky alert: its sound, then each button's text
--- and whether it is held.
---@param options table sound, buttons and dataSlots.
---@return table data The data struct, a DataView.
local function packAlertData(options)
    local soundSet, soundName = toSound(options.sound)
    local values = { soundSet, soundName, 0 }
    local buttons = options.buttons or { accept = "IB_OK" }
    for _, button in ipairs(ALERT_BUTTONS) do
        local value = buttons[button.name]
        if type(value) == "table" then
            values[button.slot] = Util.ToHash(value.text)
            values[button.slot + 3] = value.held and 1 or 0
        elseif value then
            values[button.slot] = Util.ToHash(value)
        end
    end

    return packWith(values, options.dataSlots, ALERT_SLOTS)
end

--- Shows a sticky alert in the middle of the screen: a title, a text and up to
--- four buttons. It stays until a button or Feed.RemoveAlert takes it off.
---@param options table title, text, style, buttons ({ accept = "IB_OK" } by
--- default), sound, onButton, onCleared; see the Feed Messages guide.
---@return integer id The alert's id, for Feed.RemoveAlert.
function Feed.PostAlert(options)
    local data = packAlertData(options)
    local title = toVarString(options.title)
    local id
    if options.style == "error" then
        local display = packWith({ 0, title, toVarString(options.text) }, options.displaySlots, 4)
        local flags = toFlags(options.flags, 1)

        id = UiStickyFeed.CreateErrorMessage(data, display, flags[1])
    elseif options.style == "death" then
        local display = packWith({ 0, title }, options.displaySlots, 4)
        local flags = toFlags(options.flags, 1)

        id = UiStickyFeed.CreateDeathFailMessage(data, display, flags[1])
    else
        local display = packWith({
            0,
            0,
            title,
            toVarString(options.text),
        }, options.displaySlots, 4)
        local flags = toFlags(options.flags, 1)

        id = UiStickyFeed.CreateWarningMessage(data, display, flags[1])
    end

    if id and id ~= 0 then
        State.alerts[id] = {
            onButton = options.onButton,
            onCleared = options.onCleared,
            postedAt = GetGameTimer(),
        }
        watchAlerts()
    end

    return id
end

--- Changes the title and text of an error or death alert while it shows.
--- Warnings don't change.
---@param id integer The alert's id, as Feed.PostAlert gives it.
---@param options table title and text, as Feed.PostAlert takes them.
function Feed.UpdateAlert(id, options)
    local display = packWith({
        0,
        toVarString(options.title),
        toVarString(options.text),
    }, options.displaySlots, 4)
    local flags = toFlags(options.flags, 1)
    UiStickyFeed.UpdateMessage(id, display, flags[1])
end

--- Checks whether any sticky alert shows, ours or the game's.
---@return boolean
function Feed.IsAlertScreenActive()
    return UiStickyFeed.IsAlertScreenActive()
end

--- Checks whether a sticky feed channel shows a message.
---@param channel string|integer The channel, by its name in
--- NativeLib.Enums.StickyFeedChannels ("WARNING") or its number.
---@return boolean
function Feed.IsStickyChannelActive(channel)
    if type(channel) == "string" then
        channel = NativeLib.Enums.StickyFeedChannels[channel:upper()] or 0
    end

    return UiStickyFeed.IsChannelActive(channel)
end
