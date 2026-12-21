-- Integration tests for example-rank's /rankdemo command, run against the mock
-- with native-rank's server and client sides: each demo's bar, ranking up, and
-- the rank its server side sets

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-rank"
local EXAMPLE <const> = "resources/[examples]/example-rank"

--- Reads one of the bar's fields.
---@param Mock table The mock.
---@param name string The field, under mp_rank_bar.
---@return any
local function readField(Mock, name)
    return Mock.get("mp_rank_bar." .. name)
end

TestRankDemoCommand = {}

function TestRankDemoCommand:setUp()
    self.mock = Fixture.NewMock()
    self.mock.convars.native_rank_debug = "1"
    self.mock.globals.AddTextEntry("PLAYER_RANK_HEADER_TEXT", "~1~ / ~2~ XP")
    Fixture.StartLibrary(self.mock)
    Fixture.StartServerResource(self.mock, CORE)
    Fixture.StartResource(self.mock, CORE)
    Fixture.StartServerResource(self.mock, EXAMPLE)
    Fixture.StartResource(self.mock, EXAMPLE)
    self.mock.ticks(2)
end

function TestRankDemoCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /rankdemo with an argument, then frames.
---@param argument string The demo.
---@param frames integer? The frames to run after it; 1 when nil.
function TestRankDemoCommand:RunDemo(argument, frames)
    Fixture.RunCommand(self.mock, "rankdemo", { argument }, frames or 1)
end

function TestRankDemoCommand:test_show_shows_rank_twelve()
    self:RunDemo("show")

    lu.assertEquals(readField(self.mock, "rank_header_text"), "3,000 / 12,000 XP")
end

function TestRankDemoCommand:test_gain_ranks_player_up_twice()
    self:RunDemo("gain", 11 * 60)

    lu.assertEquals(readField(self.mock, "rank_text"), "6")
end

function TestRankDemoCommand:test_simple_shows_xp_from_zero()
    -- simple clears the bar first, which warns when the example doesn't own it
    self:RunDemo("show")

    self:RunDemo("simple")

    lu.assertEquals(readField(self.mock, "rank_header_text"), "40 / 100 XP")
end

function TestRankDemoCommand:test_top_fades_header_and_fills_meter()
    self:RunDemo("top")

    lu.assertEquals(readField(self.mock, "rank_header_text_alpha"), 40)
    lu.assertEquals(readField(self.mock, "xp_bar_value"), readField(self.mock, "xp_bar_maximum"))
end

function TestRankDemoCommand:test_top_shows_example_header()
    self:RunDemo("top")

    lu.assertEquals(readField(self.mock, "rank_header_text"), "191,234 XP")
end

function TestRankDemoCommand:test_prestige_shows_its_own_header()
    self:RunDemo("prestige")

    lu.assertEquals(readField(self.mock, "rank_header_text"), "Prestige 2")
end

function TestRankDemoCommand:test_server_sets_rank_from_server()
    self:RunDemo("server")

    lu.assertEquals(readField(self.mock, "rank_header_text"), "600 / 2,000 XP")
end

function TestRankDemoCommand:test_server_adds_xp_when_run_again()
    self:RunDemo("server")

    self:RunDemo("server")

    lu.assertEquals(readField(self.mock, "rank_header_text"), "1,350 / 2,000 XP")
end

function TestRankDemoCommand:test_off_puts_bar_back_on_defaults()
    self:RunDemo("show")

    self:RunDemo("off")

    lu.assertEquals(readField(self.mock, "rank_text"), "1")
    lu.assertEquals(readField(self.mock, "xp_bar_value"), 0)
end

os.exit(lu.LuaUnit.run())
