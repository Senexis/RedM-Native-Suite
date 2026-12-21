-- Integration tests for native-shop's disabled rows and results, run against
-- the mock: rows, options and prompts say why they can't be used, and
-- handlers show their outcome on their row

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The rows of the menu, by their 0-based index
local REASON_ROW <const> = 0
local PLAIN_ROW <const> = 1
local OPTION_ROW <const> = 2
local PROMPT_ROW <const> = 3
local SAVE_ROW <const> = 4
local RETURNS_ROW <const> = 5
local THROWS_ROW <const> = 6

--- Starts the shop with a menu of disabled rows and rows that show results,
--- open on its first row. The weather permission is denied.
---@param ran table Gets what the handlers ran: option, change.
---@return table Mock
---@return table menu
local function startChecks(ran)
    local Mock = ShopTest.Start()
    local menu = ShopTest.Call(Mock, function(shop)
        shop.SetPermission("weather", { allowed = false, reason = "Admins only" })
        local menu = shop.CreateMenu({
            id = "checks",
            title = "Checks",
            scene = "description",
            items = {
                {
                    id = "reason",
                    label = "Reason",
                    tooltip = "Own tip",
                    enabled = false,
                    reason = "Sold out",
                },
                { id = "plain", label = "Plain", tooltip = "Plain tip", enabled = false },
                {
                    id = "option",
                    label = "Weather",
                    tooltip = "Weather tip",
                    options = {
                        "Sunny",
                        { label = "Storm", permission = "weather" },
                        { label = "Snow", enabled = false, reason = "Too warm" },
                    },
                    onSelect = function(event)
                        ran.option = event.item:Get("value")
                    end,
                    onChange = function(event)
                        ran.change = event.option
                    end,
                },
                {
                    id = "prompt",
                    label = "Prompt",
                    tooltip = "Prompt tip",
                    prompts = {
                        select = { label = "Use", enabled = false, reason = "Not yet" },
                        option = "Look",
                    },
                },
                {
                    id = "save",
                    label = "Save",
                    tooltip = "Save tip",
                    prompts = { option = "Fail" },
                    onSelect = function(event)
                        event.item:ShowResult(true, "Saved")
                    end,
                    onOption = function(event)
                        event.item:ShowResult(false, "Disk full")
                    end,
                },
                {
                    id = "returns",
                    label = "Returns",
                    tooltip = "Returns tip",
                    prompts = { option = "Buy", toggle = "Check" },
                    onSelect = function()
                        return false, "No money"
                    end,
                    onOption = function()
                        return true, "Bought"
                    end,
                    onToggle = function()
                        return true
                    end,
                },
                {
                    id = "throws",
                    label = "Throws",
                    tooltip = "Throws tip",
                    onSelect = function()
                        error("handler broke")
                    end,
                },
            },
        })
        menu:Open({ focus = "reason" })
        return menu
    end)
    ShopTest.Settle(Mock)
    return Mock, menu
end

TestShopDisabledReasons = {}

function TestShopDisabledReasons:setUp()
    self.ran = {}
    self.mock, self.menu = startChecks(self.ran)
end

function TestShopDisabledReasons:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses a row, then lets the screen follow.
---@param index integer
function TestShopDisabledReasons:Focus(index)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
end

--- Steps the focused row's options, then lets the screen follow.
---@param delta integer
function TestShopDisabledReasons:Adjust(delta)
    self.mock.player.adjust(delta)
    ShopTest.Settle(self.mock)
end

function TestShopDisabledReasons:test_disabled_row_shows_its_reason_in_red()
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Sold out")
end

function TestShopDisabledReasons:test_disabled_row_grays_out()
    lu.assertFalse(self.mock.player.row(REASON_ROW).itemEnabled)
end

function TestShopDisabledReasons:test_row_enabled_again_shows_its_own_tooltip()
    local menu = self.menu
    ShopTest.Call(self.mock, function()
        menu:GetItem("reason"):Update({ enabled = true })
    end)
    ShopTest.Settle(self.mock)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Own tip")
end

