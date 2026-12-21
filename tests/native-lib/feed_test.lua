-- Integration tests for native-lib's Feed in a resource, run against the mock
-- of the feed natives: the structs of tickers, notices, shards, updates,
-- transactions, rank ups, toasts and alerts as the game's scripts fill them,
-- alert buttons, and the find, update and channel calls

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

--- Starts the library's suite resources with the feed natives mocked.
---@return table Mock
local function startFeed()
    local Mock = Lib.Start()
    require("mocks.feed").Install(Mock)
    return Mock
end

--- Calls body as native-emotes, with its Feed.
---@param Mock table The mock.
---@param body function Gets Feed and NativeLib.
---@return any ... What body returns.
local function callFeed(Mock, body)
    return Lib.Call(Mock, "native-emotes", function(lib)
        return body(lib.Feed, lib)
    end)
end

--- Posts with a Feed function as native-emotes.
---@param Mock table The mock.
---@param name string The Feed function, such as "PostShard".
---@param ... any Its arguments.
---@return table? post The last post the feed got.
---@return any result What the function returned.
local function post(Mock, name, ...)
    local arguments = table.pack(...)
    local result = callFeed(Mock, function(Feed)
        return Feed[name](table.unpack(arguments, 1, arguments.n))
    end)
    return Mock.feedPosts[#Mock.feedPosts], result
end

--- Gets the unsigned hash of a name.
---@param Mock table The mock.
---@param name string
---@return integer
local function hashOf(Mock, name)
    return Mock.u32(Mock.joaat(name))
end

--- Gets the unsigned hash a slot holds.
---@param value integer
---@return integer
local function u32(value)
    return value & 0xFFFFFFFF
end

TestLibraryFeedTicker = {}

function TestLibraryFeedTicker:setUp()
    self.mock = startFeed()
end

function TestLibraryFeedTicker:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryFeedTicker:test_PostTicker_posts_ticker()
    local ticker = post(self.mock, "PostTicker", "Moved")

    lu.assertEquals(ticker.kind, "ticker")
end

function TestLibraryFeedTicker:test_PostTicker_fills_7_data_slots()
    local ticker = post(self.mock, "PostTicker", "Moved")

    lu.assertEquals(#ticker.data, 7)
end

function TestLibraryFeedTicker:test_PostTicker_fills_3_display_slots()
    local ticker = post(self.mock, "PostTicker", "Moved")

    lu.assertEquals(#ticker.display, 3)
end

function TestLibraryFeedTicker:test_PostTicker_shows_3_seconds_by_default()
    local ticker = post(self.mock, "PostTicker", "Moved")

    lu.assertEquals(ticker.data[1], 3000)
end

function TestLibraryFeedTicker:test_PostTicker_writes_text()
    local ticker = post(self.mock, "PostTicker", "Moved")

    lu.assertEquals(self.mock.varText[ticker.display[2]], "Moved")
end

function TestLibraryFeedTicker:test_PostTicker_takes_duration_given()
    local ticker = callFeed(self.mock, function(Feed, lib)
        Feed.PostTicker(lib.Text.GetGameText("IB_SELECT"), 1500)
        return self.mock.feedPosts[#self.mock.feedPosts]
    end)

    lu.assertEquals(ticker.data[1], 1500)
end

function TestLibraryFeedTicker:test_PostTicker_returns_id()
    local ticker, id = post(self.mock, "PostTicker", "Moved")

    lu.assertEquals(id, ticker.id)
end

TestLibraryFeedHelp = {}

function TestLibraryFeedHelp:setUp()
    self.mock = startFeed()
end

function TestLibraryFeedHelp:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Finds the notice "Tip" as native-emotes.
---@return integer? id
function TestLibraryFeedHelp:FindTip()
    return callFeed(self.mock, function(Feed)
        return Feed.FindHelp("Tip")
    end)
end

function TestLibraryFeedHelp:test_PostHelp_returns_notice_id()
    local notice, id = post(self.mock, "PostHelp", "Tip")

    lu.assertEquals(id, notice.id)
end

function TestLibraryFeedHelp:test_PostHelp_posts_help_text()
    local notice = post(self.mock, "PostHelp", "Tip")

    lu.assertEquals(notice.kind, "help")
end

function TestLibraryFeedHelp:test_PostHelp_fills_7_data_slots()
    local notice = post(self.mock, "PostHelp", "Tip")

    lu.assertEquals(#notice.data, 7)
end

function TestLibraryFeedHelp:test_PostHelp_shows_5_seconds_by_default()
    local notice = post(self.mock, "PostHelp", "Tip")

    lu.assertEquals(notice.data[1], 5000)
end

function TestLibraryFeedHelp:test_FindHelp_finds_notice_posted_by_text()
    local _, id = post(self.mock, "PostHelp", "Tip")

    lu.assertEquals(self:FindTip(), id)
end

function TestLibraryFeedHelp:test_FindHelp_skips_notice_that_went()
    local _, id = post(self.mock, "PostHelp", "Tip")
    self.mock.globals.UiFeedGetMessageState = function()
        return 6
    end

    lu.assertNotEquals(self:FindTip(), id)
end

TestLibraryFeedShards = {}

function TestLibraryFeedShards:setUp()
    self.mock = startFeed()
end

function TestLibraryFeedShards:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryFeedShards:test_PostShard_posts_one_text_shard_when_heading_is_alone()
    local shard = post(self.mock, "PostShard", { title = "Event" })

    lu.assertEquals(shard.kind, "oneShard")
end

function TestLibraryFeedShards:test_PostShard_fills_13_data_slots()
    local shard = post(self.mock, "PostShard", { title = "Event" })

    lu.assertEquals(#shard.data, 13)
end

function TestLibraryFeedShards:test_PostShard_takes_feed_duration_by_default()
    local shard = post(self.mock, "PostShard", { title = "Event" })

    lu.assertEquals(shard.data[1], -2)
end

function TestLibraryFeedShards:test_PostShard_posts_two_text_shard_when_subtitle_is_given()
    local shard = post(self.mock, "PostShard", { title = "Event", subtitle = "Over" })

    lu.assertEquals(shard.kind, "twoShard")
end

function TestLibraryFeedShards:test_PostShard_posts_two_text_shard_when_text_is_given()
    local shard = post(self.mock, "PostShard", { title = "Event", text = "Only text" })

    lu.assertEquals(shard.kind, "twoShard")
end

function TestLibraryFeedShards:test_PostShard_writes_lone_text_under_heading()
    local shard = post(self.mock, "PostShard", { title = "Event", text = "Only text" })

    lu.assertEquals(self.mock.varText[shard.display[3]], "Only text")
end

function TestLibraryFeedShards:test_PostShard_posts_three_text_shard_when_two_lines_are_given()
    local shard = post(self.mock, "PostShard", {
        title = "Event",
        subtitle = "Over",
        text = "Winner",
    })

    lu.assertEquals(shard.kind, "threeShard")
end

function TestLibraryFeedShards:test_PostShard_fills_7_display_slots_for_three_texts()
    local shard = post(self.mock, "PostShard", {
        title = "Event",
        subtitle = "Over",
        text = "Winner",
    })

    lu.assertEquals(#shard.display, 7)
end

function TestLibraryFeedShards:test_PostShard_writes_third_line()
    local shard = post(self.mock, "PostShard", {
        title = "Event",
        subtitle = "Over",
        text = "Winner",
    })

    lu.assertEquals(self.mock.varText[shard.display[4]], "Winner")
end

function TestLibraryFeedShards:test_PostShard_passes_flags_true_when_left_out_and_false_given()
    local shard = post(self.mock, "PostShard", {
        title = "Event",
        subtitle = "Over",
        text = "Winner",
        flags = { true, false },
    })

    lu.assertEquals({ shard.arguments[3], shard.arguments[4] }, { true, false })
end

function TestLibraryFeedShards:test_PostShard_passes_three_flags_and_result_type()
    local shard = post(self.mock, "PostShard", {
        title = "Event",
        subtitle = "Over",
        text = "Winner",
    })

    lu.assertEquals(shard.arguments.n, 6)
end

TestLibraryFeedUpdates = {}

function TestLibraryFeedUpdates:setUp()
    self.mock = startFeed()
end

function TestLibraryFeedUpdates:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryFeedUpdates:test_PostGameUpdate_writes_color()
    local update = post(self.mock, "PostGameUpdate", { text = "Lead", color = "COLOR_RED" })

    lu.assertEquals(u32(update.display[3]), hashOf(self.mock, "COLOR_RED"))
end

function TestLibraryFeedUpdates:test_PostMissionName_takes_duration_given()
    local update = post(self.mock, "PostMissionName", { text = "Mission", durationMs = 3000 })

    lu.assertEquals(update.data[1], 3000)
end

function TestLibraryFeedUpdates:test_PostReticleMessage_marks_special_message()
    local update = post(self.mock, "PostReticleMessage", { text = "+5", special = true })

    lu.assertEquals(update.display[3], 1)
end

function TestLibraryFeedUpdates:test_PostVoiceChat_writes_name()
    local update = post(self.mock, "PostVoiceChat", { text = "Arthur", color = "COLOR_BLUE" })

    lu.assertEquals(self.mock.varText[update.display[2]], "Arthur")
end

function TestLibraryFeedUpdates:test_PostVoiceChat_writes_name_color()
    local update = post(self.mock, "PostVoiceChat", { text = "Arthur", color = "COLOR_BLUE" })

    lu.assertEquals(u32(update.display[3]), hashOf(self.mock, "COLOR_BLUE"))
end

TestLibraryFeedTransaction = {}

function TestLibraryFeedTransaction:setUp()
    self.mock = startFeed()
    self.transaction = post(self.mock, "PostTransaction", {
        text = "Bear",
        icon = { dict = "satchel_textures", texture = "animal_bear_black" },
        negative = true,
        quality = 3,
    })
end

function TestLibraryFeedTransaction:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryFeedTransaction:test_PostTransaction_shows_450_ms_as_game_does()
    lu.assertEquals(self.transaction.data[1], 450)
end

function TestLibraryFeedTransaction:test_PostTransaction_writes_dictionary_as_string()
    lu.assertEquals(self.mock.varText[self.transaction.display[3]], "satchel_textures")
end

function TestLibraryFeedTransaction:test_PostTransaction_writes_texture_as_hash()
    lu.assertEquals(u32(self.transaction.display[4]), hashOf(self.mock, "animal_bear_black"))
end

function TestLibraryFeedTransaction:test_PostTransaction_marks_negative()
    lu.assertEquals(self.transaction.display[5], 1)
end

function TestLibraryFeedTransaction:test_PostTransaction_writes_quality_stars()
    lu.assertEquals(self.transaction.display[7], 3)
end

TestLibraryFeedRankUp = {}

function TestLibraryFeedRankUp:setUp()
    self.mock = startFeed()
    self.rankUp = post(self.mock, "PostRankUp", {
        title = "Rank Up",
        text = "Level 5",
        rank = 5,
        icon = { color = "COLOR_GOLD" },
        dataSlots = { [4] = 1 },
    })
end

function TestLibraryFeedRankUp:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryFeedRankUp:test_PostRankUp_writes_rank_badge_as_text()
    lu.assertEquals(self.mock.varText[self.rankUp.display[4]], "5")
end

function TestLibraryFeedRankUp:test_PostRankUp_uses_generic_icon_by_default()
    lu.assertEquals(u32(self.rankUp.display[5]), hashOf(self.mock, "TOASTS_MP_GENERIC"))
end

function TestLibraryFeedRankUp:test_PostRankUp_writes_icon_color()
    lu.assertEquals(u32(self.rankUp.display[7]), hashOf(self.mock, "COLOR_GOLD"))
end

function TestLibraryFeedRankUp:test_PostRankUp_sets_data_slot_by_number()
    lu.assertEquals(self.rankUp.data[4], 1)
end

TestLibraryFeedToasts = {}

function TestLibraryFeedToasts:setUp()
    self.mock = startFeed()
end

function TestLibraryFeedToasts:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Posts the plain toast with every key of its own.
---@return table toast
function TestLibraryFeedToasts:PostPlain()
    return post(self.mock, "PostToast", {
        title = "Plain",
        text = "Toast",
        immediate = true,
        highPriority = true,
        channel = "PLAYER_MENU",
        datastore = 7,
    })
end

function TestLibraryFeedToasts:test_PostToast_shows_immediate_toast_at_once()
    lu.assertEquals(self:PostPlain().data[4], 1)
end

function TestLibraryFeedToasts:test_PostToast_marks_high_priority()
    lu.assertEquals(self:PostPlain().display[1], 1)
end

function TestLibraryFeedToasts:test_PostToast_writes_the_category_option()
    local toast = post(self.mock, "PostToast", { title = "T", text = "X", category = 3 })

    lu.assertEquals(toast.display[1], 3)
end

function TestLibraryFeedToasts:test_PostToast_category_wins_over_highPriority()
    local toast = post(self.mock, "PostToast", {
        title = "T",
        text = "X",
        category = 0,
        highPriority = true,
    })

    lu.assertEquals(toast.display[1], 0)
end

function TestLibraryFeedToasts:test_PostToast_category_defaults_to_zero()
    lu.assertEquals(post(self.mock, "PostToast", { title = "T", text = "X" }).display[1], 0)
end

function TestLibraryFeedToasts:test_PostToast_rejects_a_category_outside_0_to_7()
    for _, category in ipairs({ 8, -1, 1.5, "1" }) do
        local ok, message = callFeed(self.mock, function(Feed)
            return pcall(Feed.PostToast, { title = "T", text = "X", category = category })
        end)

        lu.assertFalse(ok)
        lu.assertStrContains(message, "category must be a whole number from 0 to 7")
    end
end

function TestLibraryFeedToasts:test_PostRankUp_writes_the_category_option()
    local toast = post(self.mock, "PostRankUp", {
        title = "T",
        text = "X",
        rank = "5",
        category = 2,
    })

    lu.assertEquals(toast.display[1], 2)
end

function TestLibraryFeedToasts:test_PostToast_plays_online_toast_sound_by_default()
    lu.assertEquals(self.mock.varText[self:PostPlain().data[3]], "Toast_On")
end

function TestLibraryFeedToasts:test_PostToast_writes_event_channel()
    lu.assertEquals(u32(self:PostPlain().data[10]), hashOf(self.mock, "PLAYER_MENU"))
end

function TestLibraryFeedToasts:test_PostToast_writes_event_datastore_entry()
    lu.assertEquals(self:PostPlain().data[11], 7)
end

function TestLibraryFeedToasts:test_PostToast_posts_dual_toast_when_background_is_given()
    local toast = post(self.mock, "PostToast", {
        title = "Card",
        background = { dict = "hud_toasts", texture = "bg", color = "COLOR_GOLD" },
    })

    lu.assertEquals(toast.kind, "dualToast")
    lu.assertEquals(#toast.display, 10)
end

function TestLibraryFeedToasts:test_PostToast_dual_toast_repeats_text_as_interaction_text_without_prompt()
    -- Arrange
    local options = {
        title = "Card",
        text = "Over a background",
        background = { dict = "hud_toasts", texture = "bg" },
    }

    -- Act
    local toast = post(self.mock, "PostToast", options)

    -- Assert
    lu.assertEquals(self.mock.varText[toast.data[7]], "Over a background")
end

function TestLibraryFeedToasts:test_PostToast_dual_toast_writes_given_interaction_text_without_prompt()
    -- Arrange
    local options = {
        title = "Card",
        text = "Over a background",
        interactionText = "Upgraded",
        background = { dict = "hud_toasts", texture = "bg" },
    }

    -- Act
    local toast = post(self.mock, "PostToast", options)

    -- Assert
    lu.assertEquals(self.mock.varText[toast.data[7]], "Upgraded")
end

function TestLibraryFeedToasts:test_PostToast_dual_toast_keeps_prompt_text_with_app()
    -- Arrange
    local options = {
        title = "Card",
        text = "Over a background",
        app = "REWARDS",
        interactionText = "Hold for details",
        background = { dict = "hud_toasts", texture = "bg" },
    }

    -- Act
    local toast = post(self.mock, "PostToast", options)

    -- Assert
    lu.assertEquals(self.mock.varText[toast.data[7]], "Hold for details")
end

function TestLibraryFeedToasts:test_PostToast_plain_toast_leaves_interaction_text_empty_without_prompt()
    -- Arrange
    local options = { title = "Plain", text = "Toast" }

    -- Act
    local toast = post(self.mock, "PostToast", options)

    -- Assert
    lu.assertEquals(toast.data[7], 0)
end

function TestLibraryFeedToasts:test_PostToast_writes_background_color()
    local toast = post(self.mock, "PostToast", {
        title = "Card",
        background = { dict = "hud_toasts", texture = "bg", color = "COLOR_GOLD" },
    })

    lu.assertEquals(u32(toast.display[9]), hashOf(self.mock, "COLOR_GOLD"))
end

function TestLibraryFeedToasts:test_PostToast_passes_collection_after_flags()
    local toast = post(self.mock, "PostToast", { title = "Bag", collection = "COLLECTORS" })

    lu.assertEquals(toast.kind, "collectorToast")
    lu.assertEquals(u32(toast.arguments[5]), hashOf(self.mock, "COLLECTORS"))
end

function TestLibraryFeedToasts:test_PostToast_links_collection_app_by_default()
    local toast = post(self.mock, "PostToast", { title = "Bag", collection = "COLLECTORS" })

    lu.assertEquals(u32(toast.data[5]), hashOf(self.mock, "COLLECTORS"))
end

function TestLibraryFeedToasts:test_PostToast_passes_false_last_when_app_is_linked()
    local toast = post(self.mock, "PostToast", {
        title = "Animal",
        app = "NATURALIST",
        appLink = true,
    })

    lu.assertEquals(toast.kind, "naturalistToast")
    lu.assertEquals(toast.arguments[5], false)
end

function TestLibraryFeedToasts:test_PostToast_writes_linked_app()
    local toast = post(self.mock, "PostToast", {
        title = "Animal",
        app = "NATURALIST",
        appLink = true,
    })

    lu.assertEquals(u32(toast.data[5]), hashOf(self.mock, "NATURALIST"))
end

function TestLibraryFeedToasts:test_PostToast_posts_tip_with_own_native()
    local toast = post(self.mock, "PostToast", { title = "Tip", tip = true })

    lu.assertEquals(toast.kind, "tipToast")
end

TestLibraryFeedAlerts = {}

function TestLibraryFeedAlerts:setUp()
    self.mock = startFeed()
    self.pressed = {}
    self.warning, self.alertId = post(self.mock, "PostAlert", {
        title = "Warning",
        text = "Sure?",
        buttons = { accept = "IB_YES", back = { text = "IB_NO", held = true } },
        onButton = function(button, id)
            self.pressed[#self.pressed + 1] = { button, id }
        end,
    })
end

function TestLibraryFeedAlerts:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Presses the alert's back button, then runs frames.
function TestLibraryFeedAlerts:PressBack()
    self.mock.PostUiEvent("WARNING_FEED", {
        event = "ITEM_SELECTED",
        intParam = self.alertId,
        hash = "UI_STICKY_FEED_BUTTON_TYPE_BACK",
    })
    self.mock.ticks(3)
end

function TestLibraryFeedAlerts:test_PostAlert_fills_19_data_slots()
    lu.assertEquals(#self.warning.data, 19)
end

function TestLibraryFeedAlerts:test_PostAlert_writes_accept_button_text()
    lu.assertEquals(u32(self.warning.data[4]), hashOf(self.mock, "IB_YES"))
end

function TestLibraryFeedAlerts:test_PostAlert_writes_back_button_text()
    lu.assertEquals(u32(self.warning.data[8]), hashOf(self.mock, "IB_NO"))
end

function TestLibraryFeedAlerts:test_PostAlert_marks_held_button()
    lu.assertEquals(self.warning.data[11], 1)
end

function TestLibraryFeedAlerts:test_PostAlert_writes_warning_title_in_third_slot()
    lu.assertEquals(self.mock.varText[self.warning.display[3]], "Warning")
end

function TestLibraryFeedAlerts:test_PostAlert_writes_error_title_in_second_slot()
    local alert = post(self.mock, "PostAlert", {
        style = "error",
        title = "Alert",
        text = "Failed",
    })

    lu.assertEquals(alert.kind, "error")
    lu.assertEquals(self.mock.varText[alert.display[2]], "Alert")
end

function TestLibraryFeedAlerts:test_PostAlert_writes_death_alert_sound()
    local alert = post(self.mock, "PostAlert", {
        style = "death",
        title = "Dead",
        sound = { name = "TITLE_SCREEN_ENTER", soundSet = "DEATH_FAIL_RESPAWN_SOUNDS" },
    })

    lu.assertEquals(alert.kind, "death")
    lu.assertEquals(self.mock.varText[alert.data[1]], "DEATH_FAIL_RESPAWN_SOUNDS")
end

function TestLibraryFeedAlerts:test_ignores_press_in_first_250_ms()
    self:PressBack()

    lu.assertEquals(self.pressed, {})
end

function TestLibraryFeedAlerts:test_runs_onButton_with_button_and_alert_id()
    self.mock.ticks(23)

    self:PressBack()

    lu.assertEquals(self.pressed, { { "back", self.alertId } })
end

function TestLibraryFeedAlerts:test_takes_alert_off_when_button_is_pressed()
    self.mock.ticks(23)

    self:PressBack()

    lu.assertEquals(self.mock.clearedStickyMessages[#self.mock.clearedStickyMessages], self.alertId)
end

function TestLibraryFeedAlerts:test_GetAlertState_gives_state_of_showing_alert()
    local state = callFeed(self.mock, function(Feed)
        return Feed.GetAlertState(self.alertId)
    end)

    lu.assertEquals(state, 4)
end

function TestLibraryFeedAlerts:test_GetAlertState_gives_6_once_alert_is_taken_off()
    local state = callFeed(self.mock, function(Feed)
        Feed.RemoveAlert(self.alertId)
        return Feed.GetAlertState(self.alertId)
    end)

    lu.assertEquals(state, 6)
end

function TestLibraryFeedAlerts:test_GetAlertState_gives_6_without_id()
    local state = callFeed(self.mock, function(Feed)
        return Feed.GetAlertState(nil)
    end)

    lu.assertEquals(state, 6)
end

function TestLibraryFeedAlerts:test_UpdateAlert_updates_by_id()
    callFeed(self.mock, function(Feed)
        Feed.UpdateAlert(self.alertId, { title = "Alert", text = "5" })
    end)

    lu.assertEquals(self.mock.feedCalls.updateAlert[1], self.alertId)
end

function TestLibraryFeedAlerts:test_UpdateAlert_writes_new_text()
    callFeed(self.mock, function(Feed)
        Feed.UpdateAlert(self.alertId, { title = "Alert", text = "5" })
    end)

    local display = self.mock.DataView.Wrap(self.mock.feedCalls.updateAlert[2]):GetInt64(2 * 8)
    lu.assertEquals(self.mock.varText[display], "5")
end

TestLibraryFeedCalls = {}

function TestLibraryFeedCalls:setUp()
    self.mock = startFeed()
end

function TestLibraryFeedCalls:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls a Feed function as native-emotes.
---@param name string The Feed function.
---@param ... any Its arguments.
function TestLibraryFeedCalls:Call(name, ...)
    local arguments = table.pack(...)
    callFeed(self.mock, function(Feed)
        Feed[name](table.unpack(arguments, 1, arguments.n))
    end)
end

function TestLibraryFeedCalls:test_FindHelp_passes_text_in_slot_2()
    self:Call("FindHelp", "Open the wheel")

    local slot = self.mock.DataView.Wrap(self.mock.feedCalls.findHelp[1]):GetInt64(8)
    lu.assertEquals(self.mock.varText[slot], "Open the wheel")
end

function TestLibraryFeedCalls:test_FindHelp_passes_true_flag_by_default()
    self:Call("FindHelp", "Open the wheel")

    lu.assertTrue(self.mock.feedCalls.findHelp[2])
end

function TestLibraryFeedCalls:test_FindMessage_passes_flag_given()
    self:Call("FindMessage", "Run", false)

    lu.assertFalse(self.mock.feedCalls.findMessage[2])
end

function TestLibraryFeedCalls:test_ClearChannel_clears_channel_by_name()
    self:Call("ClearChannel", "shards")

    lu.assertEquals(self.mock.clearedFeedChannels[1], { 11, true, false })
end

function TestLibraryFeedCalls:test_ClearChannel_passes_flags_given()
    self:Call("ClearChannel", 3, { true, true })

    lu.assertEquals(self.mock.clearedFeedChannels[1][3], true)
end

function TestLibraryFeedCalls:test_ClearChannel_finds_toast_channel_by_plural()
    self:Call("ClearChannel", "toasts")

    lu.assertEquals(self.mock.clearedFeedChannels[1][1], 6)
end

function TestLibraryFeedCalls:test_ClearChannel_finds_shards_channel_by_singular()
    self:Call("ClearChannel", "shard")

    lu.assertEquals(self.mock.clearedFeedChannels[1][1], 11)
end

function TestLibraryFeedCalls:test_ClearChannel_clears_0_when_name_is_unknown()
    self:Call("ClearChannel", "no_such_channel")

    lu.assertEquals(self.mock.clearedFeedChannels[1][1], 0)
end

function TestLibraryFeedCalls:test_ClearChannel_warns_when_name_is_unknown()
    self:Call("ClearChannel", "no_such_channel")

    lu.assertEquals(Lib.CountLog(self.mock, "No feed channel has this name"), 1)
end

function TestLibraryFeedCalls:test_ClearAll_clears_every_channel()
    self:Call("ClearAll")

    lu.assertNotNil(self.mock.feedCalls.clearAll)
end

function TestLibraryFeedCalls:test_IsChannelReady_checks_channel_by_name()
    self:Call("IsChannelReady", "SHARDS")

    lu.assertEquals(self.mock.feedCalls.isChannelReady[1], 11)
end

function TestLibraryFeedCalls:test_SetChannelValue_sets_channel_by_name()
    self:Call("SetChannelValue", "reticle_message", 7)

    lu.assertEquals({
        self.mock.feedCalls.setChannelValue[1],
        self.mock.feedCalls.setChannelValue[2],
    }, { 10, 7 })
end

function TestLibraryFeedCalls:test_IsStickyChannelActive_checks_sticky_channel_by_name()
    self:Call("IsStickyChannelActive", "warning")

    lu.assertEquals(self.mock.feedCalls.isStickyChannelActive[1], 2)
end

os.exit(lu.LuaUnit.run())
