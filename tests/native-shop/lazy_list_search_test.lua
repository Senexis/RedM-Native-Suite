-- Integration tests for native-shop's lazy lists with a Search, Filter and
-- Sort row: what count and item get, the rows they show, and focus on the
-- core's rows as the count changes

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The fruits the "lazy_fruit" menu counts
local FRUITS <const> = { "Apple", "Banana", "Cherry", "Apricot", "Blueberry" }

--- Makes and opens the "lazy_fruit" menu, whose count searches, filters by
--- first letter and sorts the fruits. Its calls are kept in calls.
---@param Mock table The mock.
---@return table calls { counts, event, itemEvent, picked }
local function openLazyFruit(Mock)
    local calls = { counts = 0 }
    local shown = {}
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "lazy_fruit",
            title = "Lazy",
            scene = "menu",
            search = true,
            filter = { options = { { id = "a", label = "A" }, { id = "b", label = "B" } } },
            sort = { options = { { id = "name", label = "Name" } } },
            count = function(event)
                calls.counts = calls.counts + 1
                calls.event = event
                local list = {}
                for _, fruit in ipairs(FRUITS) do
                    if not event.filter or fruit:sub(1, 1):lower() == event.filter then
                        list[#list + 1] = fruit
                    end
                end

                shown = api.SearchList(list, event.search, function(fruit)
                    return fruit
                end, event.sort == nil)
                if event.sort then
                    table.sort(shown, function(first, second)
                        if event.sort.descending then return first > second end
                        return first < second
                    end)
                end

                return #shown
            end,
            item = function(index, event)
                calls.itemEvent = event
                return { label = shown[index], data = { fruit = shown[index] } }
            end,
            onSelect = function(event)
                calls.picked = { index = event.index, fruit = event.data and event.data.fruit }
            end,
        })
        api.GetMenu("lazy_fruit"):Open()
    end)
    Mock.ticks(6)
    return calls
end

--- Calls body with the "lazy_fruit" menu, then runs frames.
---@param Mock table The mock.
---@param body function Gets the menu.
---@param frames integer The frames to run after it.
local function withFruit(Mock, body, frames)
    Shop.Call(Mock, function(api)
        body(api.GetMenu("lazy_fruit"))
    end)
    Mock.ticks(frames)
end

TestLazyListSearch = {}

function TestLazyListSearch:setUp()
    self.mock = Shop.Start()
    self.calls = openLazyFruit(self.mock)
end

function TestLazyListSearch:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLazyListSearch:test_core_rows_and_items_show()
    local size = self.mock.shopApp.size

    lu.assertEquals(size, 8)
end

function TestLazyListSearch:test_search_filter_and_sort_rows_show_on_top()
    local player = self.mock.player

    lu.assertEquals(player.rowLabel(0), "Search")
    lu.assertEquals(player.rowLabel(1), "Filter")
    lu.assertEquals(player.rowLabel(2), "Sort")
end

function TestLazyListSearch:test_first_item_shows_under_core_rows()
    lu.assertEquals(self.mock.player.rowLabel(3), "Apple")
end

function TestLazyListSearch:test_item_gets_event_with_menu()
    lu.assertNotNil(self.calls.itemEvent and self.calls.itemEvent.menu)
end

function TestLazyListSearch:test_scrolling_does_not_count_again()
    local counts = self.calls.counts

    self.mock.player.focus(6)
    self.mock.ticks(3)

    lu.assertEquals(self.calls.counts, counts)
end

function TestLazyListSearch:test_count_gets_search()
    withFruit(self.mock, function(menu)
        menu:SetSearchText("ap")
    end, 8)

    lu.assertEquals(self.calls.event.search, "ap")
end

function TestLazyListSearch:test_search_shows_matches()
    withFruit(self.mock, function(menu)
        menu:SetSearchText("ap")
    end, 8)

    lu.assertEquals(self.mock.shopApp.size, 5)
    lu.assertEquals(self.mock.player.rowLabel(3), "Apple")
    lu.assertEquals(self.mock.player.rowLabel(4), "Apricot")
end

function TestLazyListSearch:test_count_gets_filter()
    withFruit(self.mock, function(menu)
        menu:SetFilterChoice("b")
    end, 8)

    lu.assertEquals(self.calls.event.filter, "b")
end

function TestLazyListSearch:test_filter_shows_rows_count_leaves_in()
    withFruit(self.mock, function(menu)
        menu:SetSearchText("ap")
    end, 8)

    withFruit(self.mock, function(menu)
        menu:SetSearchText(nil)
        menu:SetFilterChoice("b")
    end, 8)

    lu.assertEquals(self.mock.shopApp.size, 5)
    lu.assertEquals(self.mock.player.rowLabel(3), "Banana")
end

function TestLazyListSearch:test_count_gets_sort()
    withFruit(self.mock, function(menu)
        menu:SetSortOrder("name", true)
    end, 8)

    local sort = self.calls.event.sort
    lu.assertEquals(sort and sort.id, "name")
    lu.assertTrue(sort and sort.descending)
end

