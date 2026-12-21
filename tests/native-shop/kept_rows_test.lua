-- Integration tests for native-shop's kept rows: menus that cache their
-- builder's rows for a time or until cleared, menus prefetched while their row
-- has focus, and the row counts on the rows that open them

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The root's rows, 0-based
local CACHED <const> = 0
local PLAIN <const> = 1
local FETCHED <const> = 2
local DEEP <const> = 3
local SHALLOW <const> = 4
local OWN <const> = 5

--- Makes the counted menus, the "deep_a" and "deep_b" menus and the
--- "cache_root" menu that opens them, and opens the root.
---@param Mock table The mock.
---@return table builds The builder runs by menu id.
local function openCacheRoot(Mock)
    local builds = { cached = 0, plain = 0, fetched = 0 }
    Shop.Call(Mock, function(api)
        --- Makes a menu whose builder counts its runs and waits when waitMs is
        --- set.
        ---@param id string
        ---@param rowCount integer
        ---@param values table { cache, waitMs }
        local function createCounted(id, rowCount, values)
            api.CreateMenu({
                id = id,
                title = id:upper(),
                items = function()
                    builds[id] = builds[id] + 1
                    if values.waitMs then
                        Mock.globals.Wait(values.waitMs)
                    end

                    local rows = {}
                    for index = 1, rowCount do
                        rows[index] = {
                            id = "r" .. index,
                            label = ("Row %d of %d"):format(index, builds[id]),
                        }
                    end
                    return rows
                end,
                cache = values.cache,
            })
        end

        createCounted("cached", 3, { cache = 10000 })
        createCounted("plain", 2, {})
        createCounted("fetched", 2, { waitMs = 1000 })
        api.CreateMenu({
            id = "deep_b",
            title = "B",
            items = { { label = "B1" }, { label = "B2" } },
        })
        api.CreateMenu({
            id = "deep_a",
            title = "A",
            items = {
                { label = "To B", opens = "deep_b" },
                { label = "One" },
                { label = "Hidden", visible = false },
            },
        })
        api.CreateMenu({
            id = "cache_root",
            title = "ROOT",
            items = {
                { id = "cached", label = "Cached", opens = "cached", count = true },
                { id = "plain", label = "Plain", opens = "plain" },
                {
                    id = "fetched",
                    label = "Fetched",
                    opens = "fetched",
                    prefetch = true,
                    count = true,
                },
                { id = "deep", label = "Deep", opens = "deep_a", count = "deep" },
                { id = "shallow", label = "Shallow", opens = "deep_a", count = true },
                { id = "own", label = "Own", opens = "cached", count = true, rightText = "Mine" },
            },
        })
        api.Open("cache_root")
    end)
    Mock.ticks(10)
    return builds
end

--- Enters the menu of a root row and comes back.
---@param Mock table The mock.
---@param index integer The row, 0-based.
---@return string? title The menu's title.
local function enterAndBack(Mock, index)
    Mock.player.focus(index)
    Mock.ticks(2)
    Mock.player.press("select")
    Mock.ticks(12)
    local title = Mock.player.title()
    Mock.player.back()
    Mock.ticks(10)
    return title
end

--- Sets the language, then runs ten frames.
---@param Mock table The mock.
---@param language string?
local function setLanguage(Mock, language)
    Shop.Call(Mock, function(api)
        api.SetLanguage(language)
    end)
    Mock.ticks(10)
end

--- Checks whether a row's count badge shows a number.
---@param Mock table The mock.
---@param index integer The row, 0-based.
---@param number string
---@return boolean
local function hasCount(Mock, index, number)
    return Shop.IsHash(Mock, Mock.player.row(index).addIconTexture, number)
end

--- Lets the prefetched row keep focus until its prefetch returned, then
--- opens it and comes back.
---@param Mock table The mock.
local function prefetchAndOpen(Mock)
    Mock.player.focus(FETCHED)
    Mock.ticks(120)
    Mock.player.press("select")
    Mock.ticks(12)
    Mock.player.back()
    Mock.ticks(10)
end

TestKeptRows = {}

function TestKeptRows:setUp()
    self.mock = Shop.Start()
    self.builds = openCacheRoot(self.mock)
end

