-- Integration tests for native-shop's Filter row: stepping through the
-- choices, rows that name them or their sale key, No Results, searching
-- within a filter, Clear, and menus with nothing to filter

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The Filter row, 0-based, under the Search row
local FILTER_ROW <const> = 1

--- Makes the "stock" menu with Search, Filter and Sort rows and the
--- "filter_only" menu with nothing to filter, then opens "stock".
---@param Mock table The mock.
---@return string[] filters The choices onFilter got, "all" for none.
local function openStockMenu(Mock)
    local filters = {}
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "stock",
            title = "Stock",
            search = true,
            filter = {
                name = "goods",
                options = {
                    { id = "food", label = "Food" },
                    { key = "sale", label = "On Sale" },
                    { id = "rare", label = "Rare" },
                },
            },
            sort = { options = { { key = "label", label = "Name" } } },
            items = {
                { id = "bread", label = "Bread", filter = "food" },
                { id = "apple", label = "Apple", filter = { "food", "fruit" }, sale = true },
                { id = "rope", label = "Rope", sale = true },
                { id = "shovel", label = "Shovel" },
                { id = "help", label = "Help", filter = false },
            },
            onFilter = function(event)
                filters[#filters + 1] = event.filter or "all"
            end,
        })
        api.CreateMenu({
            id = "filter_only",
            title = "Filter Only",
            filter = { options = { { id = "food", label = "Food" } } },
            items = { { id = "back", label = "Back To Stock", filter = false } },
        })
        api.Open("stock")
    end)
    Mock.ticks(6)
    return filters
end

--- Gets the text the Filter row's stepper shows.
---@param Mock table The mock.
---@return string?
local function getChoice(Mock)
    return Mock.text(Mock.player.row(FILTER_ROW).uiItemStepperText)
end

--- Focuses the Filter row and steps it forward.
---@param Mock table The mock.
---@param steps integer 1 for Food, 2 for On Sale, 3 for Rare.
local function stepFilter(Mock, steps)
    Mock.player.focus(FILTER_ROW)
    Mock.ticks(2)
    for _ = 1, steps do
        Mock.player.adjust(1)
        Mock.ticks(5)
    end
end

--- Filters the "stock" menu on Food from script and searches it.
---@param Mock table The mock.
---@param text string
local function searchFood(Mock, text)
    Shop.Call(Mock, function(api)
        local menu = api.GetMenu("stock")
        menu:SetFilterChoice("food")
        menu:SetSearchText(text)
    end)
    Mock.ticks(10)
end

TestFilterRow = {}

function TestFilterRow:setUp()
    self.mock = Shop.Start()
    self.filters = openStockMenu(self.mock)
end

function TestFilterRow:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestFilterRow:test_filter_row_shows_between_search_and_sort_rows()
    lu.assertEquals(self.mock.shopApp.size, 8)
    lu.assertEquals(self.mock.player.rowLabel(FILTER_ROW), "Filter")
    lu.assertEquals(self.mock.player.rowLabel(2), "Sort")
end

function TestFilterRow:test_all_shows_first()
    lu.assertEquals(getChoice(self.mock), "All")
end

function TestFilterRow:test_no_clear_on_all()
    self.mock.player.focus(FILTER_ROW)
    self.mock.ticks(2)

    lu.assertNil(self.mock.player.prompt("option"))
end

function TestFilterRow:test_adjust_steps_to_next_choice()
    stepFilter(self.mock, 1)

    lu.assertEquals(getChoice(self.mock), "Food")
end

function TestFilterRow:test_choice_shows_rows_that_name_it()
    stepFilter(self.mock, 1)

    lu.assertEquals(self.mock.shopApp.size, 6)
    lu.assertEquals(self.mock.player.rowLabel(3), "Bread")
    lu.assertEquals(self.mock.player.rowLabel(4), "Apple")
end

function TestFilterRow:test_row_with_filter_false_always_shows()
    stepFilter(self.mock, 1)

    lu.assertEquals(self.mock.player.rowLabel(5), "Help")
end

function TestFilterRow:test_focus_stays_on_filter_row()
    stepFilter(self.mock, 1)

    lu.assertEquals(self.mock.shopApp.focus, FILTER_ROW)
end

function TestFilterRow:test_clear_shows_once_filtered()
    stepFilter(self.mock, 1)

    lu.assertEquals(self.mock.player.prompt("option").label, "Clear")
end

function TestFilterRow:test_onFilter_gets_choice()
    stepFilter(self.mock, 1)

    lu.assertEquals(self.filters[1], "food")
end

function TestFilterRow:test_key_choice_reads_rows_own_key()
    stepFilter(self.mock, 2)

    lu.assertEquals(self.mock.player.rowLabel(3), "Apple")
    lu.assertEquals(self.mock.player.rowLabel(4), "Rope")
end

function TestFilterRow:test_choice_id_defaults_to_its_key()
    stepFilter(self.mock, 2)

    local choice = Shop.Call(self.mock, function(api)
        return api.GetMenu("stock"):GetFilterChoice()
    end)

    lu.assertEquals(choice, "sale")
end

function TestFilterRow:test_empty_choice_keeps_filter_row()
    stepFilter(self.mock, 3)

    lu.assertEquals(self.mock.player.rowLabel(FILTER_ROW), "Filter")
end

function TestFilterRow:test_empty_choice_shows_no_results_without_sort_row()
    stepFilter(self.mock, 3)

    lu.assertEquals(self.mock.player.rowLabel(2), "No Results")
    lu.assertEquals(self.mock.player.rowLabel(3), "Help")
end

function TestFilterRow:test_search_keeps_filter()
    searchFood(self.mock, "apple")

    lu.assertEquals(getChoice(self.mock), "Food")
end

function TestFilterRow:test_search_finds_rows_within_filter()
    searchFood(self.mock, "apple")

    lu.assertEquals(self.mock.player.rowLabel(3), "Apple")
end

function TestFilterRow:test_search_leaves_out_rows_outside_filter()
    searchFood(self.mock, "rope")

    lu.assertEquals(self.mock.player.rowLabel(2), "No Results")
end

function TestFilterRow:test_clear_shows_every_row()
    stepFilter(self.mock, 1)

    self.mock.player.press("option")
    self.mock.ticks(5)

    lu.assertEquals(self.mock.shopApp.size, 8)
end

function TestFilterRow:test_onFilter_gets_nil_on_clear()
    stepFilter(self.mock, 1)

    self.mock.player.press("option")
    self.mock.ticks(5)

    lu.assertEquals(self.filters[#self.filters], "all")
end

function TestFilterRow:test_no_filter_row_without_rows_to_filter()
    Shop.Call(self.mock, function(api)
        api.GoTo("filter_only")
    end)
    self.mock.ticks(10)

    lu.assertEquals(self.mock.shopApp.size, 1)
end

os.exit(lu.LuaUnit.run())
