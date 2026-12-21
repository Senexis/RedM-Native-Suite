-- Integration tests for native-hud's bait counter, run against the mock with
-- consumers: its keys, show and hide, its HUD context, refused keys, the
-- resources that set it stopping and native-hud restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

-- The fishing HUD context the counter shows in
local CONTEXT <const> = "HUD_CTX_FISHING"

TestHudBait = {}

function TestHudBait:setUp()
    self.mock = Hud.Start("hud-first", "hud-angler")
    self.bait = Hud.Call(self.mock, "hud-first", function(api)
        return api.GetBaitCounter()
    end)
end

function TestHudBait:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as hud-first, with the bait counter.
---@param body function Gets the counter and NativeHud.
---@return any ... What body returns.
function TestHudBait:CallBait(body)
    return Hud.Call(self.mock, "hud-first", function(api)
        return body(self.bait, api)
    end)
end

--- Names the counter "Bread Bait" with 12 left and shows it.
function TestHudBait:ShowBread()
    self:CallBait(function(bait)
        bait:Set({ name = "Bread Bait", count = 12 })
        bait:Show()
    end)
end

function TestHudBait:test_GetBaitCounter_returns_handle()
    lu.assertNotNil(self.bait)
end

function TestHudBait:test_writes_nothing_before_it_shows()
    lu.assertNil(self.mock.get("Fishing.LureName"))
end

function TestHudBait:test_Show_enables_fishing_hud_context()
    self:ShowBread()

    lu.assertTrue(Hud.IsContextOn(self.mock, CONTEXT))
end

function TestHudBait:test_Show_writes_visible_true_by_default()
    self:ShowBread()

    lu.assertTrue(self.mock.get("Fishing.BaitCounter.isVisible"))
end

function TestHudBait:test_Show_writes_name()
    self:ShowBread()

    lu.assertEquals(self.mock.get("Fishing.LureName"), "Bread Bait")
end

function TestHudBait:test_Show_writes_count_as_text()
    self:ShowBread()

    lu.assertEquals(self.mock.get("Fishing.LureCount"), "12")
end

function TestHudBait:test_Show_uses_bobber_icon_by_default()
    self:ShowBread()

    lu.assertEquals(Hud.BaitIcon(self.mock), Hud.HashOf(self.mock, "FISHING_TYPE_BOBBER"))
end

function TestHudBait:test_SetCount_writes_at_once_while_shown()
    self:ShowBread()

    self:CallBait(function(bait)
        bait:SetCount(11)
    end)

    lu.assertEquals(self.mock.get("Fishing.LureCount"), "11")
end

function TestHudBait:test_SetIcon_writes_texture()
    self:ShowBread()

    self:CallBait(function(bait)
        bait:SetIcon("FISHING_TYPE_LURE")
    end)

    lu.assertEquals(Hud.BaitIcon(self.mock), Hud.HashOf(self.mock, "FISHING_TYPE_LURE"))
end

function TestHudBait:test_Set_visible_false_writes_isVisible()
    self:ShowBread()

    self:CallBait(function(bait)
        bait:Set("visible", false)
    end)

    lu.assertFalse(self.mock.get("Fishing.BaitCounter.isVisible"))
end

function TestHudBait:test_GetCount_reads_key()
    self:ShowBread()

    local count = self:CallBait(function(bait)
        bait:SetCount(11)
        return bait:GetCount()
    end)

    lu.assertEquals(count, 11)
end

function TestHudBait:test_unset_gives_count_back_to_empty()
    self:ShowBread()

    self:CallBait(function(bait, api)
        bait:Update({ count = api.unset })
    end)

    lu.assertEquals(self.mock.get("Fishing.LureCount"), "")
end

function TestHudBait:test_unset_gives_visible_back_to_true()
    self:ShowBread()
    self:CallBait(function(bait)
        bait:Set("visible", false)
    end)

    self:CallBait(function(bait, api)
        bait:Update({ visible = api.unset })
    end)

    lu.assertTrue(self.mock.get("Fishing.BaitCounter.isVisible"))
