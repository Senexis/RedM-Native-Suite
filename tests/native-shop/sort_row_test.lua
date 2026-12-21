-- Integration tests for native-shop's Sort row: stepping through the
-- choices, Direction and Clear, Relevance while searching, sorting from
-- script, and menus with nothing to sort

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The Sort row, 0-based, under the Search row
local SORT_ROW <const> = 1

--- Makes the "goods" menu with Search and Sort rows and the "sort_only" menu
--- with nothing to sort, then opens "goods".
---@param Mock table The mock.
---@return string[] sorts The choices onSort got, "none" for the default.
local function openGoodsMenu(Mock)
    local sorts = {}
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "goods",
            title = "Goods",
            search = { name = "goods", keys = { "description" } },
            sort = {
                options = {
                    { key = "label", label = "Name" },
                    { key = "price", label = "Price", descending = true },
                },
            },
            items = {
                { id = "bread", label = "Bread", price = { cash = 2 } },
                { id = "apple", label = "Apple", sort = { price = 1 } },
                { id = "cake", label = "Cake", price = { cash = 5 }, description = "Sweet" },
                { id = "help", label = "Help", search = false },
            },
            onSort = function(event)
                sorts[#sorts + 1] = event.sort and event.sort.id or "none"
            end,
        })
        api.CreateMenu({
            id = "sort_only",
            title = "Sort Only",
            sort = { options = { { key = "label", label = "Name" } } },
            items = { { id = "back", label = "Back To Goods", sort = false } },
        })
        api.Open("goods")
    end)
    Mock.ticks(6)
    return sorts
end

--- Gets the text the Sort row's stepper shows.
---@param Mock table The mock.
---@return string?
local function getChoice(Mock)
    return Mock.text(Mock.player.row(SORT_ROW).uiItemStepperText)
end

--- Focuses the Sort row and steps it to Name.
---@param Mock table The mock.
local function sortByName(Mock)
    Mock.player.focus(SORT_ROW)
    Mock.ticks(2)
    Mock.player.adjust(1)
    Mock.ticks(5)
end

--- Sorts by Name, turns it around with Direction, then steps to Price.
---@param Mock table The mock.
local function sortByPrice(Mock)
    sortByName(Mock)
    Mock.player.press("select")
    Mock.ticks(5)
    Mock.player.adjust(1)
    Mock.ticks(5)
end

--- Selects the focused Search row and types a text on the keyboard.
---@param Mock table The mock.
---@param keyboard table From Shop.InstallKeyboard.
---@param text string
local function search(Mock, keyboard, text)
    keyboard.typed = text
    Mock.player.press("select")
    Mock.ticks(10)
end

--- Sorts by Price, focuses the Search row and searches for a text.
---@param Mock table The mock.
---@param keyboard table From Shop.InstallKeyboard.
---@param text string
local function searchSorted(Mock, keyboard, text)
    sortByPrice(Mock)
    Mock.player.focus(0)
    Mock.ticks(2)
    search(Mock, keyboard, text)
end

--- Sorts the "goods" menu from script.
---@param Mock table The mock.
---@param id string The choice.
---@param descending boolean?
local function setSortOrder(Mock, id, descending)
    Shop.Call(Mock, function(api)
        api.GetMenu("goods"):SetSortOrder(id, descending)
    end)
    Mock.ticks(5)
end

TestSortRow = {}

function TestSortRow:setUp()
    self.mock = Shop.Start()
    self.keyboard = Shop.InstallKeyboard(self.mock, 3)
    self.sorts = openGoodsMenu(self.mock)
end

function TestSortRow:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestSortRow:test_sort_row_shows_under_search_row()
    lu.assertEquals(self.mock.shopApp.size, 6)
    lu.assertEquals(self.mock.player.rowLabel(SORT_ROW), "Sort")
end

function TestSortRow:test_standard_order_shows_first()
    lu.assertEquals(getChoice(self.mock), "Standard")
end

function TestSortRow:test_no_direction_or_clear_in_default_order()
    self.mock.player.focus(SORT_ROW)
    self.mock.ticks(2)

    lu.assertNil(self.mock.player.prompt("select"))
    lu.assertNil(self.mock.player.prompt("option"))
end

function TestSortRow:test_adjust_steps_to_next_choice()
    sortByName(self.mock)

    lu.assertEquals(getChoice(self.mock), "Name")
end

