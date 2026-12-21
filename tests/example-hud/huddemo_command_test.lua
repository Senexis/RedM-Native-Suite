-- Integration tests for example-hud's /huddemo command, run against the mock
-- with native-hud in debug mode: every layout, the plays, the circle and the
-- splash, the transitions, the capitale, the corona, the bait counter, the
-- score stack and turning it all off, each without a warning

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

-- The HUD contexts the demos turn on
local HUD_CONTEXT <const> = "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"
local CAPITALE_CONTEXT <const> = "HUD_CTX_MP_OUTLAW_MISSIONS_MENU"
local FISHING_CONTEXT <const> = "HUD_CTX_FISHING"

-- The lobby transitions flow block, as native-hud requests it
local LOBBY_FLOW <const> = "LOBBY/TRANSITIONS/LOBBY_TRANSITIONS_FLOW"

TestHudDemoCommand = {}

function TestHudDemoCommand:setUp()
    self.mock = Hud.Start("hud-first")
    Fixture.StartResource(self.mock, "resources/[examples]/example-hud")
end

function TestHudDemoCommand:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.AssertNoWarnings(self.mock)
    self.mock = nil
end

--- Runs /huddemo with arguments, then runs frames.
---@param frames integer
---@param ... string Its arguments.
function TestHudDemoCommand:RunDemo(frames, ...)
    Fixture.RunCommand(self.mock, "huddemo", { ... }, frames)
end

--- Reads a field under centralInfoDatastore.
---@param path string
---@return any
function TestHudDemoCommand:Field(path)
    return Hud.Field(self.mock, path)
end

function TestHudDemoCommand:test_each_layout_shows_hud_and_corner()
    local layouts = Hud.Call(self.mock, "hud-first", function(api)
        return api.GetLayouts()
    end)
    local shown = {}
    local expected = {}

    for _, layout in ipairs(layouts) do
        self:RunDemo(20, layout.name)
        shown[layout.name] = { self:Field("isVisible"), Hud.Corner(self.mock, "rawLabel0") ~= "" }
        expected[layout.name] = { true, true }
    end

    lu.assertEquals(shown, expected)
end

function TestHudDemoCommand:test_duel_shows_no_central_block()
    self:RunDemo(6 * 60, "duel")

    lu.assertFalse(self:Field("isVisible"))
end

function TestHudDemoCommand:test_duel_shows_both_corner_lines()
    self:RunDemo(6 * 60, "duel")

    lu.assertNotEquals(Hud.Corner(self.mock, "rawLabel0"), "")
    lu.assertNotEquals(Hud.Corner(self.mock, "rawLabel1"), "")
end

function TestHudDemoCommand:test_race_plays_countdown()
    self:RunDemo(2 * 60, "race")

    lu.assertTrue(self:Field("countDownTimer.isVisible"))
end

function TestHudDemoCommand:test_race_fills_lap_meter()
    self:RunDemo(25 * 60, "race")

    lu.assertTrue(self:Field("meter0.meterValue") > 0)
end

function TestHudDemoCommand:test_race_ends_without_wrong_way()
    self:RunDemo(25 * 60, "race")

    lu.assertFalse(self:Field("wrongWay.isVisible"))
end

function TestHudDemoCommand:test_match_shows_overtime_when_time_runs_out()
    self:RunDemo(126 * 60, "match")

    lu.assertEquals({
        self:Field("timerString"),
        self:Field("timerMessageString"),
    }, {
        "",
        "Overtime",
    })
end

function TestHudDemoCommand:test_tug_fills_both_sides_to_100()
    self:RunDemo(2 * 60, "tug")

    lu.assertEquals(self:Field("fistingMeter.setLeftMeter") + self:Field("fistingMeter.setRightMeter"), 100)
end

function TestHudDemoCommand:test_circle_shows_circle_from_5()
    self:RunDemo(30, "circle")

    lu.assertTrue(self.mock.get("MPCountdown.showTimer"))
    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "5")
end

function TestHudDemoCommand:test_circle_ends_on_GO()
    self:RunDemo(5 * 60 + 30, "circle")

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "GO")
end

