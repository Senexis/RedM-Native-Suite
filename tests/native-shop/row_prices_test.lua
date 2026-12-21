-- Integration tests for native-shop's prices on rows: which rows draw them,
-- when Select is held to buy, and paying in gold

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local PRICE <const> = "GenericShop.Scene.price_details."

-- The rows of the "prices" menu, 0-based
local BEANS <const> = 0
local RIFLE <const> = 1
local BAR <const> = 2
local BOTH <const> = 3
local CHEAP <const> = 4
local FIXED <const> = 5
local HELD <const> = 6
local OPTIONS <const> = 7
local ICON <const> = 8
local TEXT <const> = 9
local DOZEN <const> = 11

--- Makes the "prices" menu, with debug mode on, and opens it.
---@param Mock table The mock.
---@return table bought What the last Select bought: id, currency, amount.
local function openPrices(Mock)
    local bought = {}
    Shop.Call(Mock, function(api)
        api.SetDebug(true)
        api.CreateMenu({
            id = "prices",
            title = "Prices",
            scene = "description",
            onSelect = function(event)
                bought.id = event.item.id
                bought.currency = event.currency
                bought.amount = event.amount
            end,
            items = {
                { id = "beans", label = "Beans", price = { cash = 0.75 } },
                { id = "rifle", label = "Rifle", price = { cash = 60 } },
                { id = "bar", label = "Gold Bar", price = { gold = 3 } },
                {
                    id = "both",
                    label = "Both",
                    price = { cash = 40, gold = 1, dollarsPerGold = 20 },
                },
                { id = "cheap", label = "Cheap Rate", price = { cash = 30, dollarsPerGold = 10 } },
                { id = "fixed", label = "No Convert", price = { cash = 90 }, convert = false },
                {
                    id = "held",
                    label = "Own Hold",
                    price = { cash = 90 },
                    prompts = { select = { label = "Buy", hold = false } },
                },
                {
                    id = "options",
                    label = "Options",
                    price = { cash = 2 },
                    options = { "Small", "Large" },
                },
                {
                    id = "icon",
                    label = "Icon",
                    price = { cash = 2 },
                    icon = { "generic_textures", "tick" },
                },
                { id = "text", label = "Text", price = { cash = 2 }, style = "text" },
                { id = "written", label = "Written", rightText = "$5" },
                {
                    id = "dozen",
                    label = "Dozen",
                    price = { cash = 10 },
                    quantity = { value = 1, max = 5 },
                },
            },
        }):Open()
    end)
    Mock.ticks(6)
    return bought
end

--- Focuses a row of the "prices" menu.
---@param Mock table The mock.
---@param index integer The row, 0-based.
local function focus(Mock, index)
    Mock.player.focus(index)
    Mock.ticks(6)
end

--- Presses a prompt and lets the menu answer.
---@param Mock table The mock.
---@param name string
local function press(Mock, name)
    Mock.player.press(name)
    Mock.ticks(6)
end

--- Gets a field of a prompt on screen.
---@param Mock table The mock.
---@param name string The prompt.
---@param field string
---@return any
local function getPromptField(Mock, name, field)
    local prompt = Mock.player.prompt(name)
    return prompt and prompt[field]
end

TestRowPrices = {}

function TestRowPrices:setUp()
    self.mock = Shop.Start()
    self.bought = openPrices(self.mock)
end

function TestRowPrices:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestRowPrices:test_priced_row_is_inventory_row()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(BEANS).hash, "GSUI_INVENTORY_LIST_ITEM"))
end

function TestRowPrices:test_priced_row_shows_price_in_cents()
    lu.assertEquals(self.mock.player.row(BEANS).price, 75)
end

function TestRowPrices:test_priced_row_shows_for_sale()
    lu.assertTrue(self.mock.player.row(BEANS).forSale)
end

function TestRowPrices:test_priced_options_row_stays_stepper()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(OPTIONS).hash, "GSUI_STEPPER_LIST_ITEM"))
end

function TestRowPrices:test_priced_row_with_icon_stays_text_row()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(ICON).hash, "GSUI_TEXT_LIST_ITEM"))
end

function TestRowPrices:test_text_style_wins_on_priced_row()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(TEXT).hash, "GSUI_TEXT_LIST_ITEM"))
end

function TestRowPrices:test_text_style_on_priced_row_warns()
    lu.assertTrue(Shop.HasLog(self.mock, "A text row shows its price only in the footer"))
end

function TestRowPrices:test_dollar_amount_in_right_text_warns()
    lu.assertTrue(Shop.HasLog(self.mock, "A price is written as text"))
end

function TestRowPrices:test_cheap_cash_price_is_pressed()
    lu.assertFalse(getPromptField(self.mock, "select", "held"))
