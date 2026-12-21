-- Integration tests for native-shop's owned items, quantity rows, patching
-- and sorting items, opening over another shop and notices held while the
-- shop shows

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local PRICE <const> = "GenericShop.Scene.price_details."

--- Makes the "owned" menu, with owned items and a quantity row, and the
--- "owned_grid" grid menu with an owned tile.
---@param Mock table The mock.
---@return table calls What the quantity row's handlers got: change, select.
local function createOwnedMenus(Mock)
    local calls = {}
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "owned",
            title = "Owned",
            scene = "description",
            onSelect = function() end,
            items = {
                { id = "hat", label = "Hat", owned = true, price = { cash = 3, label = "Cost" } },
                {
                    id = "coat",
                    label = "Coat",
                    owned = true,
                    price = { cash = 5 },
                    prompts = { select = "Wear" },
                },
                {
                    id = "beans",
                    label = "Beans",
                    price = { cash = 0.5, was = 1 },
                    quantity = { value = 1, min = 1, max = 3 },
                    onChange = function(event)
                        calls.change = { event.quantity, event.previous }
                    end,
                    onSelect = function(event)
                        calls.select = event.quantity
                    end,
                },
            },
        })
        api.CreateMenu({
            id = "owned_grid",
            title = "Grid",
            scene = "grid",
            items = {
                { id = "tile", image = { "inventory_items", "consumable_apple" }, owned = true },
            },
        })
    end)
    return calls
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

--- Focuses the beans row and raises its quantity a number of times.
---@param Mock table The mock.
---@param steps integer
local function raiseBeans(Mock, steps)
    Mock.player.focus(2)
    Mock.ticks(6)
    for _ = 1, steps do
        Mock.player.adjust(1)
    end
    Mock.ticks(6)
end

TestOwnedItems = {}

function TestOwnedItems:setUp()
    self.mock = Shop.Start()
    self.calls = createOwnedMenus(self.mock)
    open(self.mock, "owned")
end

function TestOwnedItems:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestOwnedItems:test_owned_item_shows_owned_price_text()
    lu.assertEquals(self.mock.get(PRICE .. "rightPriceRawText"), "Owned")
end

function TestOwnedItems:test_owned_priced_row_stays_inventory_row()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(0).hash, "GSUI_INVENTORY_LIST_ITEM"))
end

function TestOwnedItems:test_owned_row_hides_its_price()
    lu.assertFalse(self.mock.player.row(0).forSale)
end

function TestOwnedItems:test_owned_row_shows_its_tick()
    lu.assertTrue(self.mock.player.row(0).owned)
end

function TestOwnedItems:test_unowned_row_keeps_its_price()
    lu.assertTrue(self.mock.player.row(2).forSale)
end

function TestOwnedItems:test_owned_price_keeps_its_label()
    lu.assertEquals(self.mock.get(PRICE .. "purchaseLabel"), "Cost")
end

function TestOwnedItems:test_owned_item_has_no_select()
    lu.assertNil(self.mock.player.prompt("select"))
end

function TestOwnedItems:test_owned_item_shows_its_own_select()
    self.mock.player.down()
    self.mock.ticks(6)

    local prompt = self.mock.player.prompt("select")

    lu.assertEquals(prompt and prompt.label, "Wear")
end

function TestOwnedItems:test_quantity_row_shows_adjust()
    self.mock.player.down()
    self.mock.ticks(6)
    self.mock.player.down()
    self.mock.ticks(6)

    lu.assertNotNil(self.mock.player.prompt("adjust"))
end

function TestOwnedItems:test_label_shows_quantity()
    raiseBeans(self.mock, 1)

    lu.assertEquals(self.mock.player.rowLabel(2), "2x Beans")
end

function TestOwnedItems:test_price_is_quantity_total()
    raiseBeans(self.mock, 1)

    lu.assertEquals(self.mock.get(PRICE .. "purchasePrice"), 100)
end

function TestOwnedItems:test_old_price_is_quantity_total()
    raiseBeans(self.mock, 1)

    lu.assertEquals(self.mock.get(PRICE .. "purchaseModifiedPrice"), 200)
end

function TestOwnedItems:test_onChange_gets_quantity_and_previous()
    raiseBeans(self.mock, 1)

    lu.assertEquals(self.calls.change, { 2, 1 })
end

function TestOwnedItems:test_quantity_stops_at_max()
    raiseBeans(self.mock, 3)

    lu.assertEquals(self.mock.player.rowLabel(2), "3x Beans")
end

function TestOwnedItems:test_onSelect_gets_quantity()
    raiseBeans(self.mock, 3)

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.calls.select, 3)
end

--- Patches the hat's label and resets the beans' quantity with UpdateItems.
---@param Mock table The mock.
local function patchItems(Mock)
    Shop.Call(Mock, function(api)
        api.GetMenu("owned"):UpdateItems({
            hat = { label = "Old Hat" },
            beans = { quantity = { value = 1 } },
        })
    end)
    Mock.ticks(6)
end