function TestKeptRows:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestKeptRows:test_no_count_before_builder_ran()
    lu.assertFalse(self.mock.player.row(CACHED).addIconVisible)
end

function TestKeptRows:test_deep_count_counts_rows_below_as_number_badge()
    local row = self.mock.player.row(DEEP)

    lu.assertTrue(Shop.IsHash(self.mock, row.addIconTexture, "3"))
    lu.assertTrue(Shop.IsHash(self.mock, row.addIconTextureDict, "menu_numbers"))
end

function TestKeptRows:test_count_leaves_hidden_rows_out()
    lu.assertTrue(hasCount(self.mock, SHALLOW, "2"))
end

function TestKeptRows:test_own_right_text_wins_over_count()
    lu.assertEquals(self.mock.player.row(OWN).rightRawText, "Mine")
end

function TestKeptRows:test_cached_menu_opens_and_builds_once()
    local title = enterAndBack(self.mock, CACHED)

    lu.assertEquals(title, "CACHED")
    lu.assertEquals(self.builds.cached, 1)
end

function TestKeptRows:test_count_shows_once_builder_returned()
    enterAndBack(self.mock, CACHED)

    lu.assertTrue(hasCount(self.mock, CACHED, "3"))
end

function TestKeptRows:test_entering_again_within_time_keeps_rows()
    enterAndBack(self.mock, CACHED)

    enterAndBack(self.mock, CACHED)

    lu.assertEquals(self.builds.cached, 1)
end

function TestKeptRows:test_builder_runs_again_once_time_is_up()
    enterAndBack(self.mock, CACHED)
    self.mock.time = self.mock.time + 11000

    enterAndBack(self.mock, CACHED)

    lu.assertEquals(self.builds.cached, 2)
end

function TestKeptRows:test_refresh_off_screen_drops_kept_rows()
    enterAndBack(self.mock, CACHED)
    Shop.Call(self.mock, function(api)
        api.GetMenu("cached"):Refresh()
    end)

    enterAndBack(self.mock, CACHED)

    lu.assertEquals(self.builds.cached, 2)
end

function TestKeptRows:test_language_change_drops_kept_rows()
    enterAndBack(self.mock, CACHED)
    setLanguage(self.mock, "de")

    enterAndBack(self.mock, CACHED)

    lu.assertEquals(self.builds.cached, 2)
end

function TestKeptRows:test_language_set_back_drops_kept_rows()
    enterAndBack(self.mock, CACHED)
    setLanguage(self.mock, "de")
    enterAndBack(self.mock, CACHED)
    setLanguage(self.mock, nil)

    enterAndBack(self.mock, CACHED)

    lu.assertEquals(self.builds.cached, 3)
end

function TestKeptRows:test_menu_without_cache_builds_on_every_entry()
    enterAndBack(self.mock, PLAIN)

    enterAndBack(self.mock, PLAIN)

    lu.assertEquals(self.builds.plain, 2)
end

function TestKeptRows:test_no_prefetch_before_delay()
    self.mock.player.focus(FETCHED)

    self.mock.ticks(5)

    lu.assertEquals(self.builds.fetched, 0)
end

function TestKeptRows:test_prefetch_runs_once_row_kept_focus()
    self.mock.player.focus(FETCHED)

    self.mock.ticks(20)

    lu.assertEquals(self.builds.fetched, 1)
end

function TestKeptRows:test_no_count_while_prefetch_waits()
    self.mock.player.focus(FETCHED)

    self.mock.ticks(20)

    lu.assertFalse(self.mock.player.row(FETCHED).addIconVisible)
end

function TestKeptRows:test_count_shows_once_prefetch_returned()
    self.mock.player.focus(FETCHED)

    self.mock.ticks(90)

    lu.assertTrue(hasCount(self.mock, FETCHED, "2"))
end

function TestKeptRows:test_one_prefetch_per_focus()
    self.mock.player.focus(FETCHED)

    self.mock.ticks(120)

    lu.assertEquals(self.builds.fetched, 1)
end

function TestKeptRows:test_prefetched_menu_opens_with_its_rows_without_building_again()
    self.mock.player.focus(FETCHED)
    self.mock.ticks(120)

    self.mock.player.press("select")
    self.mock.ticks(12)

    lu.assertEquals(self.mock.player.title(), "FETCHED")
    lu.assertEquals(self.mock.player.rowLabel(0), "Row 1 of 1")
    lu.assertEquals(self.builds.fetched, 1)
