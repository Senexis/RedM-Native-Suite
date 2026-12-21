-- Integration tests for example-general-store, run against the mock with
-- native-shop: the quantity stepper, buying, stock running out and the wallet

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

TestGeneralStore = {}

function TestGeneralStore:setUp()
    World = Examples.Start({ "example-general-store" })
    Mock = World.Mock
    self.mock = Mock
    World.Open("general_store")
end

function TestGeneralStore:tearDown()
    World.Close("example-general-store")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Switches two tabs along to the fresh goods and focuses the apple.
local function focusApple()
    Mock.player.tab(1)
    Mock.ticks(4)
    Mock.player.tab(1)
    Mock.ticks(4)
    World.Focus(0)
end

--- Steps the focused row's quantity a number of times.
---@param steps integer Positive steps up, negative down.
local function adjust(steps)
    for _ = 1, math.abs(steps) do
        Mock.player.adjust(steps > 0 and 1 or -1)
        Mock.ticks(4)
    end
end

--- Buys three apples and lets the purchase finish.
local function buyThreeApples()
    focusApple()
    adjust(2)
    World.Press("select")
    Mock.ticks(40)
end

function TestGeneralStore.test_shows_its_title()
    lu.assertEquals(Mock.player.title(), "GENERAL STORE")
end

function TestGeneralStore.test_shows_item_database_label_and_price()
    focusApple()

    lu.assertEquals(Mock.player.rowLabel(0), "consumable_apple")
    lu.assertEquals(World.GetCents(), 40)
end

function TestGeneralStore.test_quantity_multiplies_price_and_labels()
    focusApple()

    adjust(2)

    lu.assertEquals(World.GetCents(), 120)
    lu.assertEquals(World.GetPromptLabel("select"), "Buy 3x")
    lu.assertEquals(Mock.player.rowLabel(0), "3x consumable_apple")
    lu.assertNotStrContains(tostring(World.Get("Scene.price_details.purchaseLabel")), "for 3")
end

function TestGeneralStore.test_buying_resets_quantity_and_shows_result()
    buyThreeApples()

    lu.assertEquals(World.GetPromptLabel("select"), "Buy")
    lu.assertEquals(Mock.player.rowLabel(0), "consumable_apple")
    lu.assertNotEquals(Mock.player.row(0).owned, true)
    lu.assertEquals(World.GetTooltip(), "Bought 3x")
end

function TestGeneralStore.test_moving_quantity_after_buying_shows_stock_and_cash()
    buyThreeApples()

    adjust(1)

    lu.assertStrContains(World.GetTooltip(), "In stock: 7    Bought: 3    Cash: $8.80")
end

function TestGeneralStore.test_last_one_in_stock_has_no_quantity()
    Mock.player.tab(1)
    Mock.ticks(4)

    World.Focus(1)

    lu.assertNil(Mock.player.prompt("adjust"))
end

function TestGeneralStore.test_buying_last_one_grays_out_buy()
    Mock.player.tab(1)
    Mock.ticks(4)
    World.Focus(1)

    World.Press("select")
    Mock.ticks(40)

    lu.assertFalse(Mock.player.prompt("select").enabled)
end

function TestGeneralStore.test_quantity_over_cash_grays_out_buy_and_keeps_adjust_when_buying_apples_first()
    buyThreeApples()
    adjust(1)
    adjust(-1)
    Mock.player.tab(-1)
    Mock.ticks(4)
    World.Focus(1)
    World.Press("select")
    Mock.ticks(40)
    World.Focus(5)

    adjust(9)

    lu.assertFalse(Mock.player.prompt("select").enabled)
    lu.assertStrContains(World.GetTooltip(), "Not enough money")
    lu.assertTrue(Mock.player.prompt("adjust").enabled)
end

os.exit(lu.LuaUnit.run())
