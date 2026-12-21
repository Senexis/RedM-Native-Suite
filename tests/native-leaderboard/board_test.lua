-- Integration tests for native-leaderboard, run against the mock with two
-- consumer resources: the board's fields, the list and its rebuilds, merging,
-- both screens, the results' actions, the mini leaderboard, the hold key and
-- ownership

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-leaderboard"
local API <const> = "resources/native-leaderboard/client/api.lua"
local ROOT <const> = "PostMatchAndLeaderboard"
local CHANNEL <const> = "generic_postmatch_ui_events"

-- The game's prompt texts the results show
local TEXTS <const> = {
    IB_PROCEED = "Proceed",
    IB_CANCEL = "Cancel",
    IB_AGREE = "Agree",
    UIC_EF_LDB = "Leaderboard",
}

--- Starts native-lib, native-leaderboard and the consumers "board-first" and
--- "board-second", both in debug mode.
---@return table Mock
local function startLeaderboard()
    local Mock = Fixture.NewMock()
    for key, text in pairs(TEXTS) do
        Mock.globals.AddTextEntry(key, text)
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("board-first", { "resources/native-lib/client/init.lua", API })
    Mock.start("board-second", { API })
    for _, resource in ipairs({ "board-first", "board-second" }) do
        Fixture.CallApi(Mock, resource, "NativeLeaderboard", function(api)
            api.SetDebug(true)
        end)
    end

    return Mock
end

