-- Integration tests for native-tithing's panel, run against the mock with two
-- consumer resources: the fields it writes, the supply line, money, merging,
-- refusals, the HUD context, ownership and the core stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-tithing"
local API <const> = "resources/native-tithing/client/api.lua"

-- A panel with every key, and the supply line it writes
local SAMPLE <const> = {
    text = "Camp Supplies",
    supplies = { health = "COLOR_RED", ammo = true, food = "COLOR_YELLOW" },
    campFunds = 1680,
    playerCash = 50.27,
}
local SAMPLE_LINE <const> = "Camp Supplies ~COLOR_RED~~BLIP_SUPPLY_ICON_HEALTH~~COLOR_WHITE~~BLIP_SUPPLY_ICON_AMMO~~COLOR_YELLOW~~BLIP_SUPPLY_ICON_FOOD~"

--- Starts native-lib, native-tithing in debug mode and the consumers "first"
--- and "second".
---@return table Mock
local function startTithing()
    local Mock = Fixture.NewMock()
    Mock.convars.native_tithing_debug = "1"
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    return Mock
end

--- Calls body as a consumer, with its NativeTithing.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeTithing.
---@return any ... What body returns.
local function callTithing(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeTithing", body)
end

--- Shows a panel as a consumer.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param definition table The panel's keys.
---@return table panel
local function show(Mock, resource, definition)
    return callTithing(Mock, resource, function(api)
        return api.Show(definition)
    end)
end

--- Reads an amount the panel shows, as "dollars.cents".
---@param Mock table The mock.
---@param container string "CampFunds" or "PlayerCash".
---@return string
local function readMoney(Mock, container)
    local dollars = Mock.get(("Tithing.%s.dollars"):format(container))
    local cents = Mock.get(("Tithing.%s.cents"):format(container))
    return ("%s.%02d"):format(tostring(dollars), cents or -1)
end

--- Checks whether the tithing HUD context is enabled.
---@param Mock table The mock.
---@return boolean
local function isContextOn(Mock)
    return Mock.hudContexts[Mock.u32(Mock.joaat("HUD_CTX_TITHING"))] == true
end

TestTithingShow = {}

function TestTithingShow:setUp()
    self.mock = startTithing()
end

function TestTithingShow:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestTithingShow:test_Show_returns_panel()
    local panel = show(self.mock, "first", SAMPLE)

    lu.assertNotNil(panel)
end

function TestTithingShow:test_Show_writes_text_then_icons_in_game_order()
    show(self.mock, "first", SAMPLE)

    lu.assertEquals(self.mock.get("Tithing.Supplies"), SAMPLE_LINE)
end

function TestTithingShow:test_Show_splits_camp_funds_into_dollars_and_cents()
    show(self.mock, "first", SAMPLE)

    lu.assertEquals(readMoney(self.mock, "CampFunds"), "1680.00")
end

function TestTithingShow:test_Show_splits_player_cash_into_dollars_and_cents()
    show(self.mock, "first", SAMPLE)

    lu.assertEquals(readMoney(self.mock, "PlayerCash"), "50.27")
end

function TestTithingShow:test_Show_enables_hud_context()
    show(self.mock, "first", SAMPLE)

    lu.assertTrue(isContextOn(self.mock))
end

function TestTithingShow:test_Show_prints_no_warning_when_panel_is_valid()
    local from = #self.mock.log

    show(self.mock, "first", SAMPLE)

    Fixture.AssertNoWarnings(self.mock, from)
end

function TestTithingShow:test_IsShown_returns_true_when_panel_shows()
    local panel = show(self.mock, "first", SAMPLE)

    local shown = callTithing(self.mock, "first", function(api)
        return api.IsShown() and panel:IsShown()
    end)

    lu.assertTrue(shown)
end

TestTithingPanel = {}

function TestTithingPanel:setUp()
    self.mock = startTithing()
    self.panel = show(self.mock, "first", SAMPLE)
end

function TestTithingPanel:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as "first", with its panel and NativeTithing.
---@param body function Gets the panel and NativeTithing.
---@return any ... What body returns.
function TestTithingPanel:CallOnPanel(body)
    return callTithing(self.mock, "first", function(api)
        return body(self.panel, api)
    end)
end

function TestTithingPanel:test_SetSupplies_shows_color_given()
    self:CallOnPanel(function(panel)
        panel:SetSupplies({ health = "COLOR_YELLOW" })
    end)

    lu.assertStrContains(self.mock.get("Tithing.Supplies"), "~COLOR_YELLOW~~BLIP_SUPPLY_ICON_HEALTH~")
end

function TestTithingPanel:test_GetSupplies_returns_colors_set()
    self:CallOnPanel(function(panel)
        panel:SetSupplies({ health = "COLOR_YELLOW" })
    end)

    local color = self:CallOnPanel(function(panel)
        return panel:GetSupplies().health
    end)

    lu.assertEquals(color, "COLOR_YELLOW")
end

function TestTithingPanel:test_SetCampFunds_shows_two_cent_digits()
    self:CallOnPanel(function(panel)
        panel:SetCampFunds(16.8)
    end)

    lu.assertEquals(readMoney(self.mock, "CampFunds"), "16.80")
end

function TestTithingPanel:test_SetPlayerCash_rounds_to_nearest_cent()
    self:CallOnPanel(function(panel)
        panel:SetPlayerCash(0.055)
    end)

    lu.assertEquals(readMoney(self.mock, "PlayerCash"), "0.06")
end

function TestTithingPanel:test_SetSupplies_merges_by_supply_when_false_hides_one()
    self:CallOnPanel(function(panel)
        panel:SetSupplies({ ammo = false })
    end)

    lu.assertEquals(self.mock.get("Tithing.Supplies"), "Camp Supplies ~COLOR_RED~~BLIP_SUPPLY_ICON_HEALTH~~COLOR_YELLOW~~BLIP_SUPPLY_ICON_FOOD~")
end

function TestTithingPanel:test_SetText_leaves_only_icons_when_text_is_nil()
    self:CallOnPanel(function(panel)
        panel:SetText(nil)
    end)

    lu.assertEquals(self.mock.get("Tithing.Supplies"), "~COLOR_RED~~BLIP_SUPPLY_ICON_HEALTH~~COLOR_WHITE~~BLIP_SUPPLY_ICON_AMMO~~COLOR_YELLOW~~BLIP_SUPPLY_ICON_FOOD~")
end

function TestTithingPanel:test_Update_hides_every_icon_and_shows_number_as_text()
    self:CallOnPanel(function(panel)
        panel:Update({ supplies = false, text = 25 })
    end)

    lu.assertEquals(self.mock.get("Tithing.Supplies"), "25")
end

function TestTithingPanel:test_SetText_shows_game_text_when_given_game_text()
    self:CallOnPanel(function(panel, api)
        panel:Update({ supplies = false })
        panel:SetText(api.GetGameText("CAMP_INFO_SUPPLIES"))
    end)

    lu.assertEquals(self.mock.get("Tithing.Supplies"), self.mock.globals.GetStringFromHashKey("CAMP_INFO_SUPPLIES"))
end

function TestTithingPanel:test_Update_keeps_keys_left_out()
    self:CallOnPanel(function(panel)
        panel:Update({ text = "Other" })
    end)

    lu.assertEquals(readMoney(self.mock, "CampFunds"), "1680.00")
end

function TestTithingPanel:test_Update_shows_zero_when_camp_funds_is_false()
    self:CallOnPanel(function(panel)
        panel:Update({ campFunds = false })
    end)

    lu.assertEquals(readMoney(self.mock, "CampFunds"), "0.00")
end

function TestTithingPanel:test_Show_writes_dollar_sign_before_each_amount()
    local signs = {
        self.mock.get("Tithing.CampFunds.sign"),
        self.mock.get("Tithing.PlayerCash.sign"),
    }

    lu.assertEquals(signs, { "$", "$" })
end

function TestTithingPanel:test_SetCampFundsSign_replaces_dollar_sign()
    self:CallOnPanel(function(panel)
        panel:SetCampFundsSign("-")
    end)

    lu.assertEquals(self.mock.get("Tithing.CampFunds.sign"), "-")
    lu.assertEquals(self.mock.get("Tithing.PlayerCash.sign"), "$")
end

function TestTithingPanel:test_SetPlayerCashSign_gives_dollar_sign_back_when_nil()
    self:CallOnPanel(function(panel)
        panel:SetPlayerCashSign("-")
    end)

    self:CallOnPanel(function(panel)
        panel:SetPlayerCashSign(nil)
    end)

    lu.assertEquals(self.mock.get("Tithing.PlayerCash.sign"), "$")
end

function TestTithingPanel:test_Update_warns_and_keeps_sign_when_not_text()
    self:CallOnPanel(function(panel)
        panel:SetCampFundsSign("-")
    end)
    local from = #self.mock.log

    self:CallOnPanel(function(panel)
        panel:Update({ campFundsSign = {} })
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "campFundsSign")
    lu.assertEquals(self.mock.get("Tithing.CampFunds.sign"), "-")
end

function TestTithingPanel:test_Update_writes_no_field_when_nothing_changes()
    self:CallOnPanel(function(panel)
        panel:Update({ playerCash = 0.055, campFunds = false })
    end)
    local writes = self.mock.writes

    self:CallOnPanel(function(panel)
        panel:Update({ playerCash = 0.055, campFunds = 0 })
    end)

    lu.assertEquals(self.mock.writes, writes)
end

function TestTithingPanel:test_Update_shows_zero_when_amount_is_negative()
    self:CallOnPanel(function(panel)
        panel:Update({ campFunds = -5 })
    end)

    lu.assertEquals(readMoney(self.mock, "CampFunds"), "0.00")
end

function TestTithingPanel:test_Update_shows_zero_when_amount_is_not_number()
    self:CallOnPanel(function(panel)
        panel:Update({ playerCash = "lots" })
    end)

    lu.assertEquals(readMoney(self.mock, "PlayerCash"), "0.00")
end

function TestTithingPanel:test_Update_warns_naming_keys_when_amounts_are_bad()
    local from = #self.mock.log

    self:CallOnPanel(function(panel)
        panel:Update({ campFunds = -5, playerCash = "lots" })
    end)

    local log = Fixture.GetLogSince(self.mock, from)
    lu.assertStrContains(log, "campFunds")
    lu.assertStrContains(log, "playerCash")
end

function TestTithingPanel:test_Update_warns_when_supply_is_unknown()
    local from = #self.mock.log

    self:CallOnPanel(function(panel)
        panel:Update({ supplies = { water = true } })
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "water")
end

function TestTithingPanel:test_Update_warns_when_supply_is_not_color_name()
    local from = #self.mock.log

    self:CallOnPanel(function(panel)
        panel:Update({ supplies = { food = 50 } })
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "food")
end

function TestTithingPanel:test_Update_warns_when_key_is_unknown()
    local from = #self.mock.log

    self:CallOnPanel(function(panel)
        panel:Update({ color = "red" })
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "color")
end

function TestTithingPanel:test_Update_keeps_supply_when_value_is_refused()
    self:CallOnPanel(function(panel)
        panel:Update({ supplies = false })
    end)

    self:CallOnPanel(function(panel)
        panel:Update({ supplies = { water = true, food = 50 } })
    end)

    lu.assertNotStrContains(self.mock.get("Tithing.Supplies"), "BLIP_SUPPLY_ICON_FOOD")
end

function TestTithingPanel:test_Set_sets_key_when_given_key_and_value()
    local text = self:CallOnPanel(function(panel)
        panel:Set("text", "One")
        return panel:GetText()
    end)

    lu.assertEquals(text, "One")
end

function TestTithingPanel:test_Set_sets_several_keys_when_given_table()
    local text, funds = self:CallOnPanel(function(panel)
        panel:Set({ text = "Two", campFunds = 3 })
        return panel:Get("text"), panel:GetCampFunds()
    end)

    lu.assertEquals(text, "Two")
    lu.assertEquals(funds, 3)
end

function TestTithingPanel:test_Update_clears_key_when_value_is_unset()
    local text = self:CallOnPanel(function(panel, api)
        panel:Update({ text = api.unset })
        return panel:GetText()
    end)

    lu.assertNil(text)
end

function TestTithingPanel:test_Set_clears_key_when_value_is_nil()
    local funds = self:CallOnPanel(function(panel)
        panel:Set("campFunds", nil)
        return panel:GetCampFunds()
    end)

    lu.assertEquals(funds, 0)
end

TestTithingOwnership = {}

function TestTithingOwnership:setUp()
    self.mock = startTithing()
    self.firstPanel = show(self.mock, "first", SAMPLE)
end

function TestTithingOwnership:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestTithingOwnership:test_Show_replaces_panel_of_another_resource()
    show(self.mock, "second", { text = "Second", campFunds = 1, playerCash = 2 })

    lu.assertEquals(self.mock.get("Tithing.Supplies"), "Second")
    lu.assertEquals(readMoney(self.mock, "CampFunds"), "1.00")
end

function TestTithingOwnership:test_Show_fires_replaced_event_naming_both_owners()
    local replaced = {}
    self.mock.run("second", function()
        self.mock.globals.AddEventHandler("native-tithing:replaced", function(previous, owner)
            replaced[#replaced + 1] = previous .. ">" .. owner
        end)
    end)

    show(self.mock, "second", { text = "Second" })

    lu.assertEquals(replaced, { "first>second" })
end

function TestTithingOwnership:test_replaced_panel_returns_false_and_writes_nothing()
    show(self.mock, "second", { text = "Second" })

    local ok = callTithing(self.mock, "first", function()
        return self.firstPanel:SetText("Stale")
    end)

    lu.assertFalse(ok)
    lu.assertEquals(self.mock.get("Tithing.Supplies"), "Second")
end

function TestTithingOwnership:test_replaced_panel_warns_when_called()
    show(self.mock, "second", { text = "Second" })
    local from = #self.mock.log

    callTithing(self.mock, "first", function()
        self.firstPanel:SetText("Stale")
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "hidden or replaced")
end

function TestTithingOwnership:test_Hide_leaves_panel_of_another_resource()
    show(self.mock, "second", { text = "Second" })

    local ok = callTithing(self.mock, "first", function(api)
        return api.Hide()
    end)

    lu.assertFalse(ok)
    lu.assertTrue(isContextOn(self.mock))
end

function TestTithingOwnership:test_Hide_returns_true_and_disables_hud_context()
    local ok = callTithing(self.mock, "first", function()
        return self.firstPanel:Hide()
    end)

    lu.assertTrue(ok)
    lu.assertFalse(isContextOn(self.mock))
end

function TestTithingOwnership:test_IsShown_returns_false_when_panel_is_hidden()
    callTithing(self.mock, "first", function()
        self.firstPanel:Hide()
    end)

    local shown = callTithing(self.mock, "first", function()
        return self.firstPanel:IsShown()
    end)

    lu.assertFalse(shown)
end

function TestTithingOwnership:test_hides_panel_when_its_resource_stops()
    self.mock.stop("first")

    local shown = callTithing(self.mock, "second", function(api)
        return api.IsShown()
    end)

    lu.assertFalse(shown)
    lu.assertFalse(isContextOn(self.mock))
end

function TestTithingOwnership:test_Show_enables_no_context_when_config_leaves_it()
    callTithing(self.mock, "first", function(api)
        api.Hide()
    end)
    -- config.lua's setting, in the core's environment as config.lua sets it
    self.mock.resources["native-tithing"].env.NativeTithing.Config.hudContext = false

    show(self.mock, "first", { text = "No context" })

    lu.assertFalse(isContextOn(self.mock))
end

TestTithingCoreStop = {}

function TestTithingCoreStop:setUp()
    self.mock = startTithing()
    show(self.mock, "first", SAMPLE)
end

function TestTithingCoreStop:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestTithingCoreStop:test_disables_hud_context_when_core_stops()
    self.mock.stop("native-tithing")

    lu.assertFalse(isContextOn(self.mock))
end

function TestTithingCoreStop:test_removes_datastore_when_core_stops()
    self.mock.stop("native-tithing")

    lu.assertNil(self.mock.get("Tithing"))
end

os.exit(lu.LuaUnit.run())
