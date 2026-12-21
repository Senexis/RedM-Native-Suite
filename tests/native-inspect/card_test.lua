-- Integration tests for native-inspect's card, run against the mock with two
-- consumer resources: every setter form, refusals, the fields each key writes,
-- the flow block and state machine it shows with, the HUD context, last-wins,
-- owners stopping, a core restart and the core stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-inspect"
local API <const> = "resources/native-inspect/client/api.lua"

-- The state machine the card's flow block runs
local MACHINE <const> = -813354801

-- The keys every shown card in these tests starts with
local SAMPLE <const> = {
    title = "Cattleman Revolver",
    damage = 40,
    damageMax = 90,
    damagePerfectCondition = 60,
    reloadTimePerfectCondition = 35,
    tip = "Weapon needs cleaning",
    condition = 55,
    conditionMax = 80,
}

--- Starts native-lib, native-inspect and the consumers "first" and "second".
---@return table Mock
local function startInspect()
    local Mock = Fixture.NewMock()
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its card and NativeInspect.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets the card and NativeInspect.
---@return any ... What body returns.
local function callCard(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeInspect", function(api)
        return body(api.GetCard(), api)
    end)
end

--- Sets the sample keys as "first" and shows the card, then runs frames.
---@param Mock table The mock.
local function showSample(Mock)
    callCard(Mock, "first", function(card)
        card:Update(SAMPLE)
        card:Show()
    end)
    Mock.ticks(3)
end

--- Reads one of the card's fields.
---@param Mock table The mock.
---@param name string The field, under ItemInspection.
---@return any
local function readField(Mock, name)
    return Mock.get("ItemInspection." .. name)
end

--- Checks whether the card's flow block is entered with its state machine.
---@param Mock table The mock.
---@return boolean
local function isUp(Mock)
    local flow = Mock.flows[Mock.u32(Mock.joaat("PM_FLOW_WEAPON_INSPECT"))]
    return flow ~= nil and flow.requested == true and flow.entered ~= nil and Mock.machines[Mock.u32(MACHINE)] ~= nil
end

--- Checks whether the inspect HUD context is enabled.
---@param Mock table The mock.
---@return boolean
local function isContextOn(Mock)
    return Mock.hudContexts[Mock.u32(Mock.joaat("HUD_CTX_INSPECT_ITEM"))] == true
end

TestInspectStart = {}

function TestInspectStart:setUp()
    self.mock = startInspect()
end

function TestInspectStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestInspectStart:test_runs_no_thread_when_started()
    local threads = self.mock.liveThreads("native-inspect")

    lu.assertEquals(threads, 0)
end

function TestInspectStart:test_writes_no_container_when_started()
    local container = self.mock.get("ItemInspection")

    lu.assertNil(container)
end

function TestInspectStart:test_requests_no_flow_block_when_started()
    local up = isUp(self.mock)

    lu.assertFalse(up)
end

TestInspectKeys = {}

function TestInspectKeys:setUp()
    self.mock = startInspect()
end

function TestInspectKeys:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestInspectKeys:test_GetCard_returns_one_handle()
    local same = Fixture.CallApi(self.mock, "first", "NativeInspect", function(api)
        return api.GetCard() == api.GetCard()
    end)

    lu.assertTrue(same)
end

function TestInspectKeys:test_SetTitle_returns_true_before_card_shows()
    local ok = callCard(self.mock, "first", function(card)
        return card:SetTitle("Cattleman Revolver")
    end)

    lu.assertTrue(ok)
end

function TestInspectKeys:test_Set_sets_keys_every_resource_reads()
    callCard(self.mock, "first", function(card)
        card:Set({ damage = 40, damageMax = 90 })
    end)

    local damageMax = callCard(self.mock, "second", function(card)
        return card:GetDamageMax()
    end)

    lu.assertEquals(damageMax, 90)
end

function TestInspectKeys:test_GetVisible_returns_true_by_default()
    local visible = callCard(self.mock, "second", function(card)
        return card:GetVisible()
    end)

    lu.assertTrue(visible)
end

function TestInspectKeys:test_GetRange_returns_zero_when_unset()
    local range = callCard(self.mock, "second", function(card)
        return card:GetRange()
    end)

    lu.assertEquals(range, 0)
end

TestInspectShow = {}

function TestInspectShow:setUp()
    self.mock = startInspect()
    callCard(self.mock, "first", function(card)
        card:SetTitle("Cattleman Revolver")
        card:Set({ damage = 40, damageMax = 90, damagePerfectCondition = 60 })
        card:Update({ tip = "Weapon needs cleaning", condition = 55 })
        card:SetConditionMax(80)
        card:SetReloadTimePerfectCondition(35)
    end)
end

function TestInspectShow:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Shows the card as "first", then runs frames.
---@return boolean ok What Show returns.
function TestInspectShow:Show()
    local ok = callCard(self.mock, "first", function(card)
        return card:Show()
    end)
    self.mock.ticks(3)
    return ok
