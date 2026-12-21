-- Integration tests for native-shop, run against the mock: SetText replaces
-- and restores a game text, and a consumer's shop and card go when it stops

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- A game text the shop shows
local TEXT_KEY <const> = "SHOP_WEAPON_STAT_DAMAGE"

--- Opens a menu of the consumer "shop".
---@param Mock table The mock.
local function openStore(Mock)
    ShopTest.Call(Mock, function(shop)
        local menu = shop.CreateMenu({
            id = "store",
            title = "Store",
            items = { { id = "beans", label = "Canned Beans" } },
        })
        menu:Open()
    end)
    ShopTest.Settle(Mock)
end

--- Sets a game text as the consumer "shop".
---@param Mock table The mock.
---@param text string? Nil restores the game's.
local function setText(Mock, text)
    ShopTest.Call(Mock, function(shop)
        shop.SetText(TEXT_KEY, text)
    end)
end

TestShopSetText = {}

function TestShopSetText:setUp()
    self.mock = ShopTest.Start()
    openStore(self.mock)
end

function TestShopSetText:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopSetText:test_replaces_game_text()
    setText(self.mock, "Power")
    ShopTest.Settle(self.mock, 4)

    lu.assertEquals(self.mock.globals.GetStringFromHashKey(TEXT_KEY), "Power")
end

function TestShopSetText:test_rebuilds_open_screen()
    local before = #self.mock.shopApp.transitions

    setText(self.mock, "Power")
    ShopTest.Settle(self.mock, 4)

    lu.assertTrue(#self.mock.shopApp.transitions > before)
end

function TestShopSetText:test_nil_restores_game_text()
    setText(self.mock, "Power")
    ShopTest.Settle(self.mock, 4)

    setText(self.mock, nil)

    lu.assertEquals(self.mock.globals.GetStringFromHashKey(TEXT_KEY), "Damage")
end

TestShopOwnerStop = {}

function TestShopOwnerStop:setUp()
    self.mock = ShopTest.Start()
end

function TestShopOwnerStop:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopOwnerStop:test_shop_closes_when_its_owner_stops()
    ShopTest.Call(self.mock, function(shop)
        shop.CreateMenu({ id = "unopened", title = "Unopened", items = { { label = "Row" } } })
    end)
    openStore(self.mock)

    self.mock.stop(ShopTest.CONSUMER)
    ShopTest.Settle(self.mock, 3)

    lu.assertEquals(self.mock.globals.IsUiappRunning("shop_menu"), 0)
end

function TestShopOwnerStop:test_owner_stop_frees_its_key_binding()
    ShopTest.Call(self.mock, function(shop)
        shop.CreateMenu({ id = "store", title = "Store", items = { { label = "Row" } } })
        shop.BindKey("store", { control = "INPUT_PHOTO_MODE" })
    end)

    self.mock.stop(ShopTest.CONSUMER)
    ShopTest.Settle(self.mock, 2)

    ShopTest.StartConsumer(self.mock, "other")
    local unbind = ShopTest.CallAs(self.mock, "other", function(shop)
        shop.CreateMenu({ id = "store", title = "Store", items = { { label = "Row" } } })
        return shop.BindKey("store", { control = "INPUT_PHOTO_MODE" })
    end)
    lu.assertIsFunction(unbind)
end

function TestShopOwnerStop:test_owner_stop_forgets_its_permissions()
    ShopTest.Call(self.mock, function(shop)
        shop.SetPermission("edit", { allowed = true })
    end)

    self.mock.stop(ShopTest.CONSUMER)
    ShopTest.Settle(self.mock, 2)
    ShopTest.StartConsumer(self.mock, ShopTest.CONSUMER)

    local allowed = ShopTest.Call(self.mock, function(shop)
        return shop.IsAllowed("edit")
    end)
    lu.assertFalse(allowed)
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "used before it is set"), 1)
end

function TestShopOwnerStop:test_owner_stop_takes_its_menus_cooldowns()
    local definition = {
        id = "cooling",
        title = "Cooling",
        items = { { id = "row", label = "Row", cooldown = 5000, onSelect = function() end } },
    }
    ShopTest.Call(self.mock, function(shop)
        shop.CreateMenu(definition):Open()
    end)
    ShopTest.Settle(self.mock)
    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    self.mock.stop(ShopTest.CONSUMER)
    ShopTest.Settle(self.mock, 3)
    ShopTest.StartConsumer(self.mock, ShopTest.CONSUMER)
    ShopTest.Call(self.mock, function(shop)
        shop.CreateMenu(definition):Open()
    end)
    ShopTest.Settle(self.mock)

    lu.assertTrue(ShopTest.IsPromptEnabled(self.mock, "select"))
end

function TestShopOwnerStop:test_card_closes_when_its_owner_stops()
    ShopTest.StartConsumer(self.mock, "carder")
    ShopTest.CallAs(self.mock, "carder", function(shop)
        shop.ShowCard({ title = "Card", text = "Text" })
    end)
    ShopTest.Settle(self.mock, 3)
    lu.assertTrue(self.mock.get("InfoBox.isVisible"))

    self.mock.stop("carder")
    ShopTest.Settle(self.mock, 2)

    lu.assertFalse(self.mock.get("InfoBox.isVisible"))
end

os.exit(lu.LuaUnit.run())
