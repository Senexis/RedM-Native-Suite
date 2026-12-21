-- Integration tests for native-shop's pinned rows: rows pinned on top or at
-- the bottom stay there through the sort, the filter and the search, and do
-- not count as results

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Calls body with the "places" menu, then runs ten frames.
---@param Mock table The mock.
---@param body function Gets the menu.
local function withPlaces(Mock, body)
    Shop.Call(Mock, function(api)
        body(api.GetMenu("places"))
    end)
    Mock.ticks(10)
end

TestPinnedRows = {}

function TestPinnedRows:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "places",
            title = "Places",
            search = true,
            filter = { options = { { id = "town", label = "Towns" } } },
            sort = { options = { { key = "label", label = "Name" } } },
            items = {
                { id = "valentine", label = "Valentine", filter = "town" },
                { id = "apply", label = "Apply", pin = "bottom" },
                { id = "add", label = "Add New", pin = "top" },
                { id = "camp", label = "Camp" },
                { id = "import", label = "Import", pin = "top" },
                { id = "blackwater", label = "Blackwater", filter = "town" },
            },
        })
        api.CreateMenu({
            id = "pins_only",
            title = "Pins Only",
            items = {
                { id = "close", label = "Close", pin = "bottom" },
                { id = "add", label = "Add New", pin = "top" },
            },
        })
        api.Open("places")
    end)
    self.mock.ticks(6)
end

function TestPinnedRows:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestPinnedRows:test_core_rows_and_items_show()
    lu.assertEquals(self.mock.shopApp.size, 9)
end

function TestPinnedRows:test_top_pins_show_under_core_rows_in_their_order()
    lu.assertEquals(self.mock.player.rowLabel(3), "Add New")
    lu.assertEquals(self.mock.player.rowLabel(4), "Import")
end

function TestPinnedRows:test_unpinned_rows_keep_their_order()
    lu.assertEquals(self.mock.player.rowLabel(5), "Valentine")
end

function TestPinnedRows:test_bottom_pin_shows_last()
    lu.assertEquals(self.mock.player.rowLabel(8), "Apply")
end

function TestPinnedRows:test_sort_leaves_pinned_rows_in_place()
    self.mock.player.focus(2)
    self.mock.ticks(2)

    self.mock.player.adjust(1)
    self.mock.ticks(5)

    lu.assertEquals(self.mock.player.rowLabel(3), "Add New")
    lu.assertEquals(self.mock.player.rowLabel(5), "Blackwater")
    lu.assertEquals(self.mock.player.rowLabel(8), "Apply")
end

function TestPinnedRows:test_filter_shows_pinned_rows()
    withPlaces(self.mock, function(menu)
        menu:SetFilterChoice("town")
    end)

    lu.assertEquals(self.mock.shopApp.size, 8)
    lu.assertEquals(self.mock.player.rowLabel(3), "Add New")
    lu.assertEquals(self.mock.player.rowLabel(7), "Apply")
end

function TestPinnedRows:test_search_without_results_keeps_pinned_rows_around_no_results()
    withPlaces(self.mock, function(menu)
        menu:SetFilterChoice("town")
    end)

    withPlaces(self.mock, function(menu)
        menu:SetSearchText("zz")
    end)

    lu.assertEquals(self.mock.player.rowLabel(2), "Add New")
    lu.assertEquals(self.mock.player.rowLabel(4), "No Results")
    lu.assertEquals(self.mock.player.rowLabel(5), "Apply")
end

--- Goes to the "pins_only" menu, whose rows are all pinned.
---@param Mock table The mock.
local function goToPinsOnly(Mock)
    Shop.Call(Mock, function(api)
        api.GoTo("pins_only")
    end)
    Mock.ticks(10)
end

function TestPinnedRows:test_pins_without_search()
    goToPinsOnly(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(0), "Add New")
    lu.assertEquals(self.mock.player.rowLabel(2), "Close")
end

function TestPinnedRows:test_empty_shows_when_only_pinned_rows()
    goToPinsOnly(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(1), "Empty")
end

os.exit(lu.LuaUnit.run())
