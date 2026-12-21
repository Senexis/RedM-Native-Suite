-- Integration tests for native-shop's cooldowns, run against the mock: rows
-- and prompts gray out with a countdown, a server's rate limit waits as long
-- as it says, and scripts start, read and end cooldowns

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The rows of the menu, by their 0-based index
local FAILS_ROW <const> = 1
local PROMPT_ROW <const> = 2
local BELL_ROW <const> = 3
local PRICED_ROW <const> = 4
local SCRIPT_ROW <const> = 5

TestShopCooldowns = {}

function TestShopCooldowns:setUp()
    self.mock = ShopTest.Start()
    local env = ShopTest.StartServerSide(self.mock, ShopTest.CONSUMER)
    self.mock.run("server:" .. ShopTest.CONSUMER, function()
        env.NativeShop.RegisterCallback("bell", function()
            return true, "Rang"
        end, { rateLimit = { count = 1, perMs = 10000 } })
    end)

    local ran = { select = 0, option = 0 }
    self.ran = ran
    self.menu = ShopTest.Call(self.mock, function(shop)
        local menu = shop.CreateMenu({
            id = "cooldowns",
            title = "Cooldowns",
            scene = "description",
            items = {
                {
                    id = "row",
                    label = "Row",
                    tooltip = "Row tip",
                    cooldown = 5000,
                    prompts = { option = "Look" },
                    onSelect = function()
                        ran.select = ran.select + 1
                    end,
                    onOption = function()
                        ran.option = ran.option + 1
                    end,
                },
                {
                    id = "fails",
                    label = "Fails",
                    tooltip = "Fails tip",
                    cooldown = 5000,
                    onSelect = function()
                        return false, "No money"
                    end,
                },
                {
                    id = "prompt",
                    label = "Prompt",
                    tooltip = "Prompt tip",
                    prompts = { option = { label = "Shout", cooldown = 3000 } },
                    onSelect = function() end,
                    onOption = function() end,
                },
                { id = "bell", label = "Bell", tooltip = "Bell tip", serverAction = "bell" },
                {
                    id = "priced",
                    label = "Priced",
                    price = { cash = 10, gold = 1 },
                    cooldown = 5000,
                    onSelect = function() end,
                },
                {
                    id = "script",
                    label = "Script",
                    tooltip = "Script tip",
                    onSelect = function() end,
                },
            },
        })
        menu:Open({ focus = "row" })
        return menu
    end)
    ShopTest.Settle(self.mock)
end

function TestShopCooldowns:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses a row, then lets the screen follow.
---@param index integer
function TestShopCooldowns:Focus(index)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
end

--- Presses a prompt, then runs frames.
---@param name string
---@param frames integer? 6 when nil.
function TestShopCooldowns:Press(name, frames)
    self.mock.player.press(name)
    ShopTest.Settle(self.mock, frames)
end

--- Moves the game's clock on, then lets the screen follow.
---@param milliseconds integer
function TestShopCooldowns:Pass(milliseconds)
    self.mock.time = self.mock.time + milliseconds
    ShopTest.Settle(self.mock)
end

--- Checks whether a prompt shows enabled.
---@param name string
---@return boolean?
function TestShopCooldowns:IsEnabled(name)
    return ShopTest.IsPromptEnabled(self.mock, name)
end

function TestShopCooldowns:test_first_press_runs()
    self:Press("select")

    lu.assertEquals(self.ran.select, 1)
end

function TestShopCooldowns:test_row_cooldown_grays_out_every_acting_prompt()
    self:Press("select")

    lu.assertFalse(self:IsEnabled("select"))
    lu.assertFalse(self:IsEnabled("option"))
end

function TestShopCooldowns:test_row_cooldown_keeps_Back_enabled()
    self:Press("select")

    lu.assertTrue(self:IsEnabled("back"))
end

function TestShopCooldowns:test_row_cooldown_counts_down_in_tooltip()
    self:Press("select")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Wait 5 s before trying again.")
end

function TestShopCooldowns:test_presses_during_cooldown_do_nothing()
    self:Press("select")

    self.mock.player.press("select")
    self.mock.player.press("option")
    ShopTest.Settle(self.mock)

    lu.assertEquals(self.ran.select + self.ran.option, 1)
end

function TestShopCooldowns:test_countdown_drops_a_second_later()
    self:Press("select")

    self:Pass(1100)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Wait 4 s before trying again.")
