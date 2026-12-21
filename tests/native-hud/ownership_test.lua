-- Integration tests for who owns native-hud's HUD, run against the mock with
-- two consumers: a HUD replaced by another resource's, its stale handle, Hide
-- leaving another resource's HUD, and an owner stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

TestHudOwnership = {}

function TestHudOwnership:setUp()
    self.mock = Hud.Start()
    self.hud = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show({ layout = "timer", timer = { text = "A" } })
    end)
    self.mock.ticks(10)
    self.mock.run("hud-first", function()
        self.mock.resources["hud-first"].env.AddEventHandler("native-hud:replaced", function(owner, by)
            self.replaced = { owner, by }
        end)
    end)
end

function TestHudOwnership:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Shows hud-second's HUD over hud-first's.
---@return table hud hud-second's HUD.
function TestHudOwnership:ShowSecond()
    local other = Hud.Call(self.mock, "hud-second", function(api)
        return api.Show({ layout = "timerScores", timer = { text = "B" } })
    end)
    self.mock.ticks(10)
    return other
end

function TestHudOwnership:test_tells_replaced_hud_owner_who_replaced_it()
    self:ShowSecond()

    lu.assertEquals(self.replaced, { "hud-first", "hud-second" })
end

function TestHudOwnership:test_Update_returns_false_when_hud_was_replaced()
    self:ShowSecond()

    local updated = Hud.Call(self.mock, "hud-first", function()
        return self.hud:Update({ timer = { text = "A" } })
    end)

    lu.assertFalse(updated)
end

function TestHudOwnership:test_Update_writes_nothing_when_hud_was_replaced()
    self:ShowSecond()

    Hud.Call(self.mock, "hud-first", function()
        self.hud:Update({ timer = { text = "A" } })
    end)

    lu.assertEquals(Hud.Field(self.mock, "timerString"), "B")
end

function TestHudOwnership:test_Hide_leaves_other_resource_hud()
    local other = self:ShowSecond()

    Hud.Call(self.mock, "hud-first", function(api)
        api.Hide()
    end)
    self.mock.ticks(10)

    lu.assertTrue(Hud.Call(self.mock, "hud-second", function()
        return other:IsShown()
    end))
end

function TestHudOwnership:test_hides_hud_when_owner_stops()
    self:ShowSecond()

    self.mock.stop("hud-second")
    self.mock.ticks(10)

    lu.assertFalse(Hud.Field(self.mock, "isVisible"))
end

function TestHudOwnership:test_leaves_flow_when_owner_stops()
    self:ShowSecond()

    self.mock.stop("hud-second")
    self.mock.ticks(10)

    lu.assertFalse(Hud.HasMachine(self.mock))
end

os.exit(lu.LuaUnit.run())
