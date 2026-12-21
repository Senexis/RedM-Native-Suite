-- Integration tests for native-shop's rows filled from the game's item
-- database: labels, descriptions, images, prices, effects, weapon stats and
-- warmth

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local DESCRIPTION <const> = "GenericShop.Scene.ItemDescription.Text"

--- Adds the apple and bread to the item database and makes the "cat" list
--- and "cat_grid" grid menus of them.
---@param Mock table The mock.
local function createCatalogueMenus(Mock)
    Mock.catalogue.CONSUMABLE_APPLE = {
        label = "Apple",
        description = "A crisp apple.",
        dict = "inventory_items",
        texture = "consumable_apple",
    }
    Mock.catalogue.CONSUMABLE_BREAD = { label = "Bread", description = "A loaf." }
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "cat",
            title = "Catalogue",
            scene = "description",
            items = {
                { id = "apple", itemDatabase = "CONSUMABLE_APPLE" },
                { id = "own", itemDatabase = "CONSUMABLE_APPLE", label = "My apple" },
                { id = "missing", itemDatabase = "NOT_AN_ITEM", label = "Missing" },
            },
        })
        api.CreateMenu({
            id = "cat_grid",
            title = "Grid",
            scene = "grid",
            items = { { id = "apple", itemDatabase = "CONSUMABLE_APPLE" } },
        })
    end)
end

--- Calls body with the "apple" item of the "cat" menu.
---@param Mock table The mock.
---@param body function Gets the item.
---@return any ... What body returns.
local function withApple(Mock, body)
    return Shop.Call(Mock, function(api)
        return body(api.GetMenu("cat"):GetItem("apple"), api)
    end)
end

--- Opens a menu by id and lets it show.
---@param Mock table The mock.
---@param id string
local function open(Mock, id)
    Shop.Call(Mock, function(api)
        api.GetMenu(id):Open()
    end)
    Mock.ticks(6)
end

TestCatalogueItems = {}

function TestCatalogueItems:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.SetDebug(false)
    end)
    createCatalogueMenus(self.mock)
end

function TestCatalogueItems:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCatalogueItems:test_row_label_comes_from_catalogue()
    open(self.mock, "cat")

    lu.assertEquals(self.mock.player.rowLabel(0), "Apple")
end

function TestCatalogueItems:test_description_comes_from_catalogue()
    open(self.mock, "cat")

    lu.assertEquals(self.mock.text(self.mock.get(DESCRIPTION)), "A crisp apple.")
end

function TestCatalogueItems:test_item_label_wins_over_catalogue()
    open(self.mock, "cat")

    lu.assertEquals(self.mock.player.rowLabel(1), "My apple")
end

function TestCatalogueItems:test_unknown_item_warns()
    open(self.mock, "cat")

    local warned = false
    for _, warning in ipairs(Shop.GetWarnings(self.mock)) do
        warned = warned or warning:find("has no item") ~= nil
    end
    lu.assertTrue(warned)
end

function TestCatalogueItems:test_debug_turned_on_later_logs_catalogue_items_on_entering()
    open(self.mock, "cat")
    Shop.Call(self.mock, function(api)
        api.Close()
        api.SetDebug(true)
    end)
    self.mock.ticks(2)
    self.mock.log = {}

    open(self.mock, "cat")

    local dumped = false
    for _, warning in ipairs(Shop.GetWarnings(self.mock)) do
        dumped = dumped or warning:find("'apple'.*label \"Apple\".*textures: inventory_items/consumable_apple") ~= nil
    end
    lu.assertTrue(dumped)
end

function TestCatalogueItems:test_GetImage_returns_nil_on_text_row()
    open(self.mock, "cat")

    local image = withApple(self.mock, function(item)
        return item:GetImage()
    end)

    lu.assertNil(image)
end

function TestCatalogueItems:test_label_set_later_wins_over_catalogue()
    open(self.mock, "cat")

    withApple(self.mock, function(item)
        item:SetLabel("Renamed")
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.rowLabel(0), "Renamed")
end

function TestCatalogueItems:test_unsetting_label_brings_catalogue_label_back()
    open(self.mock, "cat")
    withApple(self.mock, function(item)
        item:SetLabel("Renamed")
    end)
    self.mock.ticks(6)

    withApple(self.mock, function(item, api)
        item:Set("label", api.unset)
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.rowLabel(0), "Apple")
end

function TestCatalogueItems:test_SetItemDatabase_refills_label()
    open(self.mock, "cat")

    withApple(self.mock, function(item)
        item:SetItemDatabase("CONSUMABLE_BREAD")
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.rowLabel(0), "Bread")
end

function TestCatalogueItems:test_SetItemDatabase_refills_description()
    open(self.mock, "cat")

    withApple(self.mock, function(item)
        item:SetItemDatabase("CONSUMABLE_BREAD")
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.text(self.mock.get(DESCRIPTION)), "A loaf.")
end

