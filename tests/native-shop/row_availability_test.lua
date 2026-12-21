-- Integration tests for native-shop's available rows: focus on the first
-- available row, tabs left out when empty, rows grayed when the menu they
-- open has nothing available, and rows leading to a resource not started

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local TOOLTIP <const> = "GenericShop.Scene.ItemTooltip"

--- Gets whether the Select prompt shows enabled.
---@param Mock table The mock.
---@return boolean?
local function isSelectEnabled(Mock)
    local prompt = Mock.player.prompt("select")
    return prompt and prompt.enabled
end

TestFirstAvailableFocus = {}

function TestFirstAvailableFocus:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "first",
            title = "First",
            items = {
                { id = "off", label = "Off", enabled = false },
                { id = "on", label = "On" },
            },
        }):Open()
    end)
    self.mock.ticks(6)
end

function TestFirstAvailableFocus:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestFirstAvailableFocus:test_focus_skips_disabled_first_row()
    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestFirstAvailableFocus:test_GetCurrent_returns_focused_item()
    local id = Shop.Call(self.mock, function(api)
        local _, item = api.GetCurrent()
        return item and item.id
    end)

    lu.assertEquals(id, "on")
end

function TestFirstAvailableFocus:test_menu_made_again_with_same_id_keeps_its_focus()
    Shop.Close(self.mock)

    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "first",
            title = "First",
            items = {
                { id = "off", label = "Off" },
                { id = "on", label = "On" },
            },
        }):Open()
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.shopApp.focus, 1)
end

TestEmptyTabs = {}

function TestEmptyTabs:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "empty_tabs",
            title = "Tabs",
            scene = "description",
            tabs = {
                { id = "all", label = "All", all = true },
                { id = "food", label = "Food" },
                { id = "tools", label = "Tools" },
            },
            items = {
                { id = "beans", label = "Beans", tabs = { "food" } },
                { id = "offers", label = "Offers" },
            },
        }):Open()
    end)
    self.mock.ticks(6)
end

function TestEmptyTabs:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestEmptyTabs:test_tab_without_items_is_left_out()
    lu.assertEquals(self.mock.get("GenericShop.CategoryCount"), 2)
end

function TestEmptyTabs:test_next_tab_skips_to_food()
    self.mock.player.tab(1)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.subtitle(), "Food")
end

function TestEmptyTabs:test_next_tab_after_food_wraps_to_all()
    self.mock.player.tab(1)
    self.mock.ticks(6)

    self.mock.player.tab(1)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.subtitle(), "All")
end

function TestEmptyTabs:test_tab_comes_back_with_an_item()
    Shop.Call(self.mock, function(api)
        api.GetMenu("empty_tabs"):AddItem({ id = "hammer", label = "Hammer", tabs = { "tools" } })
    end)
    self.mock.ticks(10)

    lu.assertEquals(self.mock.get("GenericShop.CategoryCount"), 3)
end

function TestEmptyTabs:test_tab_goes_when_its_item_is_hidden()
    Shop.Call(self.mock, function(api)
        api.GetMenu("empty_tabs"):AddItem({ id = "hammer", label = "Hammer", tabs = { "tools" } })
    end)
    self.mock.ticks(10)

    Shop.Call(self.mock, function(api)
        api.GetMenu("empty_tabs"):GetItem("hammer"):SetVisible(false)
    end)
    self.mock.ticks(10)

    lu.assertEquals(self.mock.get("GenericShop.CategoryCount"), 2)
end

TestNothingAvailable = {}

function TestNothingAvailable:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "sold_out",
            title = "Sold Out",
            items = {
                { id = "a", label = "A", enabled = false },
                { id = "b", label = "B", enabled = false },
                { id = "hidden", label = "Hidden", visible = false },
            },
        })
        api.CreateMenu({ id = "empty", title = "Empty", items = {} })
        api.CreateMenu({
            id = "entered",
            title = "Entered",
            items = { { id = "a", label = "A", enabled = false } },
            onEnter = function() end,
        })
        api.CreateMenu({
            id = "deeper",
            title = "Deeper",
            items = { { id = "down", label = "Down", opens = "sold_out" } },
        })
        api.CreateMenu({
            id = "availability",
            title = "Availability",
            items = {
                { id = "plain", label = "Plain" },
                { id = "sold_out", label = "Sold Out", opens = "sold_out" },
                { id = "own", label = "Own", opens = "sold_out", enabled = true },
                { id = "empty", label = "Empty", opens = "empty" },
                { id = "entered", label = "Entered", opens = "entered" },
                { id = "deeper", label = "Deeper", opens = "deeper" },
                { id = "loop", label = "Loop", opens = "availability" },
            },
        }):Open()
    end)
    self.mock.ticks(6)
end

function TestNothingAvailable:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Enables row "b" of the sold out menu.
---@param Mock table The mock.
local function restock(Mock)
    Shop.Call(Mock, function(api)
        api.GetMenu("sold_out"):GetItem("b"):SetEnabled(true)
    end)
    Mock.ticks(6)
end

function TestNothingAvailable:test_row_opening_menu_with_nothing_available_is_grayed()
    lu.assertFalse(self.mock.player.row(1).itemEnabled)
end

function TestNothingAvailable:test_row_that_sets_enabled_keeps_it()
    lu.assertTrue(self.mock.player.row(2).itemEnabled)
end