end

function TestInspectShow:test_Show_returns_true()
    local ok = self:Show()

    lu.assertTrue(ok)
end

function TestInspectShow:test_Show_enters_flow_block_with_state_machine()
    self:Show()

    lu.assertTrue(isUp(self.mock))
end

function TestInspectShow:test_Show_enters_flow_block_at_zero()
    self:Show()

    local flow = self.mock.flows[self.mock.u32(self.mock.joaat("PM_FLOW_WEAPON_INSPECT"))]
    lu.assertEquals(flow.entered, 0)
end

function TestInspectShow:test_Show_enables_hud_context()
    self:Show()

    lu.assertTrue(isContextOn(self.mock))
end

function TestInspectShow:test_Show_writes_visible()
    self:Show()

    lu.assertTrue(readField(self.mock, "Visible"))
end

function TestInspectShow:test_Show_writes_title_as_text_key()
    self:Show()

    lu.assertEquals(self.mock.text(readField(self.mock, "itemLabel")), "Cattleman Revolver")
end

function TestInspectShow:test_Show_writes_tip()
    self:Show()

    lu.assertEquals(readField(self.mock, "tipText"), "Weapon needs cleaning")
end

function TestInspectShow:test_Show_writes_bars_as_floats()
    self:Show()

    lu.assertEquals(readField(self.mock, "stats.damage"), 40.0)
    lu.assertEquals(math.type(readField(self.mock, "stats.damage")), "float")
end

function TestInspectShow:test_Show_writes_each_bar_set()
    self:Show()

    lu.assertEquals(readField(self.mock, "stats.damageMax"), 90.0)
    lu.assertEquals(readField(self.mock, "stats.damagePerfectCondition"), 60.0)
    lu.assertEquals(readField(self.mock, "stats.reloadTimePerfectCondition"), 35.0)
    lu.assertEquals(readField(self.mock, "stats.condition"), 55.0)
    lu.assertEquals(readField(self.mock, "stats.conditionMax"), 80.0)
end

function TestInspectShow:test_Show_writes_zero_for_unset_bar()
    self:Show()

    lu.assertEquals(readField(self.mock, "stats.range"), 0.0)
end

function TestInspectShow:test_IsShown_returns_true_to_every_resource()
    self:Show()

    local shown = callCard(self.mock, "second", function(card)
        return card:IsShown()
    end)

    lu.assertTrue(shown)
end

function TestInspectShow:test_SetAccuracy_writes_at_once_when_card_shows()
    self:Show()

    callCard(self.mock, "second", function(card)
        card:SetAccuracy(75)
    end)

    lu.assertEquals(readField(self.mock, "stats.accuracy"), 75.0)
end

function TestInspectShow:test_SetVisible_hides_panel_when_false()
    self:Show()

    callCard(self.mock, "first", function(card)
        card:SetVisible(false)
    end)

    lu.assertFalse(readField(self.mock, "Visible"))
end

function TestInspectShow:test_SetVisible_shows_panel_again_when_nil()
    self:Show()
    callCard(self.mock, "first", function(card)
        card:SetVisible(false)
    end)

    callCard(self.mock, "first", function(card)
        card:SetVisible(nil)
    end)

    lu.assertTrue(readField(self.mock, "Visible"))
end

TestInspectValues = {}

function TestInspectValues:setUp()
    self.mock = startInspect()
    showSample(self.mock)
end

function TestInspectValues:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestInspectValues:test_SetDamage_refuses_bar_above_hundred()
    local ok = callCard(self.mock, "first", function(card)
        return card:SetDamage(101)
    end)

    lu.assertFalse(ok)
end

