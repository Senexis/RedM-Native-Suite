-- Integration tests for native-shop's info box scene, slider rows, toasts and
-- cards, run against the mock: the details they show, the slider's clamp, a
-- toast that opens a menu and a card shown over the shop

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestInfoBoxScene = {}

function TestInfoBoxScene:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "box",
            title = "Box",
            scene = "outfit_infobox",
            details = { infoBoxTitle = "Outfit", climate = "cold", price = { gold = 3 } },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestInfoBoxScene:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestInfoBoxScene:test_info_box_shows_its_title()
    lu.assertEquals(self.mock.text(self.mock.get("GenericShop.InfoBoxName")), "Outfit")
end

function TestInfoBoxScene:test_climate_shows_its_effectiveness()
    lu.assertEquals(self.mock.get("GenericShop.Scene.OutfitWeather.Effectiveness"), 2)
end

function TestInfoBoxScene:test_gold_price_shows_as_gold()
    lu.assertTrue(self.mock.get("GenericShop.Scene.price_details.isGoldPrice"))
end

TestSliderRow = {}

function TestSliderRow:setUp()
    self.mock = Shop.Start()
    self.log = {}
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "sl",
            title = "Slider",
            scene = "slider",
            items = {
                {
                    label = "Amount",
                    slider = { value = 4, max = 10, reachable = 8 },
                    onChange = function(event)
                        self.log.slider = event.value
                    end,
                },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestSliderRow:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestSliderRow:test_slider_shows_its_value()
    lu.assertEquals(self.mock.get("GenericShop.Scene.SliderCurrent"), 4)
end

function TestSliderRow:test_slider_is_enabled_by_default()
    lu.assertTrue(self.mock.get("GenericShop.Scene.SliderEnabled"))
end

function TestSliderRow:test_slider_clamps_to_its_reachable_value()
    self.mock.player.adjust(10)
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.get("GenericShop.Scene.SliderCurrent"), 8)
end

function TestSliderRow:test_slider_runs_onChange_with_the_clamped_value()
    self.mock.player.adjust(10)
    Shop.Settle(self.mock)

    lu.assertEquals(self.log.slider, 8)
end

TestToast = {}

function TestToast:setUp()
    self.mock = Shop.Start()
    Shop.CreateStore(self.mock, {})
    Shop.Call(self.mock, function(api)
        api.ShowToast({
            title = "Store",
            text = "New stock",
            opens = "store",
            focus = "tools",
        })
    end)
    self.mock.ticks(70)
    -- The feed launches the shop itself
    self.mock.globals.LaunchUiappWithEntry("shop_menu", "generic_shop")
    Shop.Settle(self.mock, 8)
end

function TestToast:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestToast:test_toast_opens_its_menu()
    lu.assertEquals(self.mock.player.title(), "General Store")
end

function TestToast:test_toast_focuses_its_row()
    lu.assertEquals(self.mock.shopApp.focus, 1)
end

TestCardOverShop = {}

function TestCardOverShop:setUp()
    self.mock = Shop.Start()
    local store = Shop.CreateStore(self.mock, {})
    Shop.Call(self.mock, function()
        store:Open()
    end)
    Shop.Settle(self.mock)
    Shop.Call(self.mock, function(api)
        api.ShowCard({ title = "Mustang", text = "Fast" })
    end)
    Shop.Settle(self.mock, 200)
end

function TestCardOverShop:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestCardOverShop:test_card_hides_the_shop()
    lu.assertFalse(Shop.IsOpen(self.mock))
end

function TestCardOverShop:test_card_shows_its_title()
    lu.assertEquals(self.mock.get("InfoBox.itemLabel"), "Mustang")
end

function TestCardOverShop:test_shop_comes_back_after_CloseCard()
    Shop.Call(self.mock, function(api)
        api.CloseCard()
    end)
    Shop.Settle(self.mock, 8)

    lu.assertTrue(Shop.IsOpen(self.mock))
end

TestCardEntry = {}

function TestCardEntry:setUp()
    self.mock = Shop.Start()
end

function TestCardEntry:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Shows a card as the consumer and gets the entry point it launched with.
---@param card table The card's keys.
---@return integer? entry
function TestCardEntry:ShowCard(card)
    Shop.Call(self.mock, function(api)
        api.ShowCard(card)
    end)
    Shop.Settle(self.mock, 4)
    return self.mock.cardEntry
end

function TestCardEntry:test_plain_card_uses_the_plain_entry_point()
    lu.assertEquals(
        self:ShowCard({
            title = "T",
            text = "Text",
        }),
        self.mock.joaat("info_card_entry_point")
    )
end

function TestCardEntry:test_card_with_only_a_tip_keeps_the_plain_entry_point()
    self:ShowCard({ title = "T", text = "Text" })
    Shop.Call(self.mock, function(api)
        api.CloseCard()
    end)
    Shop.Settle(self.mock, 2)
    self.mock.cardEntry = nil

    local entry = self:ShowCard({ title = "T", text = "Text", tip = "Tip" })

    lu.assertEquals(entry, self.mock.joaat("info_card_entry_point"))
end

os.exit(lu.LuaUnit.run())
