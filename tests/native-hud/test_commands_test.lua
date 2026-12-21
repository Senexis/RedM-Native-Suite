-- Integration tests for native-hud's test commands, run against the mock:
-- /test_matchscreens switching the transitions flow block and its links, and
-- /test_bait's HUD contexts and fresh container

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

-- The transitions flow block /test_matchscreens variant switches to
local VARIANT_FLOW <const> = -434015292

TestHudMatchScreensCommand = {}

function TestHudMatchScreensCommand:setUp()
    self.mock = Hud.Start("hud-first")
    for _, arguments in ipairs({
        { "state" },
        { "central" },
        { "variant", tostring(VARIANT_FLOW) },
    }) do
        Fixture.RunCommand(self.mock, "test_matchscreens", arguments, 60)
    end
end

function TestHudMatchScreensCommand:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Runs /test_matchscreens order, then next transition.
function TestHudMatchScreensCommand:RunOrderAndNext()
    Fixture.RunCommand(self.mock, "test_matchscreens", { "order" }, 60)
    Fixture.RunCommand(self.mock, "test_matchscreens", { "next", "transition" }, 60)
end

function TestHudMatchScreensCommand:test_variant_switches_transitions_flow_block_order_enters()
    self:RunOrderAndNext()

    local flow = self.mock.flows[self.mock.u32(VARIANT_FLOW)]
    lu.assertEquals(flow.entered, Hud.HashOf(self.mock, "transition_root"))
end

function TestHudMatchScreensCommand:test_next_asks_for_next_link()
    self:RunOrderAndNext()

    lu.assertEquals(Hud.GetLastLink(self.mock, VARIANT_FLOW), Hud.HashOf(self.mock, "next"))
end

function TestHudMatchScreensCommand:test_order_takes_winner_screen_off_at_end()
    self:RunOrderAndNext()

    self.mock.ticks(10 * 60)

    lu.assertNil(Hud.GetTransitionMachine(self.mock, VARIANT_FLOW))
end

TestHudBaitCommand = {}

function TestHudBaitCommand:setUp()
    self.mock = Hud.Start("hud-first")
end

function TestHudBaitCommand:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestHudBaitCommand:test_context_enables_context_given()
    Fixture.RunCommand(self.mock, "test_bait", { "context", "HUD_CTX_IN_FISHING_MODE" })

    lu.assertTrue(Hud.IsContextOn(self.mock, "HUD_CTX_IN_FISHING_MODE"))
end

function TestHudBaitCommand:test_context_off_disables_it()
    Fixture.RunCommand(self.mock, "test_bait", { "context", "HUD_CTX_IN_FISHING_MODE" })

    Fixture.RunCommand(self.mock, "test_bait", { "context", "off" })

    lu.assertFalse(Hud.IsContextOn(self.mock, "HUD_CTX_IN_FISHING_MODE"))
end

function TestHudBaitCommand:test_fresh_writes_counter_into_new_container()
    Hud.Call(self.mock, "hud-first", function(api)
        local bait = api.GetBaitCounter()
        bait:SetName("Crayfish")
        bait:Show()
    end)

    Fixture.RunCommand(self.mock, "test_bait", { "fresh" })

    lu.assertEquals(self.mock.get("Fishing.LureName"), "Crayfish")
end

os.exit(lu.LuaUnit.run())
