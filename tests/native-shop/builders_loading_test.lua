-- Integration tests for native-shop's builders that wait: the Loading row,
-- refreshes, going back while loading, builders that return nothing or fail,
-- and open menus that lose their last row

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The root's rows, 0-based
local SLOW <const> = 0
local QUICK <const> = 1
local NONE <const> = 2
local LATE <const> = 3
local BROKEN <const> = 4
local EMPTYING <const> = 5

-- How long each builder waits, in ms
local WAITS <const> = { slow = 1000, quick = 50, none = 50, late = 1000, broken = 1000 }

-- The error the failing builder raises
local BUILDER_ERROR <const> = "the data is not there"

--- Makes the menus whose builders wait, the "emptying" menu and the root that
--- opens them all, and opens the root.
---@param Mock table The mock.
local function openRoot(Mock)
    local rows = {
        { id = "first", label = "First" },
        { id = "second", label = "Second" },
    }
    Shop.Call(Mock, function(api)
        --- Makes a menu whose builder waits, then returns rows or fails.
        ---@param id string
        ---@param list table[]
        ---@param failing boolean?
        local function createWaiting(id, list, failing)
            api.CreateMenu({
                id = id,
                title = id:upper(),
                subtitle = "Waiting",
                items = function()
                    Mock.globals.Wait(WAITS[id])
                    if failing then
                        error(BUILDER_ERROR)
                    end
                    return list
                end,
            })
        end

        createWaiting("slow", rows)
        createWaiting("quick", rows)
        createWaiting("none", {})
        createWaiting("late", {})
        createWaiting("broken", rows, true)
        api.CreateMenu({
            id = "emptying",
            title = "EMPTYING",
            empty = { label = "Nothing Yet" },
            items = { { id = "only", label = "Only" } },
        })
        api.CreateMenu({
            id = "waiting_root",
            title = "ROOT",
            items = {
                { id = "slow", label = "Slow", opens = "slow" },
                { id = "quick", label = "Quick", opens = "quick" },
                { id = "none", label = "None", opens = "none" },
                { id = "late", label = "Late", opens = "late" },
                { id = "broken", label = "Broken", opens = "broken" },
                { id = "emptying", label = "Emptying", opens = "emptying" },
            },
        })
        api.Open("waiting_root")
    end)
    Mock.ticks(10)
end

--- Focuses a root row and selects it, then runs frames.
---@param Mock table The mock.
---@param index integer The row, 0-based.
---@param frames integer
local function enter(Mock, index, frames)
    Mock.player.focus(index)
    Mock.ticks(2)
    Mock.player.press("select")
    Mock.ticks(frames)
end

--- Refreshes the "slow" menu, then runs frames.
---@param Mock table The mock.
---@param frames integer
local function refreshSlow(Mock, frames)
    Shop.Call(Mock, function(api)
        api.GetMenu("slow"):Refresh()
    end)
    Mock.ticks(frames)
end

TestBuildersLoading = {}

function TestBuildersLoading:setUp()
    self.mock = Shop.Start()
    openRoot(self.mock)
end

function TestBuildersLoading:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestBuildersLoading:test_slow_builder_menu_opens_with_only_loading_row()
    enter(self.mock, SLOW, 30)

    lu.assertEquals(self.mock.player.title(), "SLOW")
    lu.assertEquals(self.mock.shopApp.size, 1)
    lu.assertEquals(self.mock.player.rowLabel(0), "Loading...")
end

function TestBuildersLoading:test_loading_row_has_no_select()
    enter(self.mock, SLOW, 30)

    lu.assertNil(self.mock.player.prompt("select"))
end

function TestBuildersLoading:test_slow_builder_rows_replace_loading_with_first_focused()
    enter(self.mock, SLOW, 30)

    self.mock.ticks(80)

    lu.assertEquals(self.mock.shopApp.size, 2)
    lu.assertEquals(self.mock.player.rowLabel(0), "First")
    lu.assertEquals(self.mock.shopApp.focus, 0)
end

function TestBuildersLoading:test_refresh_that_waits_shows_loading()
    enter(self.mock, SLOW, 110)
    self.mock.player.focus(1)
    self.mock.ticks(2)

    refreshSlow(self.mock, 30)

    lu.assertEquals(self.mock.player.rowLabel(0), "Loading...")
end

function TestBuildersLoading:test_refresh_keeps_focus_on_same_row()
    enter(self.mock, SLOW, 110)
    self.mock.player.focus(1)
    self.mock.ticks(2)

    refreshSlow(self.mock, 110)

    lu.assertEquals(self.mock.player.rowLabel(1), "Second")
    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestBuildersLoading:test_back_while_loading_ignores_late_rows()
    enter(self.mock, SLOW, 110)
    refreshSlow(self.mock, 5)

    self.mock.player.back()
    self.mock.ticks(100)

    lu.assertEquals(self.mock.player.title(), "ROOT")
    lu.assertEquals(self.mock.shopApp.size, 6)
end

function TestBuildersLoading:test_quick_builder_shows_rows_without_loading()
    enter(self.mock, QUICK, 12)

    lu.assertEquals(self.mock.player.title(), "QUICK")
    lu.assertEquals(self.mock.player.rowLabel(0), "First")
end

function TestBuildersLoading:test_menu_that_builds_empty_in_time_does_not_open()
    enter(self.mock, NONE, 30)

    lu.assertEquals(self.mock.player.title(), "ROOT")
end

function TestBuildersLoading:test_slow_builder_that_returns_nothing_shows_empty()
    enter(self.mock, LATE, 110)

    lu.assertEquals(self.mock.player.title(), "LATE")
    lu.assertEquals(self.mock.player.rowLabel(0), "Empty")
end

function TestBuildersLoading:test_failing_slow_builder_opens_with_loading()
    enter(self.mock, BROKEN, 30)

    lu.assertEquals(self.mock.player.title(), "BROKEN")
end

function TestBuildersLoading:test_failing_slow_builder_goes_back_and_prints_error()
    enter(self.mock, BROKEN, 30)

    self.mock.ticks(100)

    local title = self.mock.player.title()
    local printed = Fixture.TakeLogLines(self.mock, BUILDER_ERROR)
    self.mock.errors = nil
    lu.assertEquals(title, "ROOT")
    lu.assertTrue(printed > 0)
end

function TestBuildersLoading:test_menu_that_loses_last_row_shows_own_empty_label()
    enter(self.mock, EMPTYING, 10)

    Shop.Call(self.mock, function(api)
        api.GetMenu("emptying"):RemoveItem("only")
    end)
    self.mock.ticks(5)

    lu.assertEquals(self.mock.shopApp.size, 1)
    lu.assertEquals(self.mock.player.rowLabel(0), "Nothing Yet")
end

function TestBuildersLoading:test_empty_row_goes_with_new_row()
    enter(self.mock, EMPTYING, 10)
    Shop.Call(self.mock, function(api)
        api.GetMenu("emptying"):RemoveItem("only")
    end)
    self.mock.ticks(5)

    Shop.Call(self.mock, function(api)
        api.GetMenu("emptying"):AddItem({ id = "back", label = "Back Again" })
    end)
    self.mock.ticks(5)

    lu.assertEquals(self.mock.player.rowLabel(0), "Back Again")
end

os.exit(lu.LuaUnit.run())
