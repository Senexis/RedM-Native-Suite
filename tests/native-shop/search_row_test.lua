-- Integration tests for native-shop's Search row: matching labels, search
-- texts and words, ranking, Clear, builders that get the search, forgetting
-- it, and the automatic Search row of long menus

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Makes the "fruit" menu with a Search row and the "fruit_built" menu whose
--- builder gets the search, logging both, then opens "fruit".
---@param Mock table The mock.
---@return table calls { searches = string[], built = string[] }
local function openFruitMenu(Mock)
    local calls = { searches = {}, built = {} }
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "fruit",
            title = "Fruit",
            search = { name = "fruit" },
            items = {
                {
                    id = "apple",
                    label = "Apple",
                    menu = { id = "apple_menu", title = "Apple", items = { { label = "Row" } } },
                },
                { id = "banana", label = "Banana", search = "yellow" },
                { id = "cherry", label = "~COLOR_RED~Cherry" },
                { id = "sort", label = "Sort", search = false },
            },
            onSearch = function(event)
                calls.searches[#calls.searches + 1] = event.search or "none"
            end,
        })
        api.CreateMenu({
            id = "fruit_built",
            title = "Built",
            search = true,
            items = function(event)
                calls.built[#calls.built + 1] = event.search or "none"
                return { { id = "one", label = "One" } }
            end,
        })
        api.Open("fruit")
    end)
    Mock.ticks(6)
    return calls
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

--- Goes to the "fruit_built" menu and searches it for "zz".
---@param Mock table The mock.
---@param keyboard table From Shop.InstallKeyboard.
local function searchBuiltMenu(Mock, keyboard)
    Shop.Call(Mock, function(api)
        api.GoTo("fruit_built")
    end)
    Mock.ticks(10)
    search(Mock, keyboard, "zz")
end

TestSearchRow = {}

function TestSearchRow:setUp()
    self.mock = Shop.Start()
    self.keyboard = Shop.InstallKeyboard(self.mock, 3)
    self.calls = openFruitMenu(self.mock)
end

function TestSearchRow:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestSearchRow:test_search_row_shows_on_top_of_items()
    lu.assertEquals(self.mock.shopApp.size, 5)
    lu.assertEquals(self.mock.player.rowLabel(0), "Search")
end

function TestSearchRow:test_search_row_is_focused_first()
    lu.assertEquals(self.mock.shopApp.focus, 0)
end

function TestSearchRow:test_select_prompt_says_search()
    lu.assertEquals(self.mock.player.prompt("select").label, "Search")
end

function TestSearchRow:test_no_clear_prompt_before_search()
    lu.assertNil(self.mock.player.prompt("option"))
end

function TestSearchRow:test_search_matches_label()
    search(self.mock, self.keyboard, "an")

    lu.assertEquals(self.mock.shopApp.size, 3)
    lu.assertEquals(self.mock.player.rowLabel(1), "Banana")
end

function TestSearchRow:test_row_with_search_false_always_shows()
    search(self.mock, self.keyboard, "an")

    lu.assertEquals(self.mock.player.rowLabel(2), "Sort")
end

function TestSearchRow:test_search_row_shows_text_on_right()
    search(self.mock, self.keyboard, "an")

    lu.assertEquals(self.mock.player.row(0).rightRawText, "an")
end

function TestSearchRow:test_clear_prompt_shows_once_searched()
    search(self.mock, self.keyboard, "an")

    lu.assertEquals(self.mock.player.prompt("option").label, "Clear")
end

function TestSearchRow:test_onSearch_gets_text()
    search(self.mock, self.keyboard, "an")

    lu.assertEquals(self.calls.searches[1], "an")
end

function TestSearchRow:test_search_matches_search_text_in_any_case()
    search(self.mock, self.keyboard, "YELLOW")

    lu.assertEquals(self.mock.player.rowLabel(1), "Banana")
end

function TestSearchRow:test_search_does_not_match_color_tokens()
    search(self.mock, self.keyboard, "red")

    lu.assertEquals(self.mock.shopApp.size, 3)
end

function TestSearchRow:test_no_results_shows_under_search_row()
    search(self.mock, self.keyboard, "red")

    lu.assertEquals(self.mock.player.rowLabel(1), "No Results")
    lu.assertEquals(self.mock.player.rowLabel(2), "Sort")
end

function TestSearchRow:test_search_matches_past_color_tokens()
    search(self.mock, self.keyboard, "cher")

    lu.assertEquals(self.mock.player.rowLabel(1), "~COLOR_RED~Cherry")
end

function TestSearchRow:test_every_word_matches_in_any_order()
    search(self.mock, self.keyboard, "yellow ban")

    lu.assertEquals(self.mock.player.rowLabel(1), "Banana")
end

function TestSearchRow:test_typo_in_longer_word_still_matches()
    search(self.mock, self.keyboard, "yelow")

    lu.assertEquals(self.mock.player.rowLabel(1), "Banana")
end

function TestSearchRow:test_word_start_ranks_before_match_inside()
    search(self.mock, self.keyboard, "a")

    lu.assertEquals(self.mock.player.rowLabel(1), "Apple")
    lu.assertEquals(self.mock.player.rowLabel(2), "Banana")
end

function TestSearchRow:test_row_with_search_false_keeps_its_place_when_ranked()
    search(self.mock, self.keyboard, "a")

    lu.assertEquals(self.mock.player.rowLabel(3), "Sort")
end