function TestNothingAvailable:test_row_opening_empty_menu_stays_enabled()
    lu.assertTrue(self.mock.player.row(3).itemEnabled)
end

function TestNothingAvailable:test_row_opening_menu_with_onEnter_stays_enabled()
    lu.assertTrue(self.mock.player.row(4).itemEnabled)
end

function TestNothingAvailable:test_row_is_grayed_when_nothing_available_two_menus_down()
    lu.assertFalse(self.mock.player.row(5).itemEnabled)
end

function TestNothingAvailable:test_row_opening_its_own_menu_does_not_loop()
    lu.assertTrue(self.mock.player.row(6).itemEnabled)
end

function TestNothingAvailable:test_select_is_grayed_on_grayed_row()
    self.mock.player.focus(1)
    self.mock.ticks(6)

    lu.assertFalse(isSelectEnabled(self.mock))
end

function TestNothingAvailable:test_select_on_grayed_row_does_not_go_in()
    self.mock.player.focus(1)
    self.mock.ticks(6)

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.title(), "Availability")
end

function TestNothingAvailable:test_row_comes_back_live_when_an_item_is_enabled()
    restock(self.mock)

    lu.assertTrue(self.mock.player.row(1).itemEnabled)
end

function TestNothingAvailable:test_row_two_menus_up_comes_back_live()
    restock(self.mock)

    lu.assertTrue(self.mock.player.row(5).itemEnabled)
end

function TestNothingAvailable:test_select_comes_back_when_an_item_is_enabled()
    self.mock.player.focus(1)
    self.mock.ticks(6)

    restock(self.mock)

    lu.assertTrue(isSelectEnabled(self.mock))
end

function TestNothingAvailable:test_select_goes_in_once_an_item_is_enabled()
    self.mock.player.focus(1)
    self.mock.ticks(6)
    restock(self.mock)

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.title(), "Sold Out")
end

function TestNothingAvailable:test_focus_goes_to_first_available_row_inside()
    self.mock.player.focus(1)
    self.mock.ticks(6)
    restock(self.mock)

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.mock.shopApp.focus, 1)
end

--- Gets the tooltip a row shows when its action is not available.
---@param Mock table The mock.
---@return string
local function getUnavailableTooltip(Mock)
    return "~COLOR_RED~" .. Mock.globals.GetStringFromHashKey("MPC_ACTION_NOT_AVAILABLE")
end

--- Starts the resource "elsewhere" with its "store" menu, and lets the shop
--- see it.
---@param Mock table The mock.
---@return table env The resource's globals.
local function startElsewhere(Mock)
    local env = Shop.StartConsumer(Mock, "elsewhere", 'NativeShop.CreateMenu({ id = "store", title = "Elsewhere", items = { { label = "x" } } })')
    Mock.ticks(6)
    return env
end

TestMissingResourceRows = {}

function TestMissingResourceRows:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "links",
            title = "Links",
            scene = "description",
            items = {
                { id = "away", label = "Away", tooltip = "Its own tip", opens = "elsewhere:store" },
                { id = "home", label = "Home", opens = "prompts" },
            },
        }):Open({ focus = "away" })
    end)
    self.mock.ticks(6)
end

function TestMissingResourceRows:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestMissingResourceRows:test_row_is_grayed_while_resource_is_missing()
    lu.assertFalse(self.mock.player.row(0).itemEnabled)
end

function TestMissingResourceRows:test_tooltip_says_unavailable_while_resource_is_missing()
    lu.assertEquals(self.mock.get(TOOLTIP), getUnavailableTooltip(self.mock))
end

function TestMissingResourceRows:test_select_is_grayed_while_resource_is_missing()
    lu.assertFalse(isSelectEnabled(self.mock))
end

function TestMissingResourceRows:test_select_does_not_leave_while_resource_is_missing()
    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.title(), "Links")
end

function TestMissingResourceRows:test_resource_starts()
    local env = startElsewhere(self.mock)

    lu.assertNotNil(env)
end

function TestMissingResourceRows:test_row_comes_back_live_when_resource_starts()
    startElsewhere(self.mock)

    lu.assertTrue(self.mock.player.row(0).itemEnabled)
end

function TestMissingResourceRows:test_own_tooltip_comes_back_when_resource_starts()
    startElsewhere(self.mock)

    lu.assertEquals(self.mock.get(TOOLTIP), "Its own tip")
end

function TestMissingResourceRows:test_select_comes_back_when_resource_starts()
    startElsewhere(self.mock)

    lu.assertTrue(isSelectEnabled(self.mock))
end

function TestMissingResourceRows:test_row_is_grayed_again_when_resource_stops()
    startElsewhere(self.mock)

    self.mock.stop("elsewhere")
    self.mock.ticks(6)

    lu.assertFalse(self.mock.player.row(0).itemEnabled)
end

function TestMissingResourceRows:test_tooltip_says_unavailable_again_when_resource_stops()
    startElsewhere(self.mock)

    self.mock.stop("elsewhere")
    self.mock.ticks(6)

    lu.assertEquals(self.mock.get(TOOLTIP), getUnavailableTooltip(self.mock))
end

function TestMissingResourceRows:test_row_opening_own_resource_menu_stays_enabled()
    startElsewhere(self.mock)

    self.mock.stop("elsewhere")
    self.mock.ticks(6)

    lu.assertTrue(self.mock.player.row(1).itemEnabled)
end

os.exit(lu.LuaUnit.run())