--- Sorts the "owned" menu by label, last first.
---@param Mock table The mock.
local function sortDescending(Mock)
    Shop.Call(Mock, function(api)
        api.GetMenu("owned"):SortItems(function(first, second)
            return first:GetLabel() > second:GetLabel()
        end)
    end)
    Mock.ticks(6)
end

function TestOwnedItems:test_UpdateItems_patches_first_item()
    raiseBeans(self.mock, 3)

    patchItems(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(0), "Old Hat")
end

function TestOwnedItems:test_UpdateItems_merges_quantity_of_second_item()
    raiseBeans(self.mock, 3)

    patchItems(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(2), "Beans")
end

function TestOwnedItems:test_SortItems_orders_rows()
    patchItems(self.mock)

    sortDescending(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(0), "Old Hat")
    lu.assertEquals(self.mock.player.rowLabel(2), "Beans")
end

function TestOwnedItems:test_SortItems_order_reaches_handles()
    patchItems(self.mock)

    sortDescending(self.mock)

    local id = Shop.Call(self.mock, function(api)
        return api.GetMenu("owned"):GetItems()[2].id
    end)
    lu.assertEquals(id, "coat")
end

function TestOwnedItems:test_Open_fails_while_another_shop_is_open()
    local opened = Shop.Call(self.mock, function(api)
        return (api.GetMenu("owned_grid"):Open())
    end)

    lu.assertFalse(opened)
end

--- Opens the grid menu over the open shop with replace.
---@param Mock table The mock.
---@return boolean? replaced What Open returned.
local function openReplacing(Mock)
    local replaced = Shop.Call(Mock, function(api)
        return api.GetMenu("owned_grid"):Open({ replace = true })
    end)
    Mock.ticks(12)
    return replaced
end

function TestOwnedItems:test_Open_with_replace_closes_open_shop_first()
    local replaced = openReplacing(self.mock)

    lu.assertTrue(replaced)
end

function TestOwnedItems:test_Open_with_replace_shows_new_menu()
    openReplacing(self.mock)

    local shown = Shop.Call(self.mock, function(api)
        return api.GetMenu("owned_grid"):IsShown()
    end)

    lu.assertTrue(shown)
end

function TestOwnedItems:test_owned_tile_gets_owned_stamp()
    openReplacing(self.mock)

    lu.assertNotNil(self.mock.player.row(0).rightImageTexture)
end

--- Counts the help notices posted to the feed so far.
---@param Mock table The mock.
---@return integer
local function countNotices(Mock)
    local count = 0
    for _, call in ipairs(Mock.natives or {}) do
        if call.hash == 0x049D5C615BD38BAD then -- _DISPLAY_HELP_TEXT
            count = count + 1
        end
    end

    return count
end

--- Sends a notice through NativeShop.Notify.
---@param Mock table The mock.
---@param text string
local function notify(Mock, text)
    Shop.Call(Mock, function(api)
        api.Notify(text, 2000)
    end)
end

--- Sends a notice with debug mode on.
---@param Mock table The mock.
---@param text string
local function notifyInDebug(Mock, text)
    Shop.Call(Mock, function(api)
        api.SetDebug(true)
        api.Notify(text, 2000)
    end)
end

TestHeldNotices = {}

function TestHeldNotices:setUp()
    self.mock = Shop.Start()
    createOwnedMenus(self.mock)
    open(self.mock, "owned")
    self.mock.natives = {}
end

function TestHeldNotices:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestHeldNotices:test_Notify_holds_notice_while_shop_is_open()
    notify(self.mock, "Hello")

    lu.assertEquals(countNotices(self.mock), 0)
end

function TestHeldNotices:test_Notify_warns_in_debug_while_shop_is_open()
    notifyInDebug(self.mock, "Hello again")

    lu.assertTrue(Shop.HasLog(self.mock, "NativeShop.Notify was called while the shop is open"))
end

function TestHeldNotices:test_Notify_holds_notice_in_debug_too()
    notifyInDebug(self.mock, "Hello again")

    lu.assertEquals(countNotices(self.mock), 0)
end

function TestHeldNotices:test_held_notices_post_once_shop_closes()
    notify(self.mock, "Hello")
    notifyInDebug(self.mock, "Hello again")

    Shop.Call(self.mock, function(api)
        api.Close()
    end)

    lu.assertEquals(countNotices(self.mock), 2)
end

--- Closes the shop and lets the close finish.
---@param Mock table The mock.
local function closeShop(Mock)
    Shop.Call(Mock, function(api)
        api.Close()
    end)
    Mock.ticks(12)
end

function TestHeldNotices:test_Notify_posts_at_once_while_shop_is_closed()
    closeShop(self.mock)

    notify(self.mock, "Closed now")

    lu.assertEquals(countNotices(self.mock), 1)
end

function TestHeldNotices:test_Notify_does_not_warn_while_shop_is_closed()
    Shop.Call(self.mock, function(api)
        api.SetDebug(true)
    end)
    closeShop(self.mock)
    local before = #Shop.GetWarnings(self.mock)

    notify(self.mock, "Closed now")

    lu.assertEquals(#Shop.GetWarnings(self.mock), before)
end

os.exit(lu.LuaUnit.run())