end

function TestHudBait:test_Set_refuses_unknown_key()
    local set = self:CallBait(function(bait)
        return bait:Set("colour", 1)
    end)

    lu.assertFalse(set)
end

function TestHudBait:test_Set_warns_when_key_is_refused()
    self:CallBait(function(bait)
        bait:Set("colour", 1)
    end)

    lu.assertTrue(Hud.HasLogged(self.mock, 0, "refused"))
end

function TestHudBait:test_SetVisible_refuses_wrong_value()
    local set = self:CallBait(function(bait)
        return bait:SetVisible("yes")
    end)

    lu.assertFalse(set)
end

function TestHudBait:test_SetName_refuses_value_that_is_not_text()
    local set = self:CallBait(function(bait)
        return bait:SetName({})
    end)

    lu.assertFalse(set)
end

function TestHudBait:test_Hide_disables_fishing_hud_context()
    self:ShowBread()

    self:CallBait(function(bait)
        bait:Hide()
    end)

    lu.assertFalse(Hud.IsContextOn(self.mock, CONTEXT))
end

function TestHudBait:test_IsShown_returns_false_after_Hide()
    self:ShowBread()

    local shown = self:CallBait(function(bait)
        bait:Hide()
        return bait:IsShown()
    end)

    lu.assertFalse(shown)
end

--- Shows the counter as hud-angler, named "Corn Bait", after hud-first's.
function TestHudBait:ShowCorn()
    self:ShowBread()
    self:CallBait(function(bait)
        bait:Hide()
    end)
    Hud.Call(self.mock, "hud-angler", function(api)
        local counter = api.GetBaitCounter()
        counter:SetName("Corn Bait")
        counter:Show()
    end)
end

function TestHudBait:test_writes_key_last_resource_set()
    self:ShowCorn()

    lu.assertEquals(self.mock.get("Fishing.LureName"), "Corn Bait")
end

function TestHudBait:test_Show_from_another_resource_shows_counter()
    self:ShowCorn()

    lu.assertTrue(Hud.IsContextOn(self.mock, CONTEXT))
end

function TestHudBait:test_hides_counter_when_resource_that_showed_it_stops()
    self:ShowCorn()

    self.mock.stop("hud-angler")

    lu.assertFalse(Hud.IsContextOn(self.mock, CONTEXT))
end

function TestHudBait:test_gives_stopped_resource_keys_their_defaults()
    self:ShowCorn()

    self.mock.stop("hud-angler")

    lu.assertEquals(
        self:CallBait(function(bait)
            return bait:GetName()
        end),
        ""
    )
end

TestHudBaitRestart = {}

function TestHudBaitRestart:setUp()
    self.mock = Hud.Start("hud-first")
    Hud.Call(self.mock, "hud-first", function(api)
        local bait = api.GetBaitCounter()
        bait:SetName("Cheese Bait")
        bait:Show()
    end)
    self.mock.stop("native-hud")
end

function TestHudBaitRestart:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestHudBaitRestart:test_hides_counter_when_native_hud_stops()
    lu.assertFalse(Hud.IsContextOn(self.mock, CONTEXT))
end

function TestHudBaitRestart:test_gives_keys_again_when_native_hud_restarts()
    Fixture.StartResource(self.mock, Hud.CORE)
    self.mock.ticks(10)

    lu.assertEquals(self.mock.get("Fishing.LureName"), "Cheese Bait")
end

function TestHudBaitRestart:test_shows_counter_again_when_native_hud_restarts()
    Fixture.StartResource(self.mock, Hud.CORE)
    self.mock.ticks(10)

    lu.assertTrue(Hud.IsContextOn(self.mock, CONTEXT))
end

os.exit(lu.LuaUnit.run())
