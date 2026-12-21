-- Integration tests for NativeShop.BindKey, run against the mock: a control
-- that opens a menu on a hold prompt, when the prompt shows and goes, and one
-- resource per control

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The control the menu is bound to
local CONTROL <const> = "INPUT_PHOTO_MODE"

-- The hold a prompt gets when the binding sets none, in ms
local DEFAULT_HOLD_MS <const> = 250

TestShopBindKey = {}

function TestShopBindKey:setUp()
    self.mock = ShopTest.Start()
    self.control = self.mock.u32(self.mock.joaat(CONTROL))
    self.unbind = ShopTest.Call(self.mock, function(shop)
        shop.CreateMenu({
            id = "store",
            title = "Store",
            items = { { id = "beans", label = "Canned Beans" } },
        })
        return shop.BindKey("store", {
            control = CONTROL,
            text = "Store",
            options = function()
                return { holdToClose = false }
            end,
        })
    end)
end

function TestShopBindKey:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Presses the bound key: the controls are checked every
--- NativeLib.GetWatchIntervalMs(), and a press is the control held at a check
--- after being let go at the one before.
function TestShopBindKey:PressKey()
    self.mock.pressed[self.control] = nil
    ShopTest.Settle(self.mock, 5)
    self.mock.pressed[self.control] = true
    ShopTest.Settle(self.mock, 5)
end

--- Lets go of the bound key, then runs frames.
---@param frames integer
function TestShopBindKey:ReleaseKey(frames)
    self.mock.pressed[self.control] = nil
    ShopTest.Settle(self.mock, frames)
end

--- Starts a consumer that binds the same control to "shop:store".
---@param name string The consumer.
---@return function? unbind What BindKey returned.
function TestShopBindKey:BindFrom(name)
    ShopTest.StartConsumer(self.mock, name)
    local unbind = ShopTest.CallAs(self.mock, name, function(shop)
        return shop.BindKey("shop:store", { control = CONTROL })
    end)
    ShopTest.Settle(self.mock, 2)
    return unbind
end

--- Checks whether the shop is open.
---@return boolean
function TestShopBindKey:IsOpen()
    return ShopTest.Call(self.mock, function(shop)
        return shop.IsOpen()
    end)
end

function TestShopBindKey:test_BindKey_returns_unbind()
    lu.assertIsFunction(self.unbind)
end

function TestShopBindKey:test_the_export_reads_a_bare_menu_id_as_the_callers()
    ShopTest.StartConsumer(self.mock, "other")
    ShopTest.CallAs(self.mock, "other", function(shop)
        shop.CreateMenu({
            id = "hub",
            title = "Hub",
            items = { { id = "beans", label = "Beans" } },
        })
    end)
    ShopTest.Call(self.mock, function()
        self.unbind()
    end)

    local exports = self.mock.resources.other.env.exports
    local bound = self.mock.run("other", function()
        return exports["native-shop"]:BindKey("hub", { control = CONTROL })
    end)
    ShopTest.Settle(self.mock, 2)
    self:PressKey()

    lu.assertIsTrue(bound)
    lu.assertNotNil(self.mock.lastPrompt)
    lu.assertEvalToFalse(self.mock.lastPrompt.deleted)
end

function TestShopBindKey:test_another_resource_cannot_bind_same_control()
    local unbind = self:BindFrom("other")

    lu.assertNil(unbind)
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "already opens 'shop:store'"), 1)
end

function TestShopBindKey:test_no_prompt_while_control_is_disabled()
    self.mock.disabled[self.control] = true

    self:PressKey()

    lu.assertNil(self.mock.lastPrompt)
end

function TestShopBindKey:test_press_shows_prompt_on_control_with_default_hold()
    self:PressKey()

    local prompt = self.mock.lastPrompt
    lu.assertEquals(prompt.control, self.control)
    lu.assertEquals(prompt.hold, DEFAULT_HOLD_MS)
end

function TestShopBindKey:test_prompt_stays_while_held_before_progress_rises()
    self:PressKey()

    lu.assertNil(self.mock.lastPrompt.deleted)
