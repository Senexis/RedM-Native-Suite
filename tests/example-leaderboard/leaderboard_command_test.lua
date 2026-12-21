-- Integration tests for example-leaderboard's /leaderboard_example command, run
-- against the mock with native-leaderboard: each demo makes a board and opens
-- its screen, and off removes it

local lu = require("luaunit")
local Fixture = require("support.fixture")

local ROOT <const> = "PostMatchAndLeaderboard"

TestLeaderboardCommand = {}

function TestLeaderboardCommand:setUp()
    self.mock = Fixture.NewMock()
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-leaderboard")
    Fixture.StartResource(self.mock, "resources/[examples]/example-leaderboard")
end

function TestLeaderboardCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /leaderboard_example with one argument, then ten frames.
---@param argument string
function TestLeaderboardCommand:RunExample(argument)
    Fixture.RunCommand(self.mock, "leaderboard_example", { argument }, 10)
end

--- Checks that a demo makes a board and opens its screen.
---@param demo string
function TestLeaderboardCommand:AssertDemoOpens(demo)
    self:RunExample(demo)

    lu.assertNotNil(self.mock.get(ROOT .. ".Title"))
    lu.assertNotStrContains(Fixture.GetLogSince(self.mock), "didn't open")
end

function TestLeaderboardCommand:test_loads_api()
    lu.assertNotNil(self.mock.resources["example-leaderboard"].env.NativeLeaderboard)
end

function TestLeaderboardCommand:test_showdown_makes_board_and_opens_it()
    self:AssertDemoOpens("showdown")
end

function TestLeaderboardCommand:test_teams_makes_board_and_opens_it()
    self:AssertDemoOpens("teams")
end

function TestLeaderboardCommand:test_results_makes_board_and_opens_it()
    self:AssertDemoOpens("results")
end

function TestLeaderboardCommand:test_live_makes_board_and_opens_it()
    self:AssertDemoOpens("live")
end

function TestLeaderboardCommand:test_demo_opens_after_screen_of_demo_before_closes()
    self:RunExample("showdown")

    self:AssertDemoOpens("results")
end

function TestLeaderboardCommand:test_results_shows_next_match_timer()
    self:RunExample("results")

    lu.assertEquals(self.mock.get(ROOT .. ".gameStartTimerLabel"), "Next match in")
    lu.assertEquals(self.mock.get(ROOT .. ".gameStartTimer"), "00:30")
end

function TestLeaderboardCommand:test_results_timer_counts_down()
    self:RunExample("results")

    self.mock.ticks(63)

    lu.assertEquals(self.mock.get(ROOT .. ".gameStartTimer"), "00:29")
end

function TestLeaderboardCommand:test_showdown_down_key_moves_highlight_and_prints_row()
    self:RunExample("showdown")
    local down = self.mock.u32(self.mock.joaat("INPUT_FRONTEND_DOWN"))

    self.mock.justPressed[down] = true
    self.mock.ticks(1)
    self.mock.justPressed[down] = nil
    self.mock.ticks(2)

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "The cursor moved to row 2.")
    lu.assertFalse(self.mock.get(ROOT .. ".LeaderboardListItem_1.isHighlighted"))
    lu.assertTrue(self.mock.get(ROOT .. ".LeaderboardListItem_2.isHighlighted"))
end

function TestLeaderboardCommand:test_live_shows_mini_leaderboard()
    self:RunExample("live")

    lu.assertTrue(self.mock.get(ROOT .. ".MiniListItem_01.isVisible"))
end

function TestLeaderboardCommand:test_off_removes_board_and_mini_leaderboard()
    self:RunExample("live")

    Fixture.RunCommand(self.mock, "leaderboard_example", { "off" })

    lu.assertNil(self.mock.get(ROOT))
    lu.assertNil(self.mock.hudContexts[self.mock.u32(self.mock.joaat("HUD_CTX_MP_LEADERBOARD_MINI"))])
end

os.exit(lu.LuaUnit.run())