end

function TestShopCooldowns:test_cooldown_outlives_menu()
    self:Press("select")
    local menu = self.menu

    ShopTest.Call(self.mock, function(shop)
        shop.Close()
        menu:Open({ focus = "row" })
    end)
    ShopTest.Settle(self.mock)

    lu.assertFalse(self:IsEnabled("select"))
end

function TestShopCooldowns:test_prompts_and_tooltip_come_back_once_cooldown_ends()
    self:Press("select")

    self:Pass(5100)

    lu.assertTrue(self:IsEnabled("select"))
    lu.assertTrue(self:IsEnabled("option"))
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Row tip")
end

function TestShopCooldowns:test_any_acting_prompt_starts_row_cooldown_for_all()
    self:Press("option")

    lu.assertEquals(self.ran.option, 1)
    lu.assertFalse(self:IsEnabled("select"))
end

function TestShopCooldowns:test_failed_press_gives_cooldown_back()
    self:Focus(FAILS_ROW)

    self:Press("select")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~No money")
    lu.assertTrue(self:IsEnabled("select"))
end

function TestShopCooldowns:test_prompt_cooldown_grays_out_that_prompt_only()
    self:Focus(PROMPT_ROW)

    self:Press("option")

    lu.assertFalse(self:IsEnabled("option"))
    lu.assertTrue(self:IsEnabled("select"))
end

function TestShopCooldowns:test_prompt_cooldown_counts_down_in_tooltip()
    self:Focus(PROMPT_ROW)

    self:Press("option")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Wait 3 s before trying again.")
end

function TestShopCooldowns:test_server_action_first_call_goes_through()
    self:Focus(BELL_ROW)

    self:Press("select", 4)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Rang")
end

function TestShopCooldowns:test_server_action_past_rate_limit_waits_for_server_wait()
    self:Focus(BELL_ROW)
    self:Press("select", 4)

    self:Press("select", 4)

    lu.assertFalse(self:IsEnabled("select"))
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Wait 10 s before trying again.")
    lu.assertEquals(ShopTest.GetLastSound(self.mock), ShopTest.ERROR_SOUND)
end

function TestShopCooldowns:test_server_action_works_again_with_own_tooltip_after_wait()
    self:Focus(BELL_ROW)
    self:Press("select", 4)
    self:Press("select", 4)

    self:Pass(10100)

    lu.assertTrue(self:IsEnabled("select"))
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Bell tip")
end

function TestShopCooldowns:test_buying_leaves_currency_switch_working()
    self:Focus(PRICED_ROW)

    self:Press("select")

    lu.assertFalse(self:IsEnabled("select"))
    lu.assertTrue(self:IsEnabled("toggle"))
end

function TestShopCooldowns:test_GetCooldown_gives_what_is_left_and_0_without_one()
    self:Focus(SCRIPT_ROW)
    local menu = self.menu

    local remaining = ShopTest.Call(self.mock, function()
        local item = menu:GetItem("script")
        item:StartCooldown(2000, "select")
        return { item:GetCooldown("select"), item:GetCooldown("option") }
    end)

    lu.assertEquals(remaining, { 2000, 0 })
end

function TestShopCooldowns:test_StartCooldown_grays_out_prompt()
    self:Focus(SCRIPT_ROW)
    local menu = self.menu

    ShopTest.Call(self.mock, function()
        menu:GetItem("script"):StartCooldown(2000, "select")
    end)
    ShopTest.Settle(self.mock)

    lu.assertFalse(self:IsEnabled("select"))
end

function TestShopCooldowns:test_ClearCooldown_ends_it_and_brings_tooltip_back()
    self:Focus(SCRIPT_ROW)
    local menu = self.menu
    ShopTest.Call(self.mock, function()
        menu:GetItem("script"):StartCooldown(2000, "select")
    end)
    ShopTest.Settle(self.mock)

    ShopTest.Call(self.mock, function()
        menu:GetItem("script"):ClearCooldown()
    end)
    ShopTest.Settle(self.mock)

    lu.assertTrue(self:IsEnabled("select"))
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Script tip")
end

function TestShopCooldowns:test_StartCooldown_warns_about_bad_length()
    local menu = self.menu

    ShopTest.Call(self.mock, function()
        menu:GetItem("script"):StartCooldown(-1)
    end)

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "A cooldown needs a number of milliseconds"), 1)
end

os.exit(lu.LuaUnit.run())