function TestCatalogueItems:test_tile_gets_catalogue_image()
    open(self.mock, "cat_grid")

    local row = self.mock.player.row(0)

    lu.assertTrue(Shop.IsHash(self.mock, row.texture, "consumable_apple"))
    lu.assertTrue(Shop.IsHash(self.mock, row.textureDictionary, "inventory_items"))
end

--- Adds priced items to the item database and makes the "prices" menu of
--- them, with a description scene, and the "prices_menu" plain list.
---@param Mock table The mock.
local function createPriceMenus(Mock)
    Mock.catalogue.PRICE_CASH = {
        label = "Cash",
        costs = { COST_SHOP_DEFAULT = { { "CURRENCY_CASH", 125 } } },
    }
    Mock.catalogue.PRICE_GOLD = {
        label = "Gold",
        costs = { COST_GOLD = { { "CURRENCY_GOLD_BAR", 350 } } },
    }
    Mock.catalogue.PRICE_BOTH = {
        label = "Both",
        costs = {
            COST_GOLD = { { "CURRENCY_GOLD_BAR", 100 } },
            COST_SHOP_DEFAULT = { { "CURRENCY_CASH", 900 } },
        },
    }
    Mock.catalogue.PRICE_FREE = {
        label = "Free",
        costs = { COST_FREE = { { "CURRENCY_CASH", 0 } } },
    }
    Mock.catalogue.PRICE_NONE = { label = "None" }
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "prices",
            title = "Prices",
            scene = "description",
            items = {
                { id = "cash", itemDatabase = "PRICE_CASH" },
                { id = "gold", itemDatabase = "PRICE_GOLD" },
                { id = "both", itemDatabase = "PRICE_BOTH" },
                { id = "free", itemDatabase = "PRICE_FREE" },
                { id = "none", itemDatabase = "PRICE_NONE" },
                { id = "own", itemDatabase = "PRICE_CASH", price = { cash = 3 } },
            },
        })
        api.CreateMenu({
            id = "prices_menu",
            title = "Prices",
            items = { { id = "cash", itemDatabase = "PRICE_CASH" } },
        })
    end)
end

--- Gets an item's price as its getter returns it.
---@param Mock table The mock.
---@param menu string The menu's id.
---@param id string The item's id.
---@return table?
local function getPrice(Mock, menu, id)
    return Shop.Call(Mock, function(api)
        return api.GetMenu(menu):GetItem(id):GetPrice()
    end)
end

TestCataloguePrices = {}

function TestCataloguePrices:setUp()
    self.mock = Shop.Start()
    createPriceMenus(self.mock)
end

function TestCataloguePrices:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCataloguePrices:test_cash_comes_from_shop_default_cost()
    local price = getPrice(self.mock, "prices", "cash")

    lu.assertEquals(price and price.cash, 1.25)
end

function TestCataloguePrices:test_gold_rounds_down_to_whole_bars()
    local price = getPrice(self.mock, "prices", "gold")

    lu.assertEquals(price and price.gold, 3)
end

function TestCataloguePrices:test_default_cost_wins_over_gold()
    local price = getPrice(self.mock, "prices", "both")

    lu.assertEquals(price and price.cash, 9)
end

function TestCataloguePrices:test_free_item_costs_nothing()
    local price = getPrice(self.mock, "prices", "free")

    lu.assertEquals(price and price.cash, 0)
end

function TestCataloguePrices:test_item_without_cost_has_no_price()
    local price = getPrice(self.mock, "prices", "none")

    lu.assertNil(price)
end

function TestCataloguePrices:test_item_price_wins_over_catalogue()
    local price = getPrice(self.mock, "prices", "own")

    lu.assertEquals(price.cash, 3)
end

function TestCataloguePrices:test_price_is_not_filled_on_scene_without_one()
    local price = getPrice(self.mock, "prices_menu", "cash")

    lu.assertNil(price)
end

function TestCataloguePrices:test_footer_shows_price_in_cents()
    open(self.mock, "prices")

    lu.assertEquals(self.mock.get("GenericShop.Scene.price_details.purchasePrice"), 125)
end

function TestCataloguePrices:test_merged_price_patch_keeps_catalogue_amount_and_adds_keys()
    open(self.mock, "prices")

    Shop.Call(self.mock, function(api)
        api.GetMenu("prices"):GetItem("cash"):Update({ price = { label = "Cost" } })
    end)
    self.mock.ticks(6)

    local price = getPrice(self.mock, "prices", "cash")
    lu.assertEquals(price.cash, 1.25)
    lu.assertEquals(price.label, "Cost")
end

