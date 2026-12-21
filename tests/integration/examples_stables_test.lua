-- Integration tests for example-stables, run against the mock with
-- native-shop: horses switched between stats and info by the game's own Info
-- prompt, buying one, and provisions

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

TestStables = {}

function TestStables:setUp()
    World = Examples.Start({ "example-stables" })
    Mock = World.Mock
    self.mock = Mock
    World.Open("stables")
end

function TestStables:tearDown()
    World.Close("example-stables")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Opens one of the main menu's rows.
---@param row integer 0 for horses, 1 for provisions.
local function openRow(row)
    World.Focus(row)
    World.Press("select")
    Mock.ticks(6)
end

function TestStables.test_horses_menu_lists_three()
    openRow(0)

    lu.assertEquals(Mock.player.title(), "STABLES")
    lu.assertEquals(Mock.shopApp.size, 3)
end

function TestStables.test_gold_price_offers_use_gold_and_info()
    openRow(0)

    World.Focus(1)

    lu.assertEquals(World.GetPromptLabel("toggle"), "Use Gold")
    lu.assertEquals(World.GetPromptLabel("info"), "Info")
end

function TestStables.test_info_switches_to_stats_label()
    openRow(0)
    World.Focus(1)

    World.Press("info")

    lu.assertEquals(World.GetPromptLabel("info"), "Stats")
end

function TestStables.test_other_horse_shows_info_label_and_horse_view()
    openRow(0)
    World.Focus(1)
    World.Press("info")

    World.Focus(2)

    lu.assertEquals(World.GetPromptLabel("info"), "Info")
    lu.assertNotNil(World.Get("Scene.AltHorseStats"))
end

function TestStables.test_buying_horse_shows_owned()
    openRow(0)
    World.Focus(1)
    World.Press("info")
    World.Focus(2)

    World.Press("select")

    lu.assertEquals(World.GetPriceText(), "Owned")
end

function TestStables.test_provision_tooltip_counts_none_bought()
    openRow(1)

    World.Focus(0)

    lu.assertEquals(World.GetTooltip(), "None bought yet")
end

function TestStables.test_buying_provision_shows_result()
    openRow(1)
    World.Focus(0)

    World.Press("select")

    lu.assertEquals(World.GetTooltip(), "Bought")
end

function TestStables.test_refocusing_bought_provision_logs_no_problem()
    openRow(1)
    World.Focus(0)
    World.Press("select")

    World.Focus(1)
    World.Focus(0)
    Mock.ticks(4)

    Examples.AssertClean(Mock)
end

os.exit(lu.LuaUnit.run())