end

function TestRowPrices:test_cheap_cash_price_has_no_use_gold()
    lu.assertNil(self.mock.player.prompt("toggle"))
end

function TestRowPrices:test_select_event_gets_cash_currency_and_amount()
    press(self.mock, "select")

    lu.assertEquals(self.bought.currency, "cash")
    lu.assertEquals(self.bought.amount, 0.75)
end

function TestRowPrices:test_price_over_25_dollars_is_held()
    focus(self.mock, RIFLE)

    lu.assertTrue(getPromptField(self.mock, "select", "held"))
end

function TestRowPrices:test_price_over_25_dollars_offers_use_gold()
    focus(self.mock, RIFLE)

    lu.assertEquals(getPromptField(self.mock, "toggle", "label"), "Use Gold")
end

function TestRowPrices:test_use_gold_shows_gold_in_footer()
    focus(self.mock, RIFLE)

    press(self.mock, "toggle")

    lu.assertTrue(self.mock.get(PRICE .. "isGoldPrice"))
end

function TestRowPrices:test_use_gold_rounds_cash_up_to_whole_bars()
    focus(self.mock, RIFLE)

    press(self.mock, "toggle")

    lu.assertEquals(self.mock.get(PRICE .. "purchasePrice"), 3)
end

function TestRowPrices:test_use_gold_shows_gold_on_row()
    focus(self.mock, RIFLE)

    press(self.mock, "toggle")

    lu.assertTrue(self.mock.player.row(RIFLE).useGoldPrice)
    lu.assertEquals(self.mock.player.row(RIFLE).price, 3)
end

function TestRowPrices:test_toggle_offers_use_cash_after_use_gold()
    focus(self.mock, RIFLE)

    press(self.mock, "toggle")

    lu.assertEquals(getPromptField(self.mock, "toggle", "label"), "Use Cash")
end

function TestRowPrices:test_select_buys_in_gold_after_use_gold()
    focus(self.mock, RIFLE)
    press(self.mock, "toggle")

    press(self.mock, "select")

    lu.assertEquals(self.bought.currency, "gold")
    lu.assertEquals(self.bought.amount, 3)
end

function TestRowPrices:test_use_cash_brings_cash_price_back()
    focus(self.mock, RIFLE)
    press(self.mock, "toggle")

    press(self.mock, "toggle")

    lu.assertEquals(self.mock.get(PRICE .. "purchasePrice"), 6000)
end

function TestRowPrices:test_gold_price_is_held()
    focus(self.mock, BAR)

    lu.assertTrue(getPromptField(self.mock, "select", "held"))
end

function TestRowPrices:test_gold_price_never_converts_to_cash()
    focus(self.mock, BAR)

    lu.assertNil(self.mock.player.prompt("toggle"))
end

function TestRowPrices:test_use_gold_takes_item_gold_amount()
    focus(self.mock, BOTH)

    press(self.mock, "toggle")

    lu.assertEquals(self.mock.get(PRICE .. "purchasePrice"), 1)
end

function TestRowPrices:test_use_gold_takes_item_rate()
    focus(self.mock, CHEAP)

    press(self.mock, "toggle")

    lu.assertEquals(self.mock.get(PRICE .. "purchasePrice"), 3)
end

function TestRowPrices:test_convert_false_has_no_use_gold()
    focus(self.mock, FIXED)

    lu.assertNil(self.mock.player.prompt("toggle"))
end

function TestRowPrices:test_row_hold_wins()
    focus(self.mock, HELD)

    lu.assertFalse(getPromptField(self.mock, "select", "held"))
end

function TestRowPrices:test_cheap_quantity_row_is_pressed()
    focus(self.mock, DOZEN)

    lu.assertFalse(getPromptField(self.mock, "select", "held"))
end

--- Raises the dozen row's quantity to 3.
---@param Mock table The mock.
local function raiseDozen(Mock)
    focus(Mock, DOZEN)
    Mock.player.adjust(1)
    Mock.player.adjust(1)
    Mock.ticks(6)
end

function TestRowPrices:test_quantity_row_shows_total()
    raiseDozen(self.mock)

    lu.assertEquals(self.mock.player.row(DOZEN).price, 3000)
end

function TestRowPrices:test_quantity_total_decides_hold()
    raiseDozen(self.mock)

    lu.assertTrue(getPromptField(self.mock, "select", "held"))
end

function TestRowPrices:test_quantity_total_decides_use_gold()
    raiseDozen(self.mock)

    lu.assertEquals(getPromptField(self.mock, "toggle", "label"), "Use Gold")
end

os.exit(lu.LuaUnit.run())
