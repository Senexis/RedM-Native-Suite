-- Integration tests for example-honor's /honor and /honor_points commands, run
-- against the mock with native-honor: setting levels, quiet changes, values,
-- the walk, showing and hiding, clearing and the server's points

local lu = require("luaunit")
local Fixture = require("support.fixture")

local EXAMPLE <const> = "resources/[examples]/example-honor"

TestHonorCommand = {}

function TestHonorCommand:setUp()
    self.mock = Fixture.NewMock()
    self.mock.convars.native_honor_debug = "1"
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-honor")
    Fixture.StartResource(self.mock, EXAMPLE)
    Fixture.StartServerResource(self.mock, EXAMPLE)
end

function TestHonorCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /honor with arguments, then the frames of a time.
---@param arguments string[]
---@param durationMs integer? 0 runs one frame.
function TestHonorCommand:RunHonor(arguments, durationMs)
    Fixture.RunCommand(self.mock, "honor", arguments, math.ceil((durationMs or 0) / 16) + 1)
end

--- Runs the server's /honor_points as the player.
---@param change string The points to add.
function TestHonorCommand:RunPoints(change)
    local command = self.mock.commands.honor_points
    self.mock.run(command.resource, command.handler, self.mock.serverId, {
        change,
    }, "/honor_points")
end

--- Reads the honor icon's level field.
---@return integer?
function TestHonorCommand:ReadState()
    return self.mock.get("RPGStatusIcons.HonorIcon.State")
end

--- Checks whether the honor HUD context is enabled.
---@return boolean
function TestHonorCommand:IsShown()
    return self.mock.hudContexts[self.mock.u32(self.mock.joaat("HUD_CTX_HONOR_SHOW"))] == true
end

function TestHonorCommand:test_lists_commands_when_given_no_arguments()
    local from = #self.mock.log

    self:RunHonor({})

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "/honor walk")
end

function TestHonorCommand:test_level_sets_and_shows_level()
    self:RunHonor({ "7" })

    lu.assertEquals(self:ReadState(), 7)
    lu.assertTrue(self:IsShown())
end

function TestHonorCommand:test_quiet_sets_level_without_showing_bar()
    self:RunHonor({ "quiet", "14" })

    lu.assertEquals(self:ReadState(), 14)
    lu.assertFalse(self:IsShown())
end

function TestHonorCommand:test_value_sets_level_for_value()
    self:RunHonor({ "value", "-100" })

    lu.assertEquals(self:ReadState(), 1)
end

function TestHonorCommand:test_value_prints_level()
    local from = #self.mock.log

    self:RunHonor({ "value", "-100" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "level 1")
end

function TestHonorCommand:test_walk_holds_bar_up_and_moves_icon()
    self:RunHonor({ "value", "-100" }, 4100)

    self:RunHonor({ "walk" }, 600 * 8)

    local state = self:ReadState()
    lu.assertTrue(self:IsShown())
    lu.assertTrue(state > 1 and state < 16)
end

function TestHonorCommand:test_walk_lets_bar_go_back_at_one_when_it_ends()
    self:RunHonor({ "value", "-100" }, 4100)

    self:RunHonor({ "walk" }, 600 * 8)
    self:RunHonor({}, 600 * 26)

    lu.assertFalse(self:IsShown())
    lu.assertEquals(self:ReadState(), 1)
end

function TestHonorCommand:test_hide_stops_walk()
    self:RunHonor({ "walk" }, 600 * 3)

    self:RunHonor({ "hide" }, 600 * 30)

    lu.assertFalse(self:IsShown())
end

function TestHonorCommand:test_show_holds_bar_up()
    self:RunHonor({ "show" }, 10000)

    lu.assertTrue(self:IsShown())
end

function TestHonorCommand:test_hide_hides_bar()
    self:RunHonor({ "show" }, 10000)

    self:RunHonor({ "hide" })

    lu.assertFalse(self:IsShown())
end

function TestHonorCommand:test_show_ends_after_time_given()
    self:RunHonor({ "show", "1000" }, 1100)

    lu.assertFalse(self:IsShown())
end

function TestHonorCommand:test_clear_gives_bar_back_middle_level()
    self:RunHonor({ "quiet", "14" })

    self:RunHonor({ "clear" })

    lu.assertEquals(self:ReadState(), 9)
end

function TestHonorCommand:test_honor_points_sets_level_from_total()
    local levels = {}

    for _, change in ipairs({ "50", "500", "-150" }) do
        self:RunPoints(change)
        levels[#levels + 1] = self:ReadState()
    end

    lu.assertEquals(levels, { 13, 16, 5 })
end

os.exit(lu.LuaUnit.run())
