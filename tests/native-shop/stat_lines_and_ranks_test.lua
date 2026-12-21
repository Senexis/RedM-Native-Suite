-- Integration tests for native-shop's business footer, rank badges on prices
-- and rows and the horse card's bars, run against the mock

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local BUSINESS <const> = "GenericShop.Scene.Business"

TestBusinessFooter = {}

function TestBusinessFooter:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "trader",
            title = "Trader",
            scene = "menu",
            items = {
                { id = "trade", label = "Trade", business = { text = "Ready to sell" } },
                { id = "plain", label = "Plain" },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestBusinessFooter:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestBusinessFooter:test_footer_shows_icons_and_text()
    lu.assertTrue(self.mock.get(BUSINESS .. ".FooterVisible"))
    lu.assertFalse(self.mock.get(BUSINESS .. ".ShowDeliveryStats"))
    lu.assertNotEquals(self.mock.get(BUSINESS .. ".Description"), 0)
end

function TestBusinessFooter:test_stat_lines_are_not_keys()
    Shop.Call(self.mock, function(api)
        api.GetMenu("trader"):GetItem("trade"):Update({ business = { totalGoods = "75 / 100" } })
    end)

    Shop.Settle(self.mock)

    lu.assertTrue(Shop.HasLog(self.mock, "has an invalid value"))
    lu.assertFalse(self.mock.get(BUSINESS .. ".ShowDeliveryStats"))
end

function TestBusinessFooter:test_item_without_footer_hides_it()
    self.mock.player.focus(1)

    Shop.Settle(self.mock)

    lu.assertFalse(self.mock.get(BUSINESS .. ".FooterVisible"))
end

TestPriceRank = {}

function TestPriceRank:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "ranked",
            title = "Ranked",
            scene = "price_list",
            items = {
                { id = "plain", label = "Plain", price = { cash = 5, rank = 12 } },
                {
                    id = "shield",
                    label = "Shield",
                    price = { cash = 5, rank = { level = 20, texture = "MENU_ICON_TICK" } },
                },
                { id = "free", label = "Free", price = { cash = 5 } },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestPriceRank:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses a row and reads its price footer's rank fields.
---@param index integer 0-based.
---@return table rank { locked, text, texture }
function TestPriceRank:ReadRank(index)
    self.mock.player.focus(index)
    Shop.Settle(self.mock)
    return {
        locked = self.mock.get("GenericShop.Scene.price_details.rankLocked"),
        text = self.mock.get("GenericShop.Scene.price_details.rank"),
        texture = self.mock.get("GenericShop.Scene.price_details.rankTexture"),
    }
end

function TestPriceRank:test_number_rank_shows_badge_with_the_ui_texture()
    local rank = self:ReadRank(0)

    lu.assertTrue(rank.locked)
    lu.assertEquals(rank.text, "12")
    lu.assertTrue(Shop.IsHash(self.mock, rank.texture, "STAMP_LOCKED_RANK"))
end

function TestPriceRank:test_rank_texture_swaps_the_badge()
    local rank = self:ReadRank(1)

    lu.assertEquals(rank.text, "20")
    lu.assertTrue(Shop.IsHash(self.mock, rank.texture, "MENU_ICON_TICK"))
end

function TestPriceRank:test_price_without_rank_hides_the_badge()
    local rank = self:ReadRank(2)

    lu.assertFalse(rank.locked)
    lu.assertEquals(rank.text, "")
end

TestRowRank = {}

function TestRowRank:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "rows",
            title = "Rows",
            items = {
                { id = "plain", label = "Plain", style = "inventory", rank = 8 },
                {
                    id = "shield",
                    label = "Shield",
                    style = "inventory",
                    rank = { level = 9, texture = "MENU_ICON_TICK" },
                },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestRowRank:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestRowRank:test_number_rank_keeps_the_ui_texture()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(0).rankTexture, "STAMP_LOCKED_RANK"))
end

function TestRowRank:test_rank_texture_swaps_the_badge()
    local row = self.mock.player.row(1)

    lu.assertEquals(row.rank, "9")
    lu.assertTrue(Shop.IsHash(self.mock, row.rankTexture, "MENU_ICON_TICK"))
end

function TestRowRank:test_rank_without_level_warns_and_is_ignored()
    Shop.Call(self.mock, function(api)
        api.GetMenu("rows"):GetItem("plain"):Update({ rank = { texture = "MENU_ICON_TICK" } })
    end)

    Shop.Settle(self.mock)

    lu.assertTrue(Shop.HasLog(self.mock, "has an invalid value"))
    lu.assertEquals(self.mock.player.row(0).rank, "8")
end

TestHorseCardBars = {}

function TestHorseCardBars:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.ShowCard({
            title = "Mustang",
            horse = {
                speed = {
                    value = 6,
                    min = 1,
                    max = 9,
                    equipment = 7,
                    capacity = { value = 8, max = 10 },
                },
                acceleration = 4,
            },
        })
    end)
    Shop.Settle(self.mock, 4)
end

function TestHorseCardBars:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads a bar's fields on the card.
---@param prefix string "HorseSpeed" or "HorseAcc".
---@return table bar Each field's value, by its name without the prefix.
function TestHorseCardBars:ReadBar(prefix)
    local bar = {}
    for _, part in ipairs({ "", "Capacity", "Equipment" }) do
        for _, field in ipairs({ "MinValue", "MaxValue", "Value" }) do
            bar[part .. field] = self.mock.get("InfoBox." .. prefix .. part .. field)
        end
    end

    return bar
end

function TestHorseCardBars:test_speed_writes_value_and_range()
    local bar = self:ReadBar("HorseSpeed")

    lu.assertEquals({ bar.MinValue, bar.MaxValue, bar.Value }, { 1, 9, 6 })
end

function TestHorseCardBars:test_speed_equipment_takes_the_bars_range()
    local bar = self:ReadBar("HorseSpeed")

    lu.assertEquals({
        bar.EquipmentMinValue,
        bar.EquipmentMaxValue,
        bar.EquipmentValue,
    }, {
        1,
        9,
        7,
    })
end

function TestHorseCardBars:test_speed_capacity_takes_its_own_max()
    local bar = self:ReadBar("HorseSpeed")

    lu.assertEquals({ bar.CapacityMinValue, bar.CapacityMaxValue, bar.CapacityValue }, { 1, 10, 8 })
end

function TestHorseCardBars:test_number_acceleration_fills_0_to_10_with_empty_pips()
    local bar = self:ReadBar("HorseAcc")

    lu.assertEquals(bar, {
        MinValue = 0,
        MaxValue = 10,
        Value = 4,
        CapacityMinValue = 0,
        CapacityMaxValue = 10,
        CapacityValue = 0,
        EquipmentMinValue = 0,
        EquipmentMaxValue = 10,
        EquipmentValue = 0,
    })
end

os.exit(lu.LuaUnit.run())