function TestHudDemoCommand:test_circle_hides_circle_at_end()
    self:RunDemo(7 * 60, "circle")

    lu.assertFalse(self.mock.get("MPCountdown.showTimer"))
end

function TestHudDemoCommand:test_splash_starts_at_3()
    self:RunDemo(30, "splash")

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "3")
end

function TestHudDemoCommand:test_splash_ends_with_splash_off()
    self:RunDemo(5 * 60, "splash")

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "")
    lu.assertNil(self.mock.machines[Hud.SPLASH_MACHINE])
end

function TestHudDemoCommand:test_transition_shows_winner_screen_by_default()
    self:RunDemo(2 * 60, "transition")

    lu.assertEquals(Hud.GetLastLink(self.mock), Hud.HashOf(self.mock, "to_winner_screen"))
end

function TestHudDemoCommand:test_transition_teamIntro_colors_posse_as_team_blue()
    self:RunDemo(2 * 60, "transition", "teamIntro")

    lu.assertEquals(Hud.HashField(self.mock, "transitionData.teamNameColor"), Hud.HashOf(self.mock, "COLOR_NET_PLAYER1"))
end

function TestHudDemoCommand:test_fraction_layouts_show_time_with_hundredths()
    for _, name in ipairs({ "fractionTimer", "fractionTimerScoresMeter" }) do
        self:RunDemo(20, name)
        local shown = self:Field("timerString")
        lu.assertStrMatches(shown, "%d:%d%d%.%d%d", nil, nil, name .. " shows " .. tostring(shown))
    end
end

function TestHudDemoCommand:test_timer_layout_counts_time_down()
    self:RunDemo(20, "timer")

    lu.assertEquals(self:Field("timerString"), "5:00")
end

function TestHudDemoCommand:test_transition_fades_text_in()
    self:RunDemo(2 * 60, "transition")

    lu.assertTrue(self.mock.get("transitionData.showTransitionScreen"))
end

function TestHudDemoCommand:test_transitions_leaves_transitions_flow_at_end()
    self:RunDemo(75 * 60, "transitions")

    lu.assertNil(Hud.GetTransitionMachine(self.mock))
    lu.assertNil(Hud.GetTransitionMachine(self.mock, Hud.HashOf(self.mock, LOBBY_FLOW)))
end

function TestHudDemoCommand:test_transition_gameMode_shows_game_mode_card()
    self:RunDemo(2 * 60, "transition", "gameMode")

    lu.assertEquals(Hud.GetLastLink(self.mock, Hud.HashOf(self.mock, LOBBY_FLOW)), Hud.HashOf(self.mock, "to_game_mode_transition"))
end

function TestHudDemoCommand:test_transition_gameMode_fills_card()
    self:RunDemo(2 * 60, "transition", "gameMode")

    lu.assertEquals({
        self.mock.get("MPLobbiesTransition.ScreenTitle"),
        self.mock.get("MPLobbiesTransition.ScreenSubtitle"),
        self.mock.get("MPLobbiesTransition.ScreenDescription"),
        self.mock.get("MPLobbiesTransition.ScreenIcon"),
        self.mock.get("MPLobbiesTransition.ScreenBackgroundVisible"),
    }, {
        "Shootout",
        "Valentine",
        "The team with the most kills when time runs out wins.",
        "LEADERBOARD_GOLD",
        false,
    })
end

function TestHudDemoCommand:test_transition_countdown_ends_on_GO()
    self:RunDemo(5 * 60 + 30, "transition", "countdown")

    lu.assertEquals(Hud.GetLastLink(self.mock, Hud.HashOf(self.mock, LOBBY_FLOW)), Hud.HashOf(self.mock, "to_countdown"))
    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "GO")
end

function TestHudDemoCommand:test_transitions_stops_when_another_demo_starts()
    self:RunDemo(2 * 60, "transitions")

    self:RunDemo(10 * 60, "timer")
    self:RunDemo(40 * 60, "off")

    lu.assertNil(Hud.GetTransitionMachine(self.mock))
