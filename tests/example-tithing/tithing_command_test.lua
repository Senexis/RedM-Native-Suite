-- Integration tests for example-tithing's /tithing command, run against the
-- mock with native-tithing: the sample camp, donations, supply levels, the text
-- and the tithing box that shows the panel nearby

local lu = require("luaunit")
local Fixture = require("support.fixture")

local SAMPLE_LINE <const> = "Camp Supplies ~COLOR_RED~~BLIP_SUPPLY_ICON_HEALTH~~COLOR_WHITE~~BLIP_SUPPLY_ICON_AMMO~~COLOR_YELLOW~~BLIP_SUPPLY_ICON_FOOD~"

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

TestTithingCommand = {}

function TestTithingCommand:setUp()
    self.mock = Fixture.NewMock()
    self.mock.convars.native_tithing_debug = "1"

    -- The player's position, which the tithing box measures from
    self.position = { x = 0.0, y = 0.0, z = 0.0 }
    local vector3 = self.mock.globals.vector3
    self.mock.globals.GetEntityCoords = function()
        return vector3(self.position.x, self.position.y, self.position.z)
    end

    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-tithing")
    Fixture.StartResource(self.mock, "resources/[examples]/example-tithing")
end

function TestTithingCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /tithing with arguments, then five frames.
---@param ... string Its arguments.
function TestTithingCommand:RunTithing(...)
    Fixture.RunCommand(self.mock, "tithing", { ... }, 5)
end

function TestTithingCommand:test_shows_sample_camp_when_given_no_arguments()
    self:RunTithing()

    lu.assertEquals(self.mock.get("Tithing.Supplies"), SAMPLE_LINE)
    lu.assertEquals(readMoney(self.mock, "CampFunds"), "1680.00")
    lu.assertEquals(readMoney(self.mock, "PlayerCash"), "50.27")
end

function TestTithingCommand:test_donate_moves_amount_from_cash_to_camp_funds()
    self:RunTithing()

    self:RunTithing("donate", "5.25")

    lu.assertEquals(readMoney(self.mock, "CampFunds"), "1685.25")
    lu.assertEquals(readMoney(self.mock, "PlayerCash"), "45.02")
end

function TestTithingCommand:test_donate_says_amount_donated()
    self:RunTithing()
    local from = #self.mock.log

    self:RunTithing("donate", "5.25")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "You donated $5.25 to the camp.")
end

function TestTithingCommand:test_donate_refuses_when_amount_is_over_cash()
    self:RunTithing()

    self:RunTithing("donate", "100")

    lu.assertEquals(readMoney(self.mock, "PlayerCash"), "50.27")
end

function TestTithingCommand:test_donate_says_why_when_amount_is_over_cash()
    self:RunTithing()
    local from = #self.mock.log

    self:RunTithing("donate", "100")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "You don't have $100.00 to donate.")
end

function TestTithingCommand:test_supplies_sets_levels_and_dash_hides_icon()
    self:RunTithing()

    self:RunTithing("supplies", "100", "-", "10")

    lu.assertEquals(self.mock.get("Tithing.Supplies"), "Camp Supplies ~COLOR_YELLOW~~BLIP_SUPPLY_ICON_HEALTH~~COLOR_RED~~BLIP_SUPPLY_ICON_FOOD~")
end

function TestTithingCommand:test_text_sets_text()
    self:RunTithing()

    self:RunTithing("text", "Tithing", "Box")

    lu.assertStrMatches(self.mock.get("Tithing.Supplies"), "^Tithing Box .*")
end

function TestTithingCommand:test_text_clears_text_when_given_no_words()
    self:RunTithing()
    self:RunTithing("text", "Tithing", "Box")

    self:RunTithing("text")

    lu.assertStrMatches(self.mock.get("Tithing.Supplies"), "^~COLOR_.*")
end

function TestTithingCommand:test_sign_replaces_dollar_sign_before_both_amounts()
    self:RunTithing("sign", "-")

    lu.assertEquals(self.mock.get("Tithing.CampFunds.sign"), "-")
    lu.assertEquals(self.mock.get("Tithing.PlayerCash.sign"), "-")
end

function TestTithingCommand:test_sign_gives_dollar_sign_back_when_given_none()
    self:RunTithing("sign", "-")

    self:RunTithing("sign")

    lu.assertEquals(self.mock.get("Tithing.CampFunds.sign"), "$")
end

function TestTithingCommand:test_off_hides_panel()
    self:RunTithing()

    self:RunTithing("off")

    lu.assertFalse(isContextOn(self.mock))
end

function TestTithingCommand:test_box_shows_panel_where_player_stands()
    self:RunTithing("box")

    lu.assertTrue(isContextOn(self.mock))
end

function TestTithingCommand:test_box_hides_panel_when_player_walks_away()
    self:RunTithing("box")

    self.position.x = 10.0
    self.mock.ticks(30)

    lu.assertFalse(isContextOn(self.mock))
end

function TestTithingCommand:test_box_shows_panel_again_when_player_comes_back()
    self:RunTithing("box")
    self.position.x = 10.0
    self.mock.ticks(30)

    self.position.x = 1.0
    self.mock.ticks(30)

    lu.assertTrue(isContextOn(self.mock))
end

function TestTithingCommand:test_box_again_removes_box_and_hides_panel()
    self:RunTithing("box")

    self:RunTithing("box")

    lu.assertFalse(isContextOn(self.mock))
end

os.exit(lu.LuaUnit.run())