--- Adds a tonic, a gun and two clothes to the item database and makes the
--- "fx" effects menu and "gun" weapon menu of them.
---@param Mock table The mock.
local function createEffectsMenus(Mock)
    Mock.catalogue.CONSUMABLE_TONIC = {
        label = "Tonic",
        effects = {
            { type = "EFFECT_HEALTH", value = 3, duration = 2 },
            { type = "EFFECT_STAMINA_CORE_GOLD", value = 1 },
            { type = "EFFECT_HORSE_HEALTH", value = 2 },
        },
    }
    Mock.catalogue.WEAPON_TEST = {
        label = "Test gun",
        description = "A gun.",
        weapon = {
            [0xF01DB3AC] = 30,
            [0x624213C0] = 50,
            [0x3AA14E2E] = 20,
            [0x91548886] = 40,
            [0x7988865E] = 60,
        },
    }
    Mock.catalogue.CLOTHING_TEST = { label = "Coat", description = "Warm.", tags = { -923980501 } }
    Mock.catalogue.CLOTHING_LISTED = { label = "Hat", listTags = { 0xCF0F873A } }
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "fx",
            title = "Effects",
            scene = "effects",
            items = {
                { id = "tonic", itemDatabase = "CONSUMABLE_TONIC" },
                { id = "coat", itemDatabase = "CLOTHING_TEST" },
                { id = "hat", itemDatabase = "CLOTHING_LISTED" },
            },
        })
        api.CreateMenu({
            id = "gun",
            title = "Guns",
            scene = "weapon",
            items = {
                { id = "gun", itemDatabase = "WEAPON_TEST" },
                { id = "coat", itemDatabase = "CLOTHING_TEST" },
            },
        })
    end)
end

--- Gets a key of an item through its getter.
---@param Mock table The mock.
---@param menu string The menu's id.
---@param id string The item's id.
---@param key string
---@return any
local function getKey(Mock, menu, id, key)
    return Shop.Call(Mock, function(api)
        return api.GetMenu(menu):GetItem(id):Get(key)
    end)
end

TestCatalogueEffects = {}

function TestCatalogueEffects:setUp()
    self.mock = Shop.Start()
    createEffectsMenus(self.mock)
end

function TestCatalogueEffects:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCatalogueEffects:test_effect_gets_level_and_duration()
    local effects = getKey(self.mock, "fx", "tonic", "effects")

    lu.assertEquals(effects.health.level, 3)
    lu.assertEquals(effects.health.duration, 2)
end

function TestCatalogueEffects:test_gold_core_effect_fills_stamina_core()
    local effects = getKey(self.mock, "fx", "tonic", "effects")

    lu.assertEquals(effects.staminaCore, 12)
end

function TestCatalogueEffects:test_horse_effect_fills_horse_health()
    local effects = getKey(self.mock, "fx", "tonic", "effects")

    lu.assertEquals(effects.healthHorse, 2)
end

function TestCatalogueEffects:test_warmth_comes_from_tags()
    lu.assertEquals(getKey(self.mock, "fx", "coat", "warmth"), 3)
end

function TestCatalogueEffects:test_warmth_comes_from_tag_list()
    lu.assertEquals(getKey(self.mock, "fx", "hat", "warmth"), 2)
end

function TestCatalogueEffects:test_weapon_stats_come_from_catalogue()
    local stats = getKey(self.mock, "gun", "gun", "weaponStats")

    lu.assertEquals(stats, { power = 30, range = 50, accuracy = 20, fireRate = 40, reload = 60 })
end

function TestCatalogueEffects:test_description_gives_way_to_weapon_bars()
    lu.assertNil(getKey(self.mock, "gun", "gun", "description"))
end

function TestCatalogueEffects:test_description_stays_on_item_without_weapon_bars()
    lu.assertEquals(getKey(self.mock, "gun", "coat", "description"), "Warm.")
end

function TestCatalogueEffects:test_clothing_has_no_weapon_stats()
    lu.assertNil(getKey(self.mock, "gun", "coat", "weaponStats"))
end

function TestCatalogueEffects:test_item_weapon_stats_win_over_catalogue()
    Shop.Call(self.mock, function(api)
        api.GetMenu("gun"):GetItem("gun"):Set("weaponStats", { power = 90 })
    end)

    lu.assertEquals(getKey(self.mock, "gun", "gun", "weaponStats").power, 90)
end

function TestCatalogueEffects:test_unsetting_weapon_stats_brings_catalogue_back()
    Shop.Call(self.mock, function(api)
        api.GetMenu("gun"):GetItem("gun"):Set("weaponStats", { power = 90 })
    end)

    Shop.Call(self.mock, function(api)
        api.GetMenu("gun"):GetItem("gun"):Set("weaponStats", api.unset)
    end)

    lu.assertEquals(getKey(self.mock, "gun", "gun", "weaponStats").power, 30)
end

function TestCatalogueEffects:test_health_effect_shows_in_health_field()
    open(self.mock, "fx")

    lu.assertEquals(self.mock.get("GenericShop.Effects.health"), 3)
end

function TestCatalogueEffects:test_stamina_core_shows_in_stamina_core_field()
    open(self.mock, "fx")

    lu.assertEquals(self.mock.get("GenericShop.Effects.staminaCore"), 12)
end

function TestCatalogueEffects:test_effects_are_not_filled_on_scene_without_them()
    open(self.mock, "fx")
    Shop.Close(self.mock)

    Shop.Call(self.mock, function(api)
        api.GetMenu("fx"):Update({ scene = "menu" })
    end)

    lu.assertNil(getKey(self.mock, "fx", "tonic", "effects"))
end

os.exit(lu.LuaUnit.run())