function TestLazyListSearch:test_sort_orders_rows_descending()
    withFruit(self.mock, function(menu)
        menu:SetFilterChoice("b")
    end, 8)

    withFruit(self.mock, function(menu)
        menu:SetSortOrder("name", true)
    end, 8)

    lu.assertEquals(self.mock.player.rowLabel(3), "Blueberry")
end

function TestLazyListSearch:test_select_gets_item_index_and_data()
    withFruit(self.mock, function(menu)
        menu:SetFilterChoice("b")
        menu:SetSortOrder("name", true)
    end, 8)
    self.mock.player.focus(4)
    self.mock.ticks(3)

    self.mock.player.press("select")
    self.mock.ticks(5)

    lu.assertEquals(self.calls.picked, { index = 2, fruit = "Banana" })
end

function TestLazyListSearch:test_filter_row_keeps_focus_when_choice_set()
    self.mock.player.focus(1)
    self.mock.ticks(3)

    withFruit(self.mock, function(menu)
        menu:SetFilterChoice("a")
    end, 8)

    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestLazyListSearch:test_filter_row_keeps_focus_when_choice_cleared()
    self.mock.player.focus(1)
    self.mock.ticks(3)
    withFruit(self.mock, function(menu)
        menu:SetFilterChoice("a")
    end, 8)

    withFruit(self.mock, function(menu)
        menu:SetFilterChoice(nil)
    end, 8)

    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestLazyListSearch:test_filter_row_keeps_focus_when_stepped()
    self.mock.player.focus(1)
    self.mock.ticks(3)

    local focuses = {}
    for step = 1, 3 do
        self.mock.player.adjust(1)
        self.mock.ticks(8)
        focuses[step] = self.mock.shopApp.focus
    end

    lu.assertEquals(focuses, { 1, 1, 1 })
end

function TestLazyListSearch:test_filter_row_keeps_focus_on_refresh()
    self.mock.player.focus(1)
    self.mock.ticks(3)

    withFruit(self.mock, function(menu)
        menu:Refresh()
    end, 8)

    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestLazyListSearch:test_no_results_shows_under_filter_row()
    withFruit(self.mock, function(menu)
        menu:SetSearchText("zz")
    end, 8)

    lu.assertEquals(self.mock.shopApp.size, 3)
    lu.assertEquals(self.mock.player.rowLabel(2), "No Results")
end

function TestLazyListSearch:test_Refresh_counts_again()
    local counts = self.calls.counts

    withFruit(self.mock, function(menu)
        menu:Refresh()
    end, 5)

    lu.assertTrue(self.calls.counts > counts)
end

TestLazyListFocusBack = {}

function TestLazyListFocusBack:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "lazy_parent",
            title = "Parent",
            items = { { id = "go", label = "Go", opens = "lazy_child" } },
        })
        api.CreateMenu({
            id = "lazy_child",
            title = "Child",
            parent = "lazy_parent",
            scene = "menu",
            search = true,
            filter = { options = { { id = "x", label = "X" } } },
            count = function()
                return 40
            end,
            item = function(index)
                return { label = "Item " .. index }
            end,
        })
        api.Open("lazy_parent")
    end)
    self.mock.ticks(6)
end

function TestLazyListFocusBack:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLazyListFocusBack:test_focus_is_kept_on_each_entry()
    local player = self.mock.player
    player.press("select")
    self.mock.ticks(10)
    player.focus(5)
    self.mock.ticks(3)

    local focuses = { self.mock.shopApp.focus }
    for round = 2, 3 do
        player.back()
        self.mock.ticks(10)
        player.press("select")
        self.mock.ticks(10)
        focuses[round] = self.mock.shopApp.focus
    end

    lu.assertEquals(focuses, { 5, 5, 5 })
end

TestLazyListAutoSearch = {}

function TestLazyListAutoSearch:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "lazy_auto",
            title = "Auto",
            scene = "menu",
            search = "auto",
            filter = {
                options = { { id = "few", label = "Few" }, { id = "many", label = "Many" } },
            },
            count = function(event)
                if event.filter == "few" then return 2 end
                return 40
            end,
            item = function(index)
                return { label = "Item " .. index }
            end,
        })
        api.Open("lazy_auto")
    end)
    self.mock.ticks(6)
end

function TestLazyListAutoSearch:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLazyListAutoSearch:test_search_row_shows_for_many_items()
    lu.assertEquals(self.mock.player.rowLabel(0), "Search")
    lu.assertEquals(self.mock.player.rowLabel(1), "Filter")
end

function TestLazyListAutoSearch:test_search_row_and_focus_stay_as_filter_steps()
    self.mock.player.focus(1)
    self.mock.ticks(3)

    local seen = {}
    for step = 1, 4 do
        self.mock.player.adjust(1)
        self.mock.ticks(8)
        seen[step] = { self.mock.player.rowLabel(0), self.mock.shopApp.focus }
    end

    -- Few, Many, All, Few
    lu.assertEquals(seen, { { "Search", 1 }, { "Search", 1 }, { "Search", 1 }, { "Search", 1 } })
end

os.exit(lu.LuaUnit.run())
