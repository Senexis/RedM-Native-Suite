-- Integration tests for changing a native-shop menu while it shows, run
-- against the mock: setters, added, removed and hidden rows, scene switches
-- and rows whose template changes

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestLiveUpdates = {}

function TestLiveUpdates:setUp()
    self.mock = Shop.Start()
    self.store = Shop.CreateStore(self.mock, {})
    Shop.Call(self.mock, function()
        self.store:Open({ focus = "beans" })
    end)
    Shop.Settle(self.mock)
end

function TestLiveUpdates:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Calls body as the consumer with the store menu, then runs frames.
---@param body function Gets the store menu.
---@param frames integer
---@return any result What body returns.
function TestLiveUpdates:Change(body, frames)
    local result = Shop.Call(self.mock, function()
        return body(self.store)
    end)
    Shop.Settle(self.mock, frames)
    return result
end

function TestLiveUpdates:test_SetDescription_shows_live()
    self:Change(function(store)
        store:GetItem("beans"):SetDescription("Restock in 30 s")
    end, 2)

    lu.assertEquals(self.mock.text(self.mock.get("GenericShop.Scene.ItemDescription.Text")), "Restock in 30 s")
end

function TestLiveUpdates:test_SetTitle_shows_live()
    self:Change(function(store)
        store:SetTitle("Store")
    end, 2)

    lu.assertEquals(self.mock.player.title(), "Store")
end

function TestLiveUpdates:test_AddItem_inserts_at_its_position()
    self:Change(function(store)
        store:AddItem({ id = "lamp", label = "Lantern" }, 1)
    end, 4)

    lu.assertEquals(self.mock.player.rowLabel(0), "Lantern")
    lu.assertEquals(self.mock.shopApp.size, 4)
end

function TestLiveUpdates:test_RemoveItem_takes_its_row_out()
    self:Change(function(store)
        store:AddItem({ id = "lamp", label = "Lantern" }, 1)
    end, 4)

    self:Change(function(store)
        store:RemoveItem("lamp")
    end, 4)

    lu.assertEquals(self.mock.shopApp.size, 3)
    lu.assertEquals(self.mock.player.rowLabel(0), "Canned Beans")
end

function TestLiveUpdates:test_hidden_item_leaves_the_list()
    self:Change(function(store)
        store:GetItem("beans"):Set("visible", false)
    end, 4)

    lu.assertEquals(self.mock.shopApp.size, 2)
end

function TestLiveUpdates:test_shown_again_item_comes_back()
    self:Change(function(store)
        store:GetItem("beans"):Set("visible", false)
    end, 4)

    self:Change(function(store)
        store:GetItem("beans"):Set("visible", true)
    end, 4)

    lu.assertEquals(self.mock.shopApp.size, 3)
end

function TestLiveUpdates:test_getter_reads_what_a_setter_set()
    self:Change(function(store)
        store:GetItem("beans"):SetDescription("Restock in 30 s")
    end, 2)

    local description = self:Change(function(store)
        return store:GetItem("beans"):GetDescription()
    end, 0)

    lu.assertEquals(description, "Restock in 30 s")
end

function TestLiveUpdates:test_setter_of_an_unknown_key_warns()
    self:Change(function(store)
        store:GetItem("beans"):SetNope(1)
    end, 0)

    lu.assertTrue(Shop.HasLog(self.mock, "is unknown"))
end

function TestLiveUpdates:test_SetScene_switches_the_scene_live()
    self:Change(function(store)
        store:SetScene("description_no_tabs")
    end, 6)

    lu.assertEquals(self.mock.shopApp.scene, "COUPON_MANAGEMENT")
end

TestRowsAddedWhileShown = {}

function TestRowsAddedWhileShown:setUp()
    self.mock = Shop.Start()
    self.menu = Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "grow",
            items = {
                { id = "a", label = "A" },
                { id = "b", label = "B" },
                { id = "c", label = "C" },
            },
        })
        menu:Open()
        return menu
    end)
    Shop.Settle(self.mock)
    self.mock.player.down()
    Shop.Settle(self.mock)
    self.resets = self.mock.resets or 0
    Shop.Call(self.mock, function()
        self.menu:AddItem({ id = "n1", label = "New 1" }, 2)
    end)
    Shop.Settle(self.mock)
    Shop.Call(self.mock, function()
        self.menu:AddItem({ id = "n2", label = "New 2" }, 3)
    end)
    Shop.Settle(self.mock)
end

function TestRowsAddedWhileShown:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Removes the row "n1" as the consumer.
function TestRowsAddedWhileShown:RemoveFirstAdded()
    Shop.Call(self.mock, function()
        self.menu:RemoveItem("n1")
    end)
    Shop.Settle(self.mock)
end

function TestRowsAddedWhileShown:test_collection_grows_by_the_rows_added()
    lu.assertEquals(self.mock.shopApp.size, 5)
end

function TestRowsAddedWhileShown:test_added_rows_show_at_their_positions()
    lu.assertEquals(Shop.GetRowLabels(self.mock, 5), "A,New 1,New 2,B,C")
end

function TestRowsAddedWhileShown:test_each_row_added_resets_the_list()
    -- The UI keeps the items it was given per row, so a row added in place
    -- rebuilds the list
    lu.assertEquals(self.mock.resets or 0, self.resets + 2)
end

function TestRowsAddedWhileShown:test_focus_stays_on_its_item()
    local focused = Shop.Call(self.mock, function(api)
        local _, item = api.GetCurrent()
        return item and item.id
    end)

    lu.assertEquals(focused, "b")
end

function TestRowsAddedWhileShown:test_RemoveItem_takes_its_row_out()
    self:RemoveFirstAdded()

    lu.assertEquals(Shop.GetRowLabels(self.mock, 4), "A,New 2,B,C")
end

function TestRowsAddedWhileShown:test_removing_a_row_resets_the_list_once()
    self:RemoveFirstAdded()

    lu.assertEquals(self.mock.resets or 0, self.resets + 3)
end

TestRowTemplateChange = {}

function TestRowTemplateChange:setUp()
    self.mock = Shop.Start()
    self.priced = false
    self.menu = Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "swap",
            title = "Swap",
            scene = "description",
            items = function()
                local second = { id = "b", label = "B" }
                if self.priced then
                    second.price = { cash = 1 }
                end

                return { { id = "a", label = "A" }, second }
            end,
        })
        menu:Open()
        return menu
    end)
    Shop.Settle(self.mock)
    self.resets = self.mock.resets or 0
    self.hashBefore = self.mock.player.row(1).hash
    self.priced = true
    Shop.Call(self.mock, function()
        self.menu:Refresh()
    end)
    Shop.Settle(self.mock, 8)
end

function TestRowTemplateChange:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestRowTemplateChange:test_row_takes_its_new_template()
    lu.assertNotEquals(self.mock.player.row(1).hash, self.hashBefore)
end

function TestRowTemplateChange:test_row_shows_its_new_price()
    lu.assertEquals(self.mock.player.row(1).price, 100)
end

function TestRowTemplateChange:test_new_template_resets_the_list_once()
    lu.assertEquals(self.mock.resets or 0, self.resets + 1)
end

os.exit(lu.LuaUnit.run())