function TestShopDisabledReasons:test_disabled_row_without_reason_keeps_its_tooltip()
    self:Focus(PLAIN_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Plain tip")
end

function TestShopDisabledReasons:test_usable_option_keeps_row_tooltip()
    self:Focus(OPTION_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Weather tip")
end

function TestShopDisabledReasons:test_option_table_shows_its_label()
    self:Focus(OPTION_ROW)

    self:Adjust(1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, OPTION_ROW), "Storm")
end

function TestShopDisabledReasons:test_change_event_names_option_label()
    self:Focus(OPTION_ROW)

    self:Adjust(1)

    lu.assertEquals(self.ran.change, "Storm")
end

function TestShopDisabledReasons:test_denied_option_shows_permission_reason()
    self:Focus(OPTION_ROW)

    self:Adjust(1)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Admins only")
end

function TestShopDisabledReasons:test_denied_option_grays_out_stepper_not_row()
    self:Focus(OPTION_ROW)

    self:Adjust(1)

    local row = self.mock.player.row(OPTION_ROW)
    lu.assertFalse(row.uiItemStepperEnabled)
    lu.assertTrue(row.itemEnabled)
end

function TestShopDisabledReasons:test_denied_option_grays_out_Select_which_does_nothing()
    self:Focus(OPTION_ROW)
    self:Adjust(1)

    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    lu.assertFalse(ShopTest.IsPromptEnabled(self.mock, "select"))
    lu.assertNil(self.ran.option)
end

function TestShopDisabledReasons:test_disabled_option_shows_its_reason()
    self:Focus(OPTION_ROW)
    self:Adjust(1)

    self:Adjust(1)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Too warm")
end

function TestShopDisabledReasons:test_option_allowed_again_is_usable()
    self:Focus(OPTION_ROW)
    self:Adjust(1)
    self:Adjust(1)
    ShopTest.Call(self.mock, function(shop)
        shop.SetPermission("weather", { allowed = true })
    end)

    self:Adjust(-1)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Weather tip")
    lu.assertTrue(self.mock.player.row(OPTION_ROW).uiItemStepperEnabled)
end

function TestShopDisabledReasons:test_Select_runs_on_option_allowed_again()
    self:Focus(OPTION_ROW)
    self:Adjust(1)
    ShopTest.Call(self.mock, function(shop)
        shop.SetPermission("weather", { allowed = true })
    end)
    ShopTest.Settle(self.mock)

    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    lu.assertEquals(self.ran.option, 2)
end

function TestShopDisabledReasons:test_grayed_prompt_reason_is_row_tooltip()
    self:Focus(PROMPT_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Not yet")
end

function TestShopDisabledReasons:test_grayed_prompt_leaves_other_prompts_enabled()
    self:Focus(PROMPT_ROW)

    lu.assertTrue(ShopTest.IsPromptEnabled(self.mock, "option"))
end

TestShopResults = {}

function TestShopResults:setUp()
    self.mock, self.menu = startChecks({})
end

function TestShopResults:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses a row, then lets the screen follow.
---@param index integer
function TestShopResults:Focus(index)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
end

--- Presses a prompt, then lets the screen follow.
---@param name string
function TestShopResults:Press(name)
    self.mock.player.press(name)
    ShopTest.Settle(self.mock)
end

function TestShopResults:test_ShowResult_shows_success_as_is_without_sound()
    self:Focus(SAVE_ROW)
    local sounds = #self.mock.sounds

    self:Press("select")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Saved")
    lu.assertEquals(#self.mock.sounds, sounds)
end

function TestShopResults:test_ShowResult_shows_error_in_red_with_error_sound()
    self:Focus(SAVE_ROW)

    self:Press("option")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Disk full")
    lu.assertEquals(ShopTest.GetLastSound(self.mock), ShopTest.ERROR_SOUND)
end

function TestShopResults:test_result_stays_while_player_is_on_menu()
    self:Focus(SAVE_ROW)
    self:Press("option")

    self:Focus(REASON_ROW)
    self:Focus(SAVE_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Disk full")
end

function TestShopResults:test_ClearResult_brings_tooltip_back()
    self:Focus(SAVE_ROW)
    self:Press("option")

    local menu = self.menu
    ShopTest.Call(self.mock, function()
        menu:GetItem("save"):ClearResult()
    end)
    ShopTest.Settle(self.mock)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Save tip")
end

function TestShopResults:test_handler_returning_false_shows_reason_in_red()
    self:Focus(RETURNS_ROW)

    self:Press("select")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~No money")
end

function TestShopResults:test_handler_returning_true_shows_its_text()
    self:Focus(RETURNS_ROW)

    self:Press("option")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Bought")
end

function TestShopResults:test_handler_returning_true_alone_clears_result()
    self:Focus(RETURNS_ROW)
    self:Press("option")

    self:Press("toggle")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Returns tip")
end

function TestShopResults:test_failing_handler_says_so_on_its_row_with_error_sound()
    self:Focus(THROWS_ROW)

    self:Press("select")

    lu.assertTrue(Fixture.TakeLogLines(self.mock, "handler broke") >= 1)
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Something went wrong.")
    lu.assertEquals(ShopTest.GetLastSound(self.mock), ShopTest.ERROR_SOUND)
end

function TestShopResults:test_failing_handler_leaves_shop_not_busy()
    self:Focus(THROWS_ROW)

    self:Press("select")

    Fixture.TakeLogLines(self.mock, "handler broke")
    local busy = ShopTest.Call(self.mock, function(shop)
        return shop.IsBusy()
    end)
    lu.assertFalse(busy)
end

function TestShopResults:test_results_are_gone_once_shop_opens_again()
    self:Focus(SAVE_ROW)
    self:Press("select")

    local menu = self.menu
    ShopTest.Call(self.mock, function(shop)
        shop.Close()
        menu:Open({ focus = "save" })
    end)
    ShopTest.Settle(self.mock)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Save tip")
end

os.exit(lu.LuaUnit.run())