function TestSortRow:test_name_sorts_by_label()
    sortByName(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(2), "Apple")
    lu.assertEquals(self.mock.player.rowLabel(4), "Cake")
end

function TestSortRow:test_row_with_search_false_keeps_its_place()
    sortByName(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(5), "Help")
end

function TestSortRow:test_focus_stays_on_sort_row()
    sortByName(self.mock)

    lu.assertEquals(self.mock.shopApp.focus, SORT_ROW)
end

function TestSortRow:test_direction_and_clear_show_once_sorted()
    sortByName(self.mock)

    lu.assertEquals(self.mock.player.prompt("select").label, "Direction")
    lu.assertEquals(self.mock.player.prompt("option").label, "Clear")
end

function TestSortRow:test_onSort_gets_choice()
    sortByName(self.mock)

    lu.assertEquals(self.sorts[1], "label")
end

function TestSortRow:test_direction_turns_order_around()
    sortByName(self.mock)

    self.mock.player.press("select")
    self.mock.ticks(5)

    lu.assertEquals(self.mock.player.rowLabel(2), "Cake")
end

function TestSortRow:test_descending_choice_starts_high_to_low()
    sortByPrice(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(2), "Cake")
    lu.assertEquals(self.mock.player.rowLabel(4), "Apple")
end

function TestSortRow:test_sort_row_stays_under_search_while_searching()
    searchSorted(self.mock, self.keyboard, "a")

    lu.assertEquals(self.mock.player.rowLabel(SORT_ROW), "Sort")
end

function TestSortRow:test_search_sorts_by_relevance()
    searchSorted(self.mock, self.keyboard, "a")

    lu.assertEquals(getChoice(self.mock), "Relevance")
    lu.assertEquals(self.mock.player.rowLabel(2), "Apple")
end

function TestSortRow:test_search_keys_match_description()
    searchSorted(self.mock, self.keyboard, "sweet")

    lu.assertEquals(self.mock.player.rowLabel(2), "Cake")
end

function TestSortRow:test_no_sort_row_without_results()
    searchSorted(self.mock, self.keyboard, "zz")

    lu.assertEquals(self.mock.player.rowLabel(1), "No Results")
    lu.assertEquals(self.mock.player.rowLabel(2), "Help")
end

function TestSortRow:test_clearing_search_puts_sort_back()
    searchSorted(self.mock, self.keyboard, "zz")

    self.mock.player.press("option")
    self.mock.ticks(5)

    lu.assertEquals(getChoice(self.mock), "Price")
    lu.assertEquals(self.mock.player.rowLabel(2), "Cake")
end

function TestSortRow:test_clear_goes_back_to_list_order()
    sortByPrice(self.mock)

    self.mock.player.press("option")
    self.mock.ticks(5)

    lu.assertEquals(self.mock.player.rowLabel(2), "Bread")
end

function TestSortRow:test_SetSortOrder_sorts_from_script()
    setSortOrder(self.mock, "price", false)

    lu.assertEquals(self.mock.player.rowLabel(2), "Apple")
end

function TestSortRow:test_GetSortOrder_reads_choice_and_direction()
    setSortOrder(self.mock, "price", false)

    local order = Shop.Call(self.mock, function(api)
        return { api.GetMenu("goods"):GetSortOrder() }
    end)

    lu.assertEquals(order, { "price", false })
end

function TestSortRow:test_sort_from_script_resets_focus_to_sort_row()
    setSortOrder(self.mock, "price", false)
    self.mock.player.focus(5)
    self.mock.ticks(2)
    local resets = self.mock.resets or 0

    setSortOrder(self.mock, "label")

    -- The interest index alone on rows rewritten in place leaves the game's
    -- highlight and scroll behind, so it takes a reset
    lu.assertEquals(self.mock.resets or 0, resets + 1)
    lu.assertEquals(self.mock.shopApp.focus, SORT_ROW)
    lu.assertEquals(self.mock.player.rowLabel(2), "Apple")
end

function TestSortRow:test_no_sort_row_without_rows_to_sort()
    Shop.Call(self.mock, function(api)
        api.GoTo("sort_only")
    end)
    self.mock.ticks(10)

    lu.assertEquals(self.mock.shopApp.size, 1)
    lu.assertEquals(self.mock.player.rowLabel(0), "Back To Goods")
end

os.exit(lu.LuaUnit.run())