end

function TestKeptRows:test_next_focus_prefetches_again()
    prefetchAndOpen(self.mock)
    self.mock.player.focus(PLAIN)
    self.mock.ticks(2)

    self.mock.player.focus(FETCHED)
    self.mock.ticks(20)

    lu.assertEquals(self.builds.fetched, 2)
end

function TestKeptRows:test_menu_opens_with_loading_while_prefetch_waits()
    prefetchAndOpen(self.mock)
    self.mock.player.focus(PLAIN)
    self.mock.ticks(2)
    self.mock.player.focus(FETCHED)
    self.mock.ticks(20)

    self.mock.player.press("select")
    self.mock.ticks(30)

    lu.assertEquals(self.mock.player.title(), "FETCHED")
    lu.assertEquals(self.mock.player.rowLabel(0), "Loading...")
end

function TestKeptRows:test_waiting_prefetch_rows_show_without_building_again()
    prefetchAndOpen(self.mock)
    self.mock.player.focus(PLAIN)
    self.mock.ticks(2)
    self.mock.player.focus(FETCHED)
    self.mock.ticks(20)

    self.mock.player.press("select")
    self.mock.ticks(90)

    lu.assertEquals(self.mock.player.rowLabel(0), "Row 1 of 2")
    lu.assertEquals(self.builds.fetched, 2)
end

function TestKeptRows:test_used_prefetch_is_not_kept()
    prefetchAndOpen(self.mock)
    self.mock.player.focus(CACHED)
    self.mock.ticks(2)

    self.mock.player.focus(FETCHED)
    self.mock.ticks(2)
    self.mock.player.press("select")
    self.mock.ticks(90)

    lu.assertEquals(self.builds.fetched, 2)
end

--- Enters the "forever" menu from its root and comes back.
---@param Mock table The mock.
---@return string? label The menu's first row.
local function enterForever(Mock)
    Mock.player.focus(0)
    Mock.ticks(2)
    Mock.player.press("select")
    Mock.ticks(12)
    local label = Mock.player.rowLabel(0)
    Mock.player.back()
    Mock.ticks(10)
    return label
end

TestRowsKeptUntilCleared = {}

function TestRowsKeptUntilCleared:setUp()
    self.mock = Shop.Start()
    local builds = { count = 0 }
    self.builds = builds
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "forever",
            title = "FOREVER",
            cache = true,
            items = function(event)
                builds.count = builds.count + 1
                return {
                    {
                        id = "row",
                        label = ("Build %d"):format(builds.count),
                        tooltip = tostring(event.context),
                    },
                }
            end,
        })
        api.CreateMenu({
            id = "forever_root",
            title = "ROOT",
            items = { { id = "forever", label = "Forever", opens = "forever", count = true } },
        })
        api.Open("forever_root")
    end)
    self.mock.ticks(10)
end

function TestRowsKeptUntilCleared:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestRowsKeptUntilCleared:test_first_entry_builds()
    lu.assertEquals(enterForever(self.mock), "Build 1")
end

function TestRowsKeptUntilCleared:test_rows_are_kept_however_long()
    enterForever(self.mock)
    self.mock.time = self.mock.time + 3600000 * 2

    local label = enterForever(self.mock)

    lu.assertEquals(label, "Build 1")
    lu.assertEquals(self.builds.count, 1)
end

function TestRowsKeptUntilCleared:test_Refresh_clears_kept_rows()
    enterForever(self.mock)
    Shop.Call(self.mock, function(api)
        api.GetMenu("forever"):Refresh()
    end)

    local label = enterForever(self.mock)

    lu.assertEquals(label, "Build 2")
end

function TestRowsKeptUntilCleared:test_rows_built_after_Refresh_are_kept_again()
    enterForever(self.mock)
    Shop.Call(self.mock, function(api)
        api.GetMenu("forever"):Refresh()
    end)
    enterForever(self.mock)

    local label = enterForever(self.mock)

    lu.assertEquals(label, "Build 2")
end

os.exit(lu.LuaUnit.run())