function TestInspectValues:test_SetDamage_warns_when_refused()
    local from = #self.mock.log

    callCard(self.mock, "first", function(card)
        card:SetDamage(101)
    end)

    lu.assertTrue(#self.mock.log > from)
end

function TestInspectValues:test_SetRange_refuses_bar_below_zero()
    local ok = callCard(self.mock, "first", function(card)
        return card:SetRange(-1)
    end)

    lu.assertFalse(ok)
end

function TestInspectValues:test_SetCondition_refuses_value_that_is_not_number()
    local ok = callCard(self.mock, "first", function(card)
        return card:SetCondition("full")
    end)

    lu.assertFalse(ok)
end

function TestInspectValues:test_SetVisible_refuses_value_that_is_not_boolean()
    local ok = callCard(self.mock, "first", function(card)
        return card:SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestInspectValues:test_Set_refuses_perfect_condition_of_condition_bar()
    local ok = callCard(self.mock, "first", function(card)
        return card:Set("conditionPerfectCondition", 50)
    end)

    lu.assertFalse(ok)
end

function TestInspectValues:test_Update_returns_false_when_any_key_is_refused()
    local ok = callCard(self.mock, "first", function(card)
        return card:Update({ damage = 50, fireRate = 200 })
    end)

    lu.assertFalse(ok)
end

function TestInspectValues:test_Update_leaves_refused_key_unchanged()
    callCard(self.mock, "first", function(card)
        card:Update({ damage = 50, fireRate = 200 })
    end)

    lu.assertEquals(readField(self.mock, "stats.fireRate"), 0.0)
end

function TestInspectValues:test_Update_writes_other_keys_when_one_is_refused()
    callCard(self.mock, "first", function(card)
        card:Update({ damage = 50, fireRate = 200 })
    end)

    lu.assertEquals(readField(self.mock, "stats.damage"), 50.0)
end

function TestInspectValues:test_Update_blanks_tip_when_value_is_unset()
    callCard(self.mock, "first", function(card, api)
        card:Update({ tip = api.unset })
    end)

    lu.assertEquals(readField(self.mock, "tipText"), "")
end

function TestInspectValues:test_SetTip_writes_game_text_as_string()
    self.mock.globals.AddTextEntry("WEAPON_STAT_DAMAGE", "Damage")

    callCard(self.mock, "first", function(card)
        card:SetTip({ __nativeGameText = "WEAPON_STAT_DAMAGE" })
    end)

    lu.assertEquals(readField(self.mock, "tipText"), "Damage")
end

TestInspectHide = {}

function TestInspectHide:setUp()
    self.mock = startInspect()
    showSample(self.mock)
end

function TestInspectHide:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Hides the card as "second", then runs frames.
function TestInspectHide:Hide()
    callCard(self.mock, "second", function(card)
        card:Hide()
    end)
    self.mock.ticks(2)
end

function TestInspectHide:test_Hide_releases_flow_block_and_state_machine()
    self:Hide()

    lu.assertFalse(isUp(self.mock))
end

function TestInspectHide:test_Hide_removes_container()
    self:Hide()

    lu.assertNil(self.mock.get("ItemInspection"))
end

function TestInspectHide:test_Hide_disables_hud_context()
    self:Hide()

    lu.assertFalse(isContextOn(self.mock))
end

TestInspectFlowLoad = {}

function TestInspectFlowLoad:setUp()
    self.mock = startInspect()
    -- A flow block that never loads
    self.mock.flowLoadFrames = 100000
end

function TestInspectFlowLoad:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Shows the card as "first", then runs the frames of 5.2 seconds.
function TestInspectFlowLoad:ShowAndWait()
    callCard(self.mock, "first", function(card)
        card:Show()
    end)
    self.mock.ticks(math.ceil(5200 / 16))
end

function TestInspectFlowLoad:test_Show_warns_when_flow_block_does_not_load()
    local from = #self.mock.log

    self:ShowAndWait()

    lu.assertTrue(#self.mock.log > from)
end

function TestInspectFlowLoad:test_Show_gives_up_when_flow_block_does_not_load()
    self:ShowAndWait()

    local shown = callCard(self.mock, "first", function(card)
        return card:IsShown()
    end)

    lu.assertFalse(shown)
end

TestInspectOwners = {}

function TestInspectOwners:setUp()
    self.mock = startInspect()
    showSample(self.mock)
    callCard(self.mock, "second", function(card)
        card:SetDamage(10)
    end)
end

function TestInspectOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestInspectOwners:test_writes_value_of_last_resource_to_set_key()
    local damage = readField(self.mock, "stats.damage")

    lu.assertEquals(damage, 10.0)
end

function TestInspectOwners:test_gives_keys_back_when_owner_stops()
    self.mock.stop("second")

    lu.assertEquals(readField(self.mock, "stats.damage"), 0.0)
end

function TestInspectOwners:test_keeps_other_owners_keys_when_owner_stops()
    self.mock.stop("second")

    lu.assertEquals(self.mock.text(readField(self.mock, "itemLabel")), "Cattleman Revolver")
end

function TestInspectOwners:test_keeps_card_another_resource_showed_when_owner_stops()
    self.mock.stop("second")

    lu.assertTrue(isUp(self.mock))
end

function TestInspectOwners:test_hides_card_when_core_stops()
    self.mock.stop("native-inspect")

    lu.assertFalse(isUp(self.mock))
end

function TestInspectOwners:test_disables_hud_context_when_core_stops()
    self.mock.stop("native-inspect")

    lu.assertFalse(isContextOn(self.mock))
end

function TestInspectOwners:test_shows_card_with_keys_again_when_core_restarts()
    self.mock.stop("native-inspect")

    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(4)

    lu.assertTrue(isUp(self.mock))
    lu.assertEquals(self.mock.text(readField(self.mock, "itemLabel")), "Cattleman Revolver")
end

function TestInspectOwners:test_hides_card_when_resource_that_showed_it_stops()
    self.mock.stop("first")
    self.mock.ticks(2)

    lu.assertFalse(isUp(self.mock))
end

os.exit(lu.LuaUnit.run())