end

function TestShopBindKey:test_holding_on_makes_no_second_prompt()
    self:PressKey()
    local count = #self.mock.prompts

    ShopTest.Settle(self.mock, 4)

    lu.assertEquals(#self.mock.prompts, count)
end

function TestShopBindKey:test_prompt_stays_while_it_fills()
    self:PressKey()
    local prompt = self.mock.lastPrompt

    prompt.progress = 0.4
    ShopTest.Settle(self.mock, 2)

    lu.assertNil(prompt.deleted)
end

function TestShopBindKey:test_progress_dropping_to_0_removes_prompt_and_opens_nothing()
    self:PressKey()
    local prompt = self.mock.lastPrompt
    prompt.progress = 0.4
    ShopTest.Settle(self.mock, 2)

    prompt.progress = 0.0
    ShopTest.Settle(self.mock, 2)

    lu.assertTrue(prompt.deleted)
    lu.assertFalse(self:IsOpen())
end

function TestShopBindKey:test_control_still_held_after_prompt_went_makes_no_new_one()
    self:PressKey()
    local prompt = self.mock.lastPrompt
    prompt.progress = 0.4
    ShopTest.Settle(self.mock, 2)
    prompt.progress = 0.0
    ShopTest.Settle(self.mock, 2)
    local count = #self.mock.prompts

    ShopTest.Settle(self.mock, 10)

    lu.assertEquals(#self.mock.prompts, count)
end

function TestShopBindKey:test_releasing_before_prompt_fills_removes_it()
    self:PressKey()
    local prompt = self.mock.lastPrompt

    self:ReleaseKey(2)

    lu.assertTrue(prompt.deleted)
end

function TestShopBindKey:test_disabling_control_cancels_prompt()
    self:PressKey()
    local prompt = self.mock.lastPrompt

    self.mock.disabled[self.control] = true
    ShopTest.Settle(self.mock, 2)

    lu.assertTrue(prompt.deleted)
end

function TestShopBindKey:test_full_hold_removes_prompt_and_opens_menu()
    self:PressKey()
    local prompt = self.mock.lastPrompt

    prompt.progress = 1.0
    ShopTest.Settle(self.mock, 10)

    lu.assertTrue(prompt.deleted)
    lu.assertEquals(self.mock.player.title(), "Store")
end

function TestShopBindKey:test_no_prompt_while_shop_is_open_or_closing_with_control_held()
    self:PressKey()
    self.mock.lastPrompt.progress = 1.0
    ShopTest.Settle(self.mock, 10)
    local count = #self.mock.prompts

    self:PressKey()
    local whileOpen = #self.mock.prompts
    ShopTest.Call(self.mock, function(shop)
        shop.Close()
    end)
    ShopTest.Settle(self.mock, 4)

    lu.assertEquals(whileOpen, count)
    lu.assertEquals(#self.mock.prompts, count)
end

function TestShopBindKey:test_press_after_shop_closed_shows_prompt()
    self:PressKey()
    self.mock.lastPrompt.progress = 1.0
    ShopTest.Settle(self.mock, 10)
    self:PressKey()
    ShopTest.Call(self.mock, function(shop)
        shop.Close()
    end)
    ShopTest.Settle(self.mock, 4)
    local count = #self.mock.prompts

    self:PressKey()

    lu.assertEquals(#self.mock.prompts, count + 1)
    lu.assertNil(self.mock.lastPrompt.deleted)
end

function TestShopBindKey:test_unbound_control_shows_no_prompt()
    local unbind = self.unbind
    ShopTest.Call(self.mock, function()
        unbind()
    end)

    self:PressKey()

    lu.assertNil(self.mock.lastPrompt)
end

function TestShopBindKey:test_control_is_free_again_after_unbind()
    local unbind = self.unbind
    ShopTest.Call(self.mock, function()
        unbind()
    end)

    lu.assertIsFunction(self:BindFrom("other"))
end

os.exit(lu.LuaUnit.run())