--- Calls body as a consumer, with its NativeLeaderboard.
---@param Mock table The mock.
---@param resource string "board-first" or "board-second".
---@param body function Gets NativeLeaderboard.
---@return any ... What body returns.
local function callBoard(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeLeaderboard", body)
end

--- Calls body as a consumer in a thread, as Open must run, and lets it finish.
---@param Mock table The mock.
---@param resource string "board-first" or "board-second".
---@param body function Gets NativeLeaderboard.
local function callInThread(Mock, resource, body)
    local api = Mock.resources[resource].env.NativeLeaderboard
    Mock.spawn(resource, function()
        body(api)
    end)
    Mock.ticks(5)
end

--- Converts to signed 32-bit, as the int color fields hold a color's hash.
---@param value integer
---@return integer
local function i32(value)
    value = value & 0xFFFFFFFF
    if value >= 0x80000000 then
        value = value - 0x100000000
    end

    return value
end

--- Gets the unsigned hash of a name.
---@param Mock table The mock.
---@param name string
---@return integer
local function hash(Mock, name)
    return Mock.u32(Mock.joaat(name))
end

--- Reads a field under PostMatchAndLeaderboard.
---@param Mock table The mock.
---@param path string
---@return any
local function field(Mock, path)
    return Mock.get(ROOT .. "." .. path)
end

--- Lists the templates of the list's entries, in order.
---@param Mock table The mock.
---@return string[]
local function listTemplates(Mock)
    local list = Mock.get(ROOT .. ".LeaderboardList")
    local templates = {}
    for index, item in ipairs(list and list.items or {}) do
        templates[index] = item.template
    end

    return templates
end

--- Gets the container a list entry holds.
---@param Mock table The mock.
---@param index integer From 1.
---@return string? name
local function entryName(Mock, index)
    local list = Mock.get(ROOT .. ".LeaderboardList")
    local item = list and list.items[index]
    local record = item and Mock.databinding.entries[item.entry]
    return record and record.name or nil
end

--- Reads a field of a list entry's container.
---@param Mock table The mock.
---@param index integer The entry, from 1.
---@param name string The field.
---@return any
local function entryField(Mock, index, name)
    return field(Mock, entryName(Mock, index) .. "." .. name)
end

--- Checks whether the mini leaderboard's HUD context is enabled.
---@param Mock table The mock.
---@return boolean
local function isMiniOn(Mock)
    return Mock.hudContexts[hash(Mock, "HUD_CTX_MP_LEADERBOARD_MINI")] == true
end

--- Makes the sample board's keys, adding each action to a list.
---@param actions table The list actions go to.
---@return table definition
local function sampleBoard(actions)
    return {
        title = "Showdown",
        columns = { "Kills", { text = "Deaths", color = "COLOR_RED" }, "Score" },
        rows = {
            { id = "blue", team = "Blue", color = "COLOR_BLUE", stats = { 7, 3, 2100 } },
            {
                id = 1,
                name = "Arthur",
                position = 1,
                stats = { 5, 1, 1500 },
                highlighted = true,
                avatar = { "mp_lobby_textures", "TEMP_PEDSHOT" },
                level = 25,
                blip = { "BLIP_AMBIENT_KING", "COLOR_GOLD" },
                headset = true,
            },
            {
                id = 2,
                name = "John",
                position = 3,
                stats = { 2, 2, 600 },
                dimmed = true,
                crossed = true,
                mark = "cross",
            },
            {
                id = 3,
                name = "Sadie",
                position = 2,
                stats = { 4, 3, 1300 },
                spectating = true,
                level = 9,
            },
        },
        onAction = function(action)
            actions[#actions + 1] = action
            if action == "back" then return false end
        end,
    }
end

--- Makes ten player rows, the eighth highlighted.
---@return table[] rows
local function tenRows()
    local rows = {}
    for index = 1, 10 do
        rows[index] = {
            id = index,
            name = "P" .. index,
            position = index,
            stats = { index * 10, 0, index },
            highlighted = index == 8,
        }
    end

    return rows
end

--- Gives each test a fresh mock with the sample board made by "board-first".
---@param class table The test class.
local function setUpBoard(class)
    class.mock = startLeaderboard()
    class.actions = {}
    class.board = callBoard(class.mock, "board-first", function(api)
        return api.Create(sampleBoard(class.actions))
    end)
end

--- Calls body as "board-first" with the sample board.
---@param class table The test class.
---@param body function Gets the board and NativeLeaderboard.
---@return any ... What body returns.
local function onBoard(class, body)
    return callBoard(class.mock, "board-first", function(api)
        return body(class.board, api)
    end)
end

--- Opens a screen of the sample board.
---@param class table The test class.
---@param screen string? "results", or nil for the standings.
---@return boolean? ok
---@return string? reason
local function openBoard(class, screen)
    local ok, reason
    callInThread(class.mock, "board-first", function()
        ok, reason = class.board:Open(screen)
    end)
    return ok, reason
end

--- Checks whether an action was heard.
---@param actions string[]
---@param action string
---@return boolean
local function heard(actions, action)
    for _, each in ipairs(actions) do
        if each == action then return true end
    end

    return false
end

TestLeaderboardCreate = {}

function TestLeaderboardCreate:setUp()
    setUpBoard(self)
end

function TestLeaderboardCreate:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLeaderboardCreate:test_Create_returns_board()
    lu.assertNotNil(self.board)
end

function TestLeaderboardCreate:test_Create_writes_title_white_by_default()
    lu.assertEquals(field(self.mock, "Title.Heading"), "Showdown")
    lu.assertEquals(field(self.mock, "Title.HeadingColor"), i32(self.mock.joaat("COLOR_WHITE")))
end

function TestLeaderboardCreate:test_Create_writes_columns_in_game_order()
    lu.assertEquals(field(self.mock, "Title.Stat0"), "Kills")
    lu.assertEquals(field(self.mock, "Title.StatRounds"), "Deaths")
    lu.assertEquals(field(self.mock, "Title.Stat1"), "Score")
end

function TestLeaderboardCreate:test_Create_writes_column_color_given()
    lu.assertEquals(field(self.mock, "Title.StatRoundsColor"), i32(self.mock.joaat("COLOR_RED")))
end

function TestLeaderboardCreate:test_Create_leaves_unused_column_empty()
    lu.assertEquals(field(self.mock, "Title.Stat2"), "")
end

function TestLeaderboardCreate:test_Create_lists_team_as_header_and_players_as_items()
    lu.assertEquals(listTemplates(self.mock), {
        "LeaderboardHeader",
        "LeaderboardListItem",
        "LeaderboardListItem",
        "LeaderboardListItem",
    })
end

function TestLeaderboardCreate:test_Create_writes_player_name_place_and_highlight()
    lu.assertEquals(entryField(self.mock, 2, "Gamertag"), "Arthur")
    lu.assertEquals(entryField(self.mock, 2, "Position"), "1")
    lu.assertTrue(entryField(self.mock, 2, "isHighlighted"))
end

function TestLeaderboardCreate:test_Create_writes_stats_in_column_order()
    lu.assertEquals(entryField(self.mock, 2, "Stat0"), "5")
    lu.assertEquals(entryField(self.mock, 2, "StatRounds"), "1")
    lu.assertEquals(entryField(self.mock, 2, "Stat1"), "1500")
end

function TestLeaderboardCreate:test_Create_shows_avatar_in_full()
    lu.assertEquals(entryField(self.mock, 2, "AvatarTexture"), "TEMP_PEDSHOT")
    lu.assertEquals(entryField(self.mock, 2, "AvatarAlpha"), 255)
end

function TestLeaderboardCreate:test_Create_shows_rank_badge_when_row_has_level()
    lu.assertTrue(entryField(self.mock, 2, "ShowRank"))
    lu.assertEquals(entryField(self.mock, 2, "Rank"), "25")
end

function TestLeaderboardCreate:test_Create_shows_blip_with_its_color()
    lu.assertTrue(entryField(self.mock, 2, "ShowBlip"))
    lu.assertEquals(entryField(self.mock, 2, "Blip"), "BLIP_AMBIENT_KING")
    lu.assertEquals(entryField(self.mock, 2, "BlipColor"), i32(self.mock.joaat("COLOR_GOLD")))
end

function TestLeaderboardCreate:test_Create_shows_headset()
    lu.assertTrue(entryField(self.mock, 2, "HeadsetIconVisible"))
end

function TestLeaderboardCreate:test_Create_shows_no_cross_or_mark_by_default()
    lu.assertFalse(entryField(self.mock, 2, "ShowCross"))
    lu.assertFalse(entryField(self.mock, 2, "ShowOverlay"))
end

function TestLeaderboardCreate:test_Create_dims_avatar_when_row_is_dimmed()
    lu.assertEquals(entryField(self.mock, 3, "AvatarAlpha"), 90)
end

function TestLeaderboardCreate:test_Create_shows_red_cross_when_row_is_crossed()
    lu.assertTrue(entryField(self.mock, 3, "ShowCross"))
    lu.assertEquals(entryField(self.mock, 3, "CrossColor"), self.mock.joaat("COLOR_RED"))
end

function TestLeaderboardCreate:test_Create_shows_mark_zero_when_mark_is_cross()
    lu.assertTrue(entryField(self.mock, 3, "ShowOverlay"))
    lu.assertEquals(entryField(self.mock, 3, "SetOverlayImg"), 0)
end

function TestLeaderboardCreate:test_Create_hides_rank_badge_when_row_is_spectating()
    lu.assertTrue(entryField(self.mock, 4, "Spectating"))
    lu.assertFalse(entryField(self.mock, 4, "ShowRank"))
end

function TestLeaderboardCreate:test_Create_writes_team_name_and_totals_in_its_color()
    lu.assertEquals(entryField(self.mock, 1, "Heading"), "Blue")
    lu.assertEquals(entryField(self.mock, 1, "Stat1"), "2100")
    lu.assertEquals(entryField(self.mock, 1, "Stat1Color"), i32(self.mock.joaat("COLOR_BLUE")))
end

function TestLeaderboardCreate:test_SetRow_sets_avatar_alpha_and_hides_rank_badge()
    onBoard(self, function(board)
        board:SetRow(1, { avatarAlpha = 120, rankVisible = false })
    end)

    lu.assertEquals(entryField(self.mock, 2, "AvatarAlpha"), 120)
    lu.assertFalse(entryField(self.mock, 2, "ShowRank"))
end

function TestLeaderboardCreate:test_SetRow_follows_dimmed_and_level_when_keys_are_unset()
    onBoard(self, function(board)
        board:SetRow(1, { avatarAlpha = 120, rankVisible = false })
    end)

    onBoard(self, function(board, api)
        board:SetRow(1, { avatarAlpha = api.unset, rankVisible = api.unset })
    end)

    lu.assertEquals(entryField(self.mock, 2, "AvatarAlpha"), 255)
    lu.assertTrue(entryField(self.mock, 2, "ShowRank"))
end

TestLeaderboardUpdate = {}

function TestLeaderboardUpdate:setUp()
    setUpBoard(self)
    self.clears = 0
    local clear = self.mock.globals.DatabindingClearBindingArray
    self.mock.globals.DatabindingClearBindingArray = function(...)
        self.clears = self.clears + 1
        return clear(...)
    end
end

function TestLeaderboardUpdate:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLeaderboardUpdate:test_SetRow_changes_stat_and_keeps_other_keys()
    onBoard(self, function(board)
        board:SetRow(2, { stats = { 3, 2, 900 } })
    end)

    lu.assertEquals(entryField(self.mock, 3, "Stat1"), "900")
    lu.assertEquals(entryField(self.mock, 3, "Gamertag"), "John")
end

function TestLeaderboardUpdate:test_SetRow_writes_only_changed_stats_without_rebuild()
    local writes = self.mock.writes

    onBoard(self, function(board)
        board:SetRow(2, { stats = { 3, 2, 900 } })
    end)

    lu.assertEquals(self.clears, 0)
    lu.assertTrue(self.mock.writes - writes <= 3)
end

function TestLeaderboardUpdate:test_SetRow_writes_nothing_when_nothing_changes()
    onBoard(self, function(board)
        board:SetRow(2, { stats = { 3, 2, 900 } })
    end)
    local writes = self.mock.writes

    onBoard(self, function(board)
        board:SetRow(2, { stats = { 3, 2, 900 } })
    end)

    lu.assertEquals(self.mock.writes, writes)
end

function TestLeaderboardUpdate:test_SetRow_returns_false_when_row_is_unknown()
    local ok = onBoard(self, function(board)
        return board:SetRow(99, { name = "Nobody" })
    end)

    lu.assertFalse(ok)
end

--- Replaces the sample rows with Sadie then Arthur.
function TestLeaderboardUpdate:ReorderRows()
    onBoard(self, function(board)
        board:SetRows({
            { id = 3, name = "Sadie", position = 1, stats = { 6 } },
            { id = 1, name = "Arthur", position = 2, stats = { 5 } },
        })
    end)
end

function TestLeaderboardUpdate:test_SetRows_rebuilds_list_when_order_changes()
    self:ReorderRows()

    lu.assertEquals(self.clears, 1)
end

function TestLeaderboardUpdate:test_SetRows_pads_list_with_blank_rows()
    self:ReorderRows()

    local templates = listTemplates(self.mock)
    lu.assertEquals(#templates, 4)
    lu.assertEquals(templates[3], "LeaderboardListItemBlank")
end

function TestLeaderboardUpdate:test_SetRows_keeps_container_of_row_that_stays()
    local arthur = entryName(self.mock, 2)

    self:ReorderRows()

    lu.assertEquals(entryName(self.mock, 2), arthur)
end

function TestLeaderboardUpdate:test_SetRows_clears_container_of_row_that_went()
    local john = entryName(self.mock, 3)

    self:ReorderRows()

    lu.assertNil(field(self.mock, john))
end

function TestLeaderboardUpdate:test_SetRow_false_removes_row_and_keeps_padding()
    self:ReorderRows()
    local arthur = entryName(self.mock, 2)

    onBoard(self, function(board)
        board:SetRow(3, false)
    end)

    lu.assertEquals(#listTemplates(self.mock), 4)
    lu.assertEquals(entryName(self.mock, 1), arthur)
end

function TestLeaderboardUpdate:test_Update_changes_title_and_false_clears_columns()
    onBoard(self, function(board)
        board:Update({ title = "Round 2", columns = false })
    end)

    lu.assertEquals(field(self.mock, "Title.Heading"), "Round 2")
    lu.assertEquals(field(self.mock, "Title.Stat0"), "")
end

function TestLeaderboardUpdate:test_Set_sets_part_when_given_key_and_value()
    onBoard(self, function(board)
        board:Set("title", "Round 3")
    end)

    lu.assertEquals(field(self.mock, "Title.Heading"), "Round 3")
end

function TestLeaderboardUpdate:test_Set_sets_parts_when_given_table()
    onBoard(self, function(board)
        board:Set({ title = "Round 4" })
    end)

    lu.assertEquals(field(self.mock, "Title.Heading"), "Round 4")
end

function TestLeaderboardUpdate:test_SetTitle_sets_title()
    onBoard(self, function(board)
        board:SetTitle("Round 5")
    end)

    lu.assertEquals(field(self.mock, "Title.Heading"), "Round 5")
end

function TestLeaderboardUpdate:test_GetTitle_returns_title_set()
    local title = onBoard(self, function(board)
        board:SetTitle("Round 5")
        return board:GetTitle()
    end)

    lu.assertEquals(title, "Round 5")
end

function TestLeaderboardUpdate:test_Get_rows_returns_rows_without_core_slots()
    local rows = onBoard(self, function(board)
        return board:Get("rows")
    end)

    lu.assertEquals(rows[2].name, "Arthur")
    lu.assertNil(rows[2].slot)
end

TestLeaderboardStandings = {}

function TestLeaderboardStandings:setUp()
    setUpBoard(self)
    self.app = self.mock.GetApp("leaderboards")
end

function TestLeaderboardStandings:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLeaderboardStandings:test_Open_returns_true_and_runs_app_at_standings()
    local ok = openBoard(self)

    lu.assertTrue(ok)
    lu.assertTrue(self.app.running)
    lu.assertEquals(self.app.entry, hash(self.mock, "leaderboard"))
end

function TestLeaderboardStandings:test_Open_uses_game_transition_to_leaderboard()
    openBoard(self)

    lu.assertEquals(self.app.transitions[#self.app.transitions], hash(self.mock, "to_leaderboard"))
end

function TestLeaderboardStandings:test_Open_plays_show_sound()
    self.mock.sounds = {}

    openBoard(self)

    lu.assertEquals(self.mock.sounds[1], "Leaderboard_Show@MP_Leaderboard_Sounds")
end

function TestLeaderboardStandings:test_Open_fires_opened_event_with_screen_and_owner()
    local opened = {}
    self.mock.run("board-second", function()
        self.mock.globals.AddEventHandler("native-leaderboard:opened", function(screen, owner)
            opened[#opened + 1] = screen .. "@" .. owner
        end)
    end)

    openBoard(self)

    lu.assertEquals(opened, { "standings@board-first" })
end

function TestLeaderboardStandings:test_IsOpen_returns_true_and_screen_when_open()
    openBoard(self)

    local isOpen, screen = onBoard(self, function(board)
        return board:IsOpen()
    end)

    lu.assertTrue(isOpen)
    lu.assertEquals(screen, "standings")
end

function TestLeaderboardStandings:test_Open_refuses_second_screen_while_one_is_open()
    openBoard(self)

    local ok, reason = openBoard(self, "results")

    lu.assertFalse(ok)
    lu.assertEquals(reason, "open")
end

--- Closes the sample board's screen.
function TestLeaderboardStandings:Close()
    onBoard(self, function(board)
        board:Close()
    end)
    self.mock.ticks(2)
end

function TestLeaderboardStandings:test_Close_closes_app_with_hide_sound()
    openBoard(self)

    self:Close()

    lu.assertFalse(self.app.running)
    lu.assertEquals(self.mock.sounds[#self.mock.sounds], "Leaderboard_Hide@MP_Leaderboard_Sounds")
end

function TestLeaderboardStandings:test_Close_tells_owner_closed()
    openBoard(self)

    self:Close()

    lu.assertEquals(self.actions[#self.actions], "closed")
end

function TestLeaderboardStandings:test_Close_keeps_board()
    openBoard(self)

    self:Close()

    lu.assertEquals(field(self.mock, "Title.Heading"), "Showdown")
end

function TestLeaderboardStandings:test_ends_screen_when_app_closes()
    openBoard(self)

    self.app.running = false
    self.mock.ticks(2)

    local isOpen = onBoard(self, function(board)
        return board:IsOpen()
    end)
    lu.assertFalse(isOpen)
end

TestLeaderboardResults = {}

function TestLeaderboardResults:setUp()
    setUpBoard(self)
    self.app = self.mock.GetApp("leaderboards")
    onBoard(self, function(board)
        board:Update({
            results = {
                winner = { name = "Blue", color = "COLOR_BLUE" },
                mvp = { name = "Arthur", label = "Best" },
                rewards = { gold = 0.12, cash = 25.5, xp = 400 },
                voting = true,
                prompts = { option = "Play Again", back = true },
            },
        })
    end)
end

function TestLeaderboardResults:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Posts a prompt's event to the results' channel.
---@param prompt string The part after GENERIC_POSTMATCH_UI_.
---@param frames integer? The frames to run after it; 2 when nil.
function TestLeaderboardResults:Select(prompt, frames)
    self.mock.PostUiEvent(CHANNEL, {
        event = "ITEM_SELECTED",
        hash = "GENERIC_POSTMATCH_UI_" .. prompt,
    })
    self.mock.ticks(frames or 2)
end

function TestLeaderboardResults:test_event_of_another_kind_is_traced_and_ignored()
    self.mock.convars.native_leaderboard_trace = "1"
    openBoard(self, "results")
    local from = #self.mock.log
    local actions = #self.actions

    self.mock.PostUiEvent(CHANNEL, { event = "ITEM_FOCUSED", hash = "GENERIC_POSTMATCH_UI_ACCEPT" })
    self.mock.ticks(2)

    local traced = false
    for index = from + 1, #self.mock.log do
        traced = traced or self.mock.log[index]:find("an event it doesn't handle", 1, true) ~= nil
    end
    lu.assertTrue(traced)
    lu.assertEquals(#self.actions, actions)
end

function TestLeaderboardResults:test_Update_shows_winner_in_its_color()
    lu.assertTrue(field(self.mock, "showWinnerComponent"))
    lu.assertEquals(field(self.mock, "winnerNameRawText"), "Blue")
    lu.assertEquals(field(self.mock, "winnerNameColor"), i32(self.mock.joaat("COLOR_BLUE")))
end

function TestLeaderboardResults:test_Update_labels_winner_with_resource_text_by_default()
    lu.assertEquals(field(self.mock, "winnerLabelRawText"), "WINNER")
end

function TestLeaderboardResults:test_Update_writes_label_given()
    lu.assertEquals(field(self.mock, "mvpLabelRawText"), "Best")
end

function TestLeaderboardResults:test_Update_writes_gold_and_cash_with_two_decimals()
    lu.assertEquals(field(self.mock, "info_value_06"), "0.12")
    lu.assertEquals(field(self.mock, "info_value_07"), "25.50")
end

function TestLeaderboardResults:test_Update_shows_xp_as_whole_number()
    lu.assertEquals(field(self.mock, "info_value_08"), "400")
    lu.assertTrue(field(self.mock, "info_visible_08"))
end

function TestLeaderboardResults:test_Update_leaves_timer_empty_by_default()
    lu.assertEquals(field(self.mock, "gameStartTimerLabel"), "")
    lu.assertEquals(field(self.mock, "gameStartTimer"), "")
end

function TestLeaderboardResults:test_Update_writes_timer_label_and_text()
    onBoard(self, function(board)
        board:Update({ results = { timer = { label = "Next match in", text = "0:25" } } })
    end)

    lu.assertEquals(field(self.mock, "gameStartTimerLabel"), "Next match in")
    lu.assertEquals(field(self.mock, "gameStartTimer"), "0:25")
end

function TestLeaderboardResults:test_timer_in_seconds_counts_down_while_results_show()
    onBoard(self, function(board)
        board:Update({ results = { timer = { label = "Next match in", seconds = 65 } } })
    end)
    openBoard(self, "results")
    lu.assertEquals(field(self.mock, "gameStartTimer"), "01:05")

    self.mock.ticks(63)

    lu.assertEquals(field(self.mock, "gameStartTimer"), "01:04")
end

function TestLeaderboardResults:test_timer_counts_while_another_app_holds_results()
    onBoard(self, function(board)
        board:Update({ results = { timer = { seconds = 30 } } })
    end)
    openBoard(self, "results")
    self.app.running = false
    self.app.takenOver = true

    self.mock.ticks(126)

    lu.assertEquals(field(self.mock, "gameStartTimer"), "00:28")
end

function TestLeaderboardResults:test_timer_in_seconds_stops_at_zero()
    onBoard(self, function(board)
        board:Update({ results = { timer = { seconds = 1 } } })
    end)
    openBoard(self, "results")

    self.mock.ticks(200)

    lu.assertEquals(field(self.mock, "gameStartTimer"), "00:00")
end

function TestLeaderboardResults:test_timer_text_stays_as_written()
    onBoard(self, function(board)
        board:Update({ results = { timer = { text = "0:25" } } })
    end)
    openBoard(self, "results")

    self.mock.ticks(100)

    lu.assertEquals(field(self.mock, "gameStartTimer"), "0:25")
end

function TestLeaderboardResults:test_Update_shows_accept_with_game_text_by_default()
    lu.assertTrue(field(self.mock, "acceptButton.visible"))
    lu.assertEquals(self.mock.text(field(self.mock, "acceptButton.labelText")), "Proceed")
end

function TestLeaderboardResults:test_Update_shows_reveal_and_hides_toggle_by_default()
    lu.assertTrue(field(self.mock, "revealScoreboardButton.visible"))
    lu.assertFalse(field(self.mock, "toggleButton.visible"))
end

function TestLeaderboardResults:test_Update_writes_option_text_given()
    lu.assertEquals(self.mock.text(field(self.mock, "menuOptionButton.labelText")), "Play Again")
end

function TestLeaderboardResults:test_Update_enables_vote()
    lu.assertTrue(field(self.mock, "likeButton.enabled"))
end

function TestLeaderboardResults:test_Open_results_runs_post_match_entry()
    local ok = openBoard(self, "results")

    lu.assertTrue(ok)
    lu.assertEquals(self.app.entry, hash(self.mock, "post_match"))
end

function TestLeaderboardResults:test_Open_results_shows_no_mini_when_board_has_none()
    openBoard(self, "results")

    lu.assertFalse(isMiniOn(self.mock))
end

function TestLeaderboardResults:test_like_tells_owner_and_keeps_vote()
    openBoard(self, "results")

    self:Select("LIKE")

    local vote = onBoard(self, function(board)
        return board:GetVote()
    end)
    lu.assertEquals(self.actions[#self.actions], "like")
    lu.assertEquals(vote, "like")
end

function TestLeaderboardResults:test_like_disables_both_vote_prompts_with_sound()
    openBoard(self, "results")

    self:Select("LIKE")

    lu.assertFalse(field(self.mock, "likeButton.enabled"))
    lu.assertFalse(field(self.mock, "dislikeButton.enabled"))
    lu.assertEquals(self.mock.sounds[#self.mock.sounds], "like@RDRO_Winners_Screen_Sounds")
end

function TestLeaderboardResults:test_voteEnabled_enables_vote_again_after_voting()
    openBoard(self, "results")
    self:Select("LIKE")

    onBoard(self, function(board)
        board:Update({ results = { voteEnabled = true } })
    end)

    lu.assertTrue(field(self.mock, "likeButton.enabled"))
end

function TestLeaderboardResults:test_promptsEnabled_shows_prompt_disabled()
    openBoard(self, "results")

    onBoard(self, function(board)
        board:Update({ results = { promptsEnabled = { accept = false } } })
    end)

    lu.assertFalse(field(self.mock, "acceptButton.enabled"))
    lu.assertTrue(field(self.mock, "acceptButton.visible"))
end

function TestLeaderboardResults:test_voteEnabled_unset_gives_prompts_back_to_vote()
    openBoard(self, "results")
    self:Select("LIKE")
    onBoard(self, function(board)
        board:Update({ results = { voteEnabled = true } })
    end)

    onBoard(self, function(board, api)
        board:Update({ results = { voteEnabled = api.unset, promptsEnabled = { accept = true } } })
    end)

    lu.assertFalse(field(self.mock, "likeButton.enabled"))
end

function TestLeaderboardResults:test_second_vote_is_ignored()
    openBoard(self, "results")
    self:Select("LIKE")
    local count = #self.actions

    self:Select("DISLIKE")

    lu.assertEquals(#self.actions, count)
end

function TestLeaderboardResults:test_toggle_reveals_list()
    openBoard(self, "results")

    self:Select("TOGGLE")

    lu.assertTrue(field(self.mock, "revealScoreboard"))
end

function TestLeaderboardResults:test_reveal_hides_list_again()
    openBoard(self, "results")
    self:Select("TOGGLE")

    self:Select("REVEAL_SCOREBOARD")

    lu.assertFalse(field(self.mock, "revealScoreboard"))
end

function TestLeaderboardResults:test_back_stays_open_when_onAction_returns_false()
    openBoard(self, "results")

    self:Select("BACK")

    lu.assertEquals(self.actions[#self.actions], "back")
    lu.assertTrue(self.app.running)
end

function TestLeaderboardResults:test_accept_closes_results_and_tells_owner()
    openBoard(self, "results")

    self:Select("ACCEPT", 3)

    lu.assertFalse(self.app.running)
    lu.assertTrue(heard(self.actions, "accept"))
end

TestLeaderboardMini = {}

function TestLeaderboardMini:setUp()
    setUpBoard(self)
    onBoard(self, function(board)
        board:Update({ rows = tenRows(), mini = { column = 3 } })
    end)
end

function TestLeaderboardMini:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads a mini leaderboard row's name.
---@param row integer 1 to 4.
---@return any
function TestLeaderboardMini:Name(row)
    return field(self.mock, ("MiniListItem_%02d.Gamertag"):format(row))
end

function TestLeaderboardMini:test_mini_enables_hud_context()
    lu.assertTrue(isMiniOn(self.mock))
end

function TestLeaderboardMini:test_mini_shows_leader_then_rows_around_player()
    lu.assertEquals({
        self:Name(1),
        self:Name(2),
        self:Name(3),
        self:Name(4),
    }, {
        "P1",
        "P7",
        "P8",
        "P9",
    })
    lu.assertTrue(field(self.mock, "MiniListItem_01.isVisible"))
end

function TestLeaderboardMini:test_mini_shows_column_it_names()
    lu.assertEquals(field(self.mock, "MiniListItem_03.StatPriority"), "8")
end

function TestLeaderboardMini:test_mini_keeps_rows_two_to_four_when_player_is_among_first_four()
    onBoard(self, function(board)
        board:SetRow(8, { highlighted = false })
        board:SetRow(2, { highlighted = true })
    end)

    lu.assertEquals(self:Name(2), "P2")
end

function TestLeaderboardMini:test_mini_rows_shows_rows_by_id_in_order_given()
    onBoard(self, function(board)
        board:Update({ mini = { column = 3, rows = { 5, false, 9, 1 } } })
    end)

    lu.assertEquals(self:Name(1), "P5")
    lu.assertEquals(self:Name(4), "P1")
end

function TestLeaderboardMini:test_mini_rows_leaves_row_empty_when_false()
    onBoard(self, function(board)
        board:Update({ mini = { column = 3, rows = { 5, false, 9, 1 } } })
    end)

    lu.assertFalse(field(self.mock, "MiniListItem_02.isVisible"))
end

function TestLeaderboardMini:test_mini_hides_while_results_are_open()
    openBoard(self, "results")

    lu.assertFalse(isMiniOn(self.mock))
end

function TestLeaderboardMini:test_mini_shows_again_when_results_close()
    openBoard(self, "results")

    onBoard(self, function(board)
        board:Close()
    end)
    self.mock.ticks(2)

    lu.assertTrue(isMiniOn(self.mock))
end

TestLeaderboardHold = {}

function TestLeaderboardHold:setUp()
    setUpBoard(self)
    self.app = self.mock.GetApp("leaderboards")
    self.key = hash(self.mock, "INPUT_SELECT_RADAR_MODE")
    self.paused = false
    self.pauseMenuActive = self.mock.globals.IsPauseMenuActive
    onBoard(self, function(board)
        board:Update({ hold = true })
    end)
end

function TestLeaderboardHold:tearDown()
    self.mock.globals.IsPauseMenuActive = self.pauseMenuActive
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Holds the key down until the standings open.
function TestLeaderboardHold:HoldKey()
    self.mock.pressed[self.key] = true
    self.mock.ticks(10)
end

--- Makes the pause menu read as shown while self.paused is true.
function TestLeaderboardHold:MockPauseMenu()
    self.mock.globals.IsPauseMenuActive = function()
        return self.paused
    end
end

function TestLeaderboardHold:test_holding_key_opens_standings()
    self:HoldKey()

    lu.assertTrue(self.app.running)
    lu.assertEquals(self.app.entry, hash(self.mock, "leaderboard"))
end

function TestLeaderboardHold:test_keyboard_hold_pulses_keep_standings_open()
    self:HoldKey()

    -- A held keyboard key reads pressed only now and then, which isn't a release
    self.mock.pressed[self.key] = nil
    self.mock.held[self.key] = self.mock.time - 16
    self.mock.ticks(120)

    lu.assertTrue(self.app.running)
end

function TestLeaderboardHold:test_letting_go_closes_standings()
    self:HoldKey()
    self.mock.pressed[self.key] = nil
    self.mock.held[self.key] = self.mock.time - 16
    self.mock.ticks(120)

    self.mock.held[self.key] = nil
    self.mock.ticks(20)

    lu.assertFalse(self.app.running)
end

function TestLeaderboardHold:test_pause_menu_closes_held_standings()
    self:MockPauseMenu()
    self:HoldKey()
    self.mock.pressed[self.key] = nil

    -- The interrupt checks run every 100 ms
    self.paused = true
    self.mock.ticks(10)

    lu.assertFalse(self.app.running)
end

function TestLeaderboardHold:test_app_run_again_while_paused_runs_on()
    self:MockPauseMenu()
    self:HoldKey()
    self.mock.pressed[self.key] = nil
    self.paused = true
    self.mock.ticks(10)

    self.app.running = true
    self.mock.ticks(10)

    lu.assertTrue(self.app.running)
end

function TestLeaderboardHold:test_app_run_again_is_closed_when_pause_menu_goes()
    self:MockPauseMenu()
    self:HoldKey()
    self.mock.pressed[self.key] = nil
    self.paused = true
    self.mock.ticks(10)
    self.app.running = true
    self.mock.ticks(10)

    self.paused = false
    self.mock.ticks(80)

    lu.assertFalse(self.app.running)
end

function TestLeaderboardHold:test_pause_menu_is_closed_over_script_opened_standings()
    openBoard(self)
    local pauseApp = self.mock.GetApp("pause_menu")

    pauseApp.running = true
    self.mock.ticks(2)

    lu.assertFalse(pauseApp.running)
    lu.assertTrue(self.app.running)
end

function TestLeaderboardHold:test_app_stopped_by_pause_menu_is_closed_when_run_again()
    self:MockPauseMenu()
    openBoard(self)
    self.paused = true
    self.app.running = false
    self.mock.ticks(5)
    self.paused = false
    self.mock.ticks(30)

    self.app.running = true
    self.mock.ticks(80)

    lu.assertFalse(self.app.running)
end

function TestLeaderboardHold:test_esc_closes_standings()
    openBoard(self)
    local esc = hash(self.mock, "INPUT_FRONTEND_PAUSE_ALTERNATE")

    self.mock.justPressed[esc] = true
    self.mock.ticks(1)
    self.mock.justPressed[esc] = nil
    self.mock.ticks(5)

    lu.assertFalse(self.app.running)
end

TestLeaderboardCursor = {}

function TestLeaderboardCursor:setUp()
    setUpBoard(self)
    self.focused = {}
    onBoard(self, function(board)
        board:Update({
            cursor = true,
            onAction = function(action, _, row)
                self.actions[#self.actions + 1] = action
                if action == "focus" then
                    self.focused[#self.focused + 1] = row
                end
            end,
        })
    end)
end

function TestLeaderboardCursor:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Presses a control for one frame.
---@param name string The control.
function TestLeaderboardCursor:Press(name)
    local control = hash(self.mock, name)
    self.mock.justPressed[control] = true
    self.mock.ticks(1)
    self.mock.justPressed[control] = nil
    self.mock.ticks(2)
end

--- Lists which player entries (2 to 4: Arthur, John, Sadie) are highlighted.
---@return boolean[]
function TestLeaderboardCursor:Highlights()
    return {
        entryField(self.mock, 2, "isHighlighted"),
        entryField(self.mock, 3, "isHighlighted"),
        entryField(self.mock, 4, "isHighlighted"),
    }
end

function TestLeaderboardCursor:test_cursor_starts_on_highlighted_row()
    lu.assertEquals(self:Highlights(), { true, false, false })
end

function TestLeaderboardCursor:test_GetFocused_returns_id_of_row_cursor_is_on()
    local focused = onBoard(self, function(board)
        return board:GetFocused()
    end)

    lu.assertEquals(focused, 1)
end

function TestLeaderboardCursor:test_down_moves_highlight_and_tells_focus_with_row_id()
    openBoard(self)

    self:Press("INPUT_FRONTEND_DOWN")

    lu.assertEquals(self:Highlights(), { false, true, false })
    lu.assertEquals(self.focused, { 2 })
end

function TestLeaderboardCursor:test_wheel_controls_are_not_read()
    openBoard(self)
    local axis = hash(self.mock, "INPUT_FRONTEND_RIGHT_AXIS_Y")

    self:Press("INPUT_CURSOR_SCROLL_DOWN")
    self:Press("INPUT_NEXT_WEAPON")
    self:Press("INPUT_PREV_WEAPON")
    self.mock.controlNormals[axis] = 1.0
    self.mock.ticks(1)
    self.mock.controlNormals[axis] = nil
    self.mock.ticks(1)

    lu.assertEquals(self.focused, {})
end

function TestLeaderboardCursor:test_arrow_on_scroll_axis_and_frontend_key_move_one_row()
    openBoard(self)
    local axis = hash(self.mock, "INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD")

    self.mock.controlNormals[axis] = 1.0
    self.mock.justPressed[hash(self.mock, "INPUT_FRONTEND_DOWN")] = true
    self.mock.ticks(1)
    self.mock.controlNormals[axis] = nil
    self.mock.ticks(2)

    lu.assertEquals(self.focused, { 2 })
end

function TestLeaderboardCursor:test_axis_under_half_way_does_not_move()
    openBoard(self)
    local axis = hash(self.mock, "INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD")

    self.mock.controlNormals[axis] = 0.4
    self.mock.ticks(2)

    lu.assertEquals(self.focused, {})
end

function TestLeaderboardCursor:test_scroll_axis_moves_one_row_a_press()
    openBoard(self)
    local axis = hash(self.mock, "INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD")

    self.mock.controlNormals[axis] = 1.0
    self.mock.ticks(3)
    self.mock.controlNormals[axis] = 0.0
    self.mock.ticks(1)
    self.mock.controlNormals[axis] = 1.0
    self.mock.ticks(1)
    self.mock.controlNormals[axis] = -1.0
    self.mock.ticks(1)
    self.mock.controlNormals[axis] = nil
    self.mock.ticks(1)

    lu.assertEquals(self.focused, { 2, 3, 2 })
end

--- Lists the input probe's lines printed since a log position.
---@param from integer
---@return string[]
function TestLeaderboardCursor:ProbeLines(from)
    local lines = {}
    for index = from + 1, #self.mock.log do
        if self.mock.log[index]:find("Probe frame", 1, true) then
            lines[#lines + 1] = self.mock.log[index]
        end
    end

    return lines
end

function TestLeaderboardCursor:test_input_probe_prints_nothing_while_off()
    openBoard(self)
    local from = #self.mock.log
    local axis = hash(self.mock, "INPUT_FRONTEND_RIGHT_AXIS_Y")

    self.mock.controlNormals[axis] = 1.0
    self.mock.ticks(2)

    lu.assertEquals(self:ProbeLines(from), {})
end

function TestLeaderboardCursor:test_input_probe_prints_readings_that_are_not_zero()
    self.mock.convars.native_leaderboard_input_probe = "1"
    openBoard(self)
    local from = #self.mock.log
    local press = hash(self.mock, "INPUT_CURSOR_SCROLL_DOWN")

    self.mock.controlNormals[hash(self.mock, "INPUT_FRONTEND_RIGHT_AXIS_Y")] = 1.0
    self.mock.justPressed[press] = true
    self.mock.justReleased[press] = true
    self.mock.ticks(1)
    self.mock.controlNormals[hash(self.mock, "INPUT_FRONTEND_RIGHT_AXIS_Y")] = nil
    self.mock.justPressed[press] = nil
    self.mock.justReleased[press] = nil
    self.mock.ticks(2)

    local lines = self:ProbeLines(from)
    lu.assertEquals(#lines, 1)
    lu.assertStrContains(lines[1], "INPUT_FRONTEND_RIGHT_AXIS_Y pad0 N=1.000 DN=1.000")
    lu.assertStrContains(lines[1], "INPUT_FRONTEND_RIGHT_AXIS_Y pad2 N=1.000 DN=1.000")
    lu.assertStrContains(lines[1], "INPUT_CURSOR_SCROLL_DOWN pad0 JP DJP DJR")
    lu.assertNotStrContains(lines[1], "INPUT_FRONTEND_UP")
end

function TestLeaderboardCursor:test_weapon_wheel_and_cursor_controls_off_while_list_shows()
    local off = {}
    self.mock.globals.DisableControlAction = function(_, control)
        off[self.mock.u32(control)] = true
    end
    openBoard(self)
    self.mock.ticks(1)

    for _, name in ipairs({
        "INPUT_OPEN_WHEEL_MENU",
        "INPUT_RADIAL_MENU_SLOT_NAV_NEXT_ALTERNATE",
        "INPUT_RADIAL_MENU_SLOT_NAV_PREV_ALTERNATE",
        "INPUT_SELECT_NEXT_WEAPON",
        "INPUT_NEXT_WEAPON",
        "INPUT_PREV_WEAPON",
        "INPUT_SNIPER_ZOOM",
        "INPUT_SNIPER_ZOOM_IN_ONLY",
        "INPUT_SNIPER_ZOOM_OUT_ONLY",
        "INPUT_IRON_SIGHT",
        "INPUT_FRONTEND_UP",
        "INPUT_FRONTEND_DOWN",
        "INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD",
    }) do
        lu.assertTrue(off[hash(self.mock, name)], name)
    end
end

function TestLeaderboardCursor:test_up_on_first_player_stays_and_tells_nothing()
    openBoard(self)

    self:Press("INPUT_FRONTEND_UP")

    lu.assertEquals(self:Highlights(), { true, false, false })
    lu.assertEquals(self.focused, {})
end

function TestLeaderboardCursor:test_move_plays_move_sound()
    openBoard(self)
    self.mock.sounds = {}

    self:Press("INPUT_FRONTEND_DOWN")

    lu.assertEquals(self.mock.sounds[1], "NAV_DOWN@HUD_SHOP_SOUNDSET")
end

function TestLeaderboardCursor:test_action_event_carries_row_id()
    local heardRows = {}
    self.mock.run("board-second", function()
        self.mock.globals.AddEventHandler("native-leaderboard:action", function(action, owner, row)
            heardRows[#heardRows + 1] = ("%s@%s:%s"):format(action, owner, tostring(row))
        end)
    end)
    openBoard(self)

    self:Press("INPUT_FRONTEND_DOWN")

    lu.assertEquals(heardRows, { "focus@board-first:2" })
end

function TestLeaderboardCursor:test_keys_do_nothing_while_closed()
    self:Press("INPUT_FRONTEND_DOWN")

    lu.assertEquals(self:Highlights(), { true, false, false })
end

function TestLeaderboardCursor:test_keys_do_nothing_while_results_hide_list()
    openBoard(self, "results")

    self:Press("INPUT_FRONTEND_DOWN")

    lu.assertEquals(self.focused, {})
end

function TestLeaderboardCursor:test_keys_move_highlight_once_results_reveal_list()
    openBoard(self, "results")
    onBoard(self, function(board)
        board:Reveal(true)
    end)

    self:Press("INPUT_FRONTEND_DOWN")

    lu.assertEquals(self.focused, { 2 })
end

function TestLeaderboardCursor:test_SetFocused_moves_highlight_to_row()
    onBoard(self, function(board)
        board:SetFocused(3)
    end)

    lu.assertEquals(self:Highlights(), { false, false, true })
end

function TestLeaderboardCursor:test_SetFocused_on_team_row_keeps_cursor_and_warns()
    local from = #self.mock.log

    onBoard(self, function(board)
        board:SetFocused("blue")
    end)

    lu.assertEquals(self:Highlights(), { true, false, false })
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "The cursor goes only to a player row")
end

function TestLeaderboardCursor:test_removing_focused_row_moves_cursor_to_first_player()
    onBoard(self, function(board)
        board:SetRow(1, false)
    end)

    lu.assertEquals(entryField(self.mock, 2, "isHighlighted"), true)
    lu.assertEquals(
        onBoard(self, function(board)
            return board:GetFocused()
        end),
        2
    )
end

function TestLeaderboardCursor:test_cursor_off_highlights_rows_set_highlighted()
    onBoard(self, function(board)
        board:SetFocused(3)
        board:SetCursor(false)
    end)

    lu.assertEquals(self:Highlights(), { true, false, false })
end

TestLeaderboardOwnership = {}

function TestLeaderboardOwnership:setUp()
    setUpBoard(self)
    onBoard(self, function(board)
        board:Update({ mini = { column = 3 } })
    end)
end

function TestLeaderboardOwnership:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Makes a board as "board-second".
---@return table? board
function TestLeaderboardOwnership:CreateSecond()
    return callBoard(self.mock, "board-second", function(api)
        return api.Create({ title = "Race", rows = { { id = 1, name = "Javier" } } })
    end)
end

function TestLeaderboardOwnership:test_Create_by_another_resource_replaces_board()
    local other = self:CreateSecond()

    lu.assertNotNil(other)
    lu.assertEquals(field(self.mock, "Title.Heading"), "Race")
end

function TestLeaderboardOwnership:test_Create_by_another_resource_tells_old_owner_replaced()
    self:CreateSecond()

    lu.assertEquals(self.actions[#self.actions], "replaced")
end

function TestLeaderboardOwnership:test_Create_by_another_resource_hides_old_mini()
    self:CreateSecond()

    lu.assertFalse(isMiniOn(self.mock))
end

function TestLeaderboardOwnership:test_replaced_board_returns_false_and_changes_nothing()
    self:CreateSecond()

    local ok = onBoard(self, function(board)
        return board:Update({ title = "Mine" })
    end)

    lu.assertFalse(ok)
    lu.assertEquals(field(self.mock, "Title.Heading"), "Race")
end

function TestLeaderboardOwnership:test_replaced_board_warns_in_debug_mode()
    self:CreateSecond()
    local from = #self.mock.log

    onBoard(self, function(board)
        board:Update({ title = "Mine" })
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "replaced or removed")
end

function TestLeaderboardOwnership:test_Remove_leaves_board_of_another_resource()
    self:CreateSecond()

    local ok = callBoard(self.mock, "board-first", function(api)
        return api.Remove()
    end)

    lu.assertFalse(ok)
end

function TestLeaderboardOwnership:test_clears_board_when_its_resource_stops()
    self:CreateSecond()

    self.mock.stop("board-second")

    lu.assertNil(self.mock.get(ROOT))
end

os.exit(lu.LuaUnit.run())