end

function TestHudDemoCommand:test_capitale_starts_at_0_of_10()
    self:RunDemo(30, "capitale")

    lu.assertEquals(self.mock.get("@root.capitaleHudValue"), "0/10")
    lu.assertTrue(Hud.IsContextOn(self.mock, CAPITALE_CONTEXT))
end

function TestHudDemoCommand:test_capitale_counts_up_to_10_of_10()
    self:RunDemo(30 + 11 * 60, "capitale")

    lu.assertEquals(self.mock.get("@root.capitaleHudValue"), "10/10")
end

function TestHudDemoCommand:test_capitale_takes_counter_off_at_end()
    self:RunDemo(30 + 15 * 60, "capitale")

    lu.assertFalse(Hud.IsContextOn(self.mock, CAPITALE_CONTEXT))
end

function TestHudDemoCommand:test_corona_places_prop_and_shows_title()
    self:RunDemo(30, "corona")

    lu.assertEquals(#self.mock.entities, 1)
    lu.assertNotNil(self.mock.machines[Hud.CORONA_MACHINE])
end

function TestHudDemoCommand:test_corona_counts_players_up()
    self:RunDemo(30, "corona")

    self:RunDemo(10 * 60, "corona")

    lu.assertEquals(self.mock.get("CoronaTitle.PlayerCountText"), "4 of 8 Players")
end

function TestHudDemoCommand:test_corona_removes_prop_it_placed_before()
    self:RunDemo(30, "corona")

    self:RunDemo(10 * 60, "corona")

    lu.assertFalse(self.mock.entities[1])
end

function TestHudDemoCommand:test_bait_shows_bread_bait_with_count()
    self:RunDemo(5, "bait")

    lu.assertTrue(Hud.IsContextOn(self.mock, FISHING_CONTEXT))
    lu.assertEquals({
        self.mock.get("Fishing.LureName"),
        self.mock.get("Fishing.LureCount"),
    }, {
        "Bread Bait",
        "10",
    })
end

function TestHudDemoCommand:test_bait_cast_uses_one_bait_a_cast()
    self:RunDemo(5, "bait")

    for _ = 1, 3 do
        self:RunDemo(0, "bait", "cast")
    end

    lu.assertEquals(self.mock.get("Fishing.LureCount"), "7")
end

--- Shows the bait demo, then picks the next bait three times: the lure.
function TestHudDemoCommand:PickLure()
    self:RunDemo(5, "bait")
    for _ = 1, 3 do
        self:RunDemo(0, "bait", "next")
    end
end

function TestHudDemoCommand:test_bait_next_reaches_lure()
    self:PickLure()

    lu.assertEquals(self.mock.get("Fishing.LureName"), "Lake Lure")
end

function TestHudDemoCommand:test_bait_shows_no_count_for_lure()
    self:PickLure()

    lu.assertEquals(self.mock.get("Fishing.LureCount"), "")
end

function TestHudDemoCommand:test_bait_shows_lure_icon_for_lure()
    self:PickLure()

    lu.assertEquals(Hud.BaitIcon(self.mock), Hud.HashOf(self.mock, "FISHING_TYPE_LURE"))
end

function TestHudDemoCommand:test_bait_puts_next_bait_on_line_when_one_runs_out()
    self:PickLure()
    self:RunDemo(0, "bait", "next")

    for _ = 1, 10 do
        self:RunDemo(0, "bait", "cast")
    end
    self:RunDemo(0, "bait", "refill")

    lu.assertEquals(self.mock.get("Fishing.LureName"), "Corn Bait")
end

function TestHudDemoCommand:test_bait_rod_hides_counter_without_rod()
    self:RunDemo(0, "bait", "rod")

    self.mock.ticks(60)

    lu.assertFalse(Hud.IsContextOn(self.mock, FISHING_CONTEXT))
end

function TestHudDemoCommand:test_bait_rod_shows_counter_with_rod_in_hand()
    self:RunDemo(60, "bait", "rod")

    self.mock.heldWeapon = self.mock.joaat("WEAPON_FISHINGROD")
    self.mock.ticks(60)

    lu.assertTrue(Hud.IsContextOn(self.mock, FISHING_CONTEXT))
end

function TestHudDemoCommand:test_bait_rod_hides_counter_when_rod_goes_away()
    self.mock.heldWeapon = self.mock.joaat("WEAPON_FISHINGROD")
    self:RunDemo(60, "bait", "rod")

    self.mock.heldWeapon = 0
    self.mock.ticks(60)

    lu.assertFalse(Hud.IsContextOn(self.mock, FISHING_CONTEXT))
end

function TestHudDemoCommand:test_stack_shows_one_row_of_each_kind()
    self:RunDemo(10, "stack")

    lu.assertEquals(Hud.StackEntries(self.mock), "item_text_with_meter:row3_meter item_text_with_time:row2_time item_two_textfields:row1_texts")
end

function TestHudDemoCommand:test_stack_writes_lap_time_in_milliseconds()
    self:RunDemo(10, "stack")

    lu.assertEquals(Hud.StackField(self.mock, "row2_time", "time"), 65300)
end

function TestHudDemoCommand:test_standings_marks_player_row()
    self:RunDemo(10, "stack")

    self:RunDemo(10, "standings")

    lu.assertEquals(Hud.StackField(self.mock, "row1_texts", "backgroundColor"), Hud.HashOf(self.mock, "COLOR_GOLD"))
end

function TestHudDemoCommand:test_standings_counts_lap_time_up_in_milliseconds()
    self:RunDemo(10, "stack")
    self:RunDemo(10, "standings")

    self.mock.clockMs = self.mock.clockMs + 5000
    self.mock.ticks(60)

    lu.assertEquals(Hud.StackField(self.mock, "row5_time", "time"), 5000)
end

function TestHudDemoCommand:test_standings_drains_stamina_meter()
    self:RunDemo(10, "stack")
    self:RunDemo(10, "standings")

    self.mock.clockMs = self.mock.clockMs + 5000
    self.mock.ticks(60)

    lu.assertTrue((Hud.StackField(self.mock, "row6_meter", "value") or 1) < 1)
end

function TestHudDemoCommand:test_standings_keeps_running_after_lap()
    self:RunDemo(10, "stack")
    self:RunDemo(10, "standings")

    self.mock.clockMs = self.mock.clockMs + 35000
    self.mock.ticks(60)

    lu.assertTrue(self.mock.get(Hud.STACK .. ".isVisible"))
end

function TestHudDemoCommand:test_prints_usage_without_argument()
    local from = #self.mock.log

    self:RunDemo(0)

    lu.assertNotEquals(Fixture.GetLogSince(self.mock, from), "")
end

--- Shows a layout, the corona, the bait counter and the stack, then turns
--- them all off.
function TestHudDemoCommand:RunAllThenOff()
    self:RunDemo(20, "timer")
    self:RunDemo(30, "corona")
    self:RunDemo(5, "bait")
    self:RunDemo(10, "stack")
    self:RunDemo(10, "off")
end

function TestHudDemoCommand:test_off_hides_hud()
    self:RunAllThenOff()

    lu.assertFalse(self:Field("isVisible"))
    lu.assertFalse(Hud.IsContextOn(self.mock, HUD_CONTEXT))
end

function TestHudDemoCommand:test_off_hides_bait_counter()
    self:RunAllThenOff()

    lu.assertFalse(Hud.IsContextOn(self.mock, FISHING_CONTEXT))
end

function TestHudDemoCommand:test_off_hides_score_stack()
    self:RunAllThenOff()

    lu.assertFalse(self.mock.get(Hud.STACK .. ".isVisible"))
end

function TestHudDemoCommand:test_off_removes_corona_prop_and_title()
    self:RunAllThenOff()

    lu.assertFalse(self.mock.entities[#self.mock.entities])
    lu.assertNil(self.mock.machines[Hud.CORONA_MACHINE])
end

os.exit(lu.LuaUnit.run())
