-- Integration tests for native-shop's row styles, run against the mock: grid
-- tiles with their price footer, the inventory style's rows and a tile that
-- shows a generated swatch

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestGridRows = {}

function TestGridRows:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "grid",
            title = "Grid",
            scene = "grid",
            items = {
                {
                    label = "t",
                    image = { "inventory_items", "consumable_apple" },
                    price = { cash = 2 },
                },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestGridRows:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestGridRows:test_grid_scene_shows_tiles()
    lu.assertEquals(self.mock.player.row(0).hash, self.mock.joaat("GSUI_GRID_ITEM"))
end

function TestGridRows:test_grid_scene_shows_the_price_footer()
    lu.assertTrue(self.mock.get("GenericShop.Scene.ItemPriceFooterVisible"))
end

TestInventoryRows = {}

function TestInventoryRows:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "inv",
            title = "Inv",
            style = "inventory",
            scene = "description",
            items = {
                {
                    label = "Hat",
                    price = { gold = 5 },
                    warmth = 2,
                    business = { text = "x" },
                },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestInventoryRows:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestInventoryRows:test_menu_style_sets_the_row_template()
    lu.assertEquals(self.mock.player.row(0).hash, self.mock.joaat("GSUI_INVENTORY_LIST_ITEM"))
end

function TestInventoryRows:test_inventory_row_is_for_sale()
    lu.assertTrue(self.mock.player.row(0).forSale)
end

function TestInventoryRows:test_gold_price_shows_on_the_row_in_bars()
    lu.assertTrue(self.mock.player.row(0).useGoldPrice)
    lu.assertEquals(self.mock.player.row(0).price, 5)
end

function TestInventoryRows:test_warmth_shows()
    lu.assertEquals(self.mock.get("GenericShop.Scene.ItemWeather.Warmth"), 2)
end

TestGeneratedTile = {}

function TestGeneratedTile:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "tiles",
            title = "Tiles",
            scene = "menu",
            items = { { id = "plain", label = "Plain" } },
        })
        menu:Update({ scene = "grid" })
        menu:SetItems({
            {
                id = "tile",
                label = "Tile",
                style = "tile",
                image = { generate = "CLOTHING_ITEM_M_BANDOLIER_000_TINT_001", ped = "male" },
            },
        })
        menu:Open()
    end)
    Shop.Settle(self.mock)
end

function TestGeneratedTile:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestGeneratedTile:test_tile_shows_a_generated_swatch()
    local dictionary = self.mock.player.row(0).textureDictionary

    lu.assertTrue(dictionary == "SwatchTxd" or Shop.IsHash(self.mock, dictionary, "SwatchTxd"))
end

os.exit(lu.LuaUnit.run())
