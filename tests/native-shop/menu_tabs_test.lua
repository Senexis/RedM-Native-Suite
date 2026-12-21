-- Integration tests for a native-shop menu's category tabs, run against the
-- mock: the tab strip, the rows each tab shows, onTab, and switching tabs by
-- the player and by script

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestMenuTabs = {}

function TestMenuTabs:setUp()
    self.mock = Shop.Start()
    self.log = {}
    self.menu = Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "tabs",
            title = "Tabbed",
            scene = "description",
            tabs = {
                { id = "all", label = "All", all = true },
                { id = "food", label = "Food" },
                { id = "tools", label = "Tools" },
            },
            items = {
                { label = "Beans", tabs = { "food" } },
                { label = "Hammer", tabs = { "tools" } },
                { label = "Lantern" },
            },
            onTab = function(event)
                self.log.tab = { tab = event.tab, previous = event.previous }
            end,
        })
        menu:Open()
        return menu
    end)
    Shop.Settle(self.mock)
end

function TestMenuTabs:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Switches to the next tab as the player.
function TestMenuTabs:NextTab()
    self.mock.player.tab(1)
    Shop.Settle(self.mock, 6)
end

function TestMenuTabs:test_category_count_is_the_tab_count()
    lu.assertEquals(self.mock.get("GenericShop.CategoryCount"), 3)
end

function TestMenuTabs:test_subtitle_is_the_current_tab()
    lu.assertEquals(self.mock.player.subtitle(), "All")
end

function TestMenuTabs:test_all_tab_shows_every_row()
    lu.assertEquals(self.mock.shopApp.size, 3)
end

function TestMenuTabs:test_player_switch_shows_the_tab_label()
    self:NextTab()

    lu.assertEquals(self.mock.player.subtitle(), "Food")
end

function TestMenuTabs:test_tab_shows_its_rows_and_untabbed_rows()
    self:NextTab()

    lu.assertEquals(self.mock.shopApp.size, 2)
    lu.assertEquals(Shop.GetRowLabels(self.mock, 2), "Beans,Lantern")
end

function TestMenuTabs:test_onTab_gets_the_tab_and_the_previous()
    self:NextTab()

    lu.assertEquals(self.log.tab, { tab = "food", previous = "all" })
end

function TestMenuTabs:test_Get_tab_reads_the_current_tab()
    self:NextTab()

    local tab = Shop.Call(self.mock, function()
        return self.menu:Get("tab")
    end)

    lu.assertEquals(tab, "food")
end

function TestMenuTabs:test_Set_tab_switches_by_script()
    self:NextTab()

    Shop.Call(self.mock, function()
        self.menu:Set("tab", "tools")
    end)
    Shop.Settle(self.mock, 8)

    lu.assertEquals(self.mock.player.subtitle(), "Tools")
    lu.assertEquals(self.mock.player.rowLabel(0), "Hammer")
end

function TestMenuTabs:test_onTab_runs_on_a_script_switch()
    self:NextTab()

    Shop.Call(self.mock, function()
        self.menu:Set("tab", "tools")
    end)
    Shop.Settle(self.mock, 8)

    lu.assertEquals(self.log.tab, { tab = "tools", previous = "food" })
end

os.exit(lu.LuaUnit.run())