function TestSearchRow:test_clear_shows_every_row()
    search(self.mock, self.keyboard, "a")

    self.mock.player.press("option")
    self.mock.ticks(5)

    lu.assertEquals(self.mock.shopApp.size, 5)
end

function TestSearchRow:test_onSearch_gets_nil_on_clear()
    search(self.mock, self.keyboard, "a")

    self.mock.player.press("option")
    self.mock.ticks(5)

    lu.assertEquals(self.calls.searches[#self.calls.searches], "none")
end

function TestSearchRow:test_found_row_opens_its_menu()
    search(self.mock, self.keyboard, "app")
    self.mock.player.focus(1)
    self.mock.ticks(2)

    self.mock.player.press("select")
    self.mock.ticks(10)

    lu.assertEquals(self.mock.player.title(), "Apple")
end

function TestSearchRow:test_search_is_kept_coming_back_from_opened_menu()
    search(self.mock, self.keyboard, "app")
    self.mock.player.focus(1)
    self.mock.ticks(2)
    self.mock.player.press("select")
    self.mock.ticks(10)

    self.mock.player.back()
    self.mock.ticks(10)

    lu.assertEquals(self.mock.shopApp.size, 3)
end

function TestSearchRow:test_builder_gets_search()
    searchBuiltMenu(self.mock, self.keyboard)

    lu.assertEquals(self.calls.built[#self.calls.built], "zz")
end

function TestSearchRow:test_builder_rows_are_filtered()
    searchBuiltMenu(self.mock, self.keyboard)

    lu.assertEquals(self.mock.player.rowLabel(1), "No Results")
end

function TestSearchRow:test_search_is_forgotten_going_back_past_menu()
    searchBuiltMenu(self.mock, self.keyboard)

    self.mock.player.back()
    self.mock.ticks(10)

    local text = Shop.Call(self.mock, function(api)
        return api.GetMenu("fruit_built"):GetSearchText()
    end)
    lu.assertNil(text)
end

function TestSearchRow:test_search_of_menu_below_is_forgotten_when_shop_closes()
    search(self.mock, self.keyboard, "app")
    self.mock.player.focus(1)
    self.mock.ticks(2)
    self.mock.player.press("select")
    self.mock.ticks(10)

    Shop.Close(self.mock)

    local text = Shop.Call(self.mock, function(api)
        return api.GetMenu("fruit"):GetSearchText()
    end)
    lu.assertNil(text)
end

function TestSearchRow:test_SetSearchText_sets_search_from_script()
    local text = Shop.Call(self.mock, function(api)
        local menu = api.GetMenu("fruit_built")
        menu:SetSearchText("one")
        return menu:GetSearchText()
    end)

    lu.assertEquals(text, "one")
end

--- Makes the "auto" menu of eight rows with an automatic Search row and the
--- "auto_count" menu that waits for more than two rows, then opens "auto".
---@param Mock table The mock.
local function openAutoMenu(Mock)
    Shop.Call(Mock, function(api)
        local rows = {}
        for index = 1, 8 do
            rows[index] = { id = "row" .. index, label = "Row " .. index }
        end

        api.CreateMenu({ id = "auto", title = "Auto", search = "auto", items = rows })
        api.CreateMenu({
            id = "auto_count",
            title = "Auto Count",
            search = { auto = 2 },
            items = {
                { id = "one", label = "One" },
                { id = "two", label = "Two" },
            },
        })
        api.Open("auto")
    end)
    Mock.ticks(6)
end

--- Adds a ninth row to the "auto" menu.
---@param Mock table The mock.
local function addNinthRow(Mock)
    Shop.Call(Mock, function(api)
        api.GetMenu("auto"):AddItem({ id = "row9", label = "Row 9" })
    end)
    Mock.ticks(5)
end

TestAutomaticSearch = {}

function TestAutomaticSearch:setUp()
    self.mock = Shop.Start()
    openAutoMenu(self.mock)
end

function TestAutomaticSearch:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestAutomaticSearch:test_no_search_row_when_rows_fit()
    lu.assertEquals(self.mock.shopApp.size, 8)
    lu.assertEquals(self.mock.player.rowLabel(0), "Row 1")
end

function TestAutomaticSearch:test_search_row_shows_when_rows_stop_fitting()
    addNinthRow(self.mock)

    lu.assertEquals(self.mock.shopApp.size, 10)
    lu.assertEquals(self.mock.player.rowLabel(0), "Search")
end

function TestAutomaticSearch:test_search_row_is_kept_while_searching()
    addNinthRow(self.mock)

    Shop.Call(self.mock, function(api)
        api.GetMenu("auto"):SetSearchText("row 9")
    end)
    self.mock.ticks(10)

    lu.assertEquals(self.mock.player.rowLabel(0), "Search")
    lu.assertEquals(self.mock.player.rowLabel(1), "Row 9")
end

function TestAutomaticSearch:test_search_row_goes_once_rows_fit_again()
    addNinthRow(self.mock)

    Shop.Call(self.mock, function(api)
        local menu = api.GetMenu("auto")
        menu:SetSearchText(nil)
        menu:RemoveItem("row9")
    end)
    self.mock.ticks(10)

    lu.assertEquals(self.mock.player.rowLabel(0), "Row 1")
end

function TestAutomaticSearch:test_number_waits_for_more_rows_than_it()
    Shop.Call(self.mock, function(api)
        api.GoTo("auto_count")
    end)
    self.mock.ticks(10)

    lu.assertEquals(self.mock.player.rowLabel(0), "One")
end

os.exit(lu.LuaUnit.run())
