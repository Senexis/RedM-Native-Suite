-- Integration tests for a native-shop menu whose rows are built on demand,
-- run against the mock: its size, opening focused deep in it, the rows built
-- around the focus and its select event

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestLazyListRows = {}

function TestLazyListRows:setUp()
    self.mock = Shop.Start()
    self.log = {}
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "long",
            title = "Long",
            scene = "menu",
            count = 10000,
            item = function(index)
                return { label = "Row " .. index, data = { n = index } }
            end,
            onSelect = function(event)
                self.log.lazy = {
                    index = event.index,
                    n = event.data and event.data.n,
                    hasItem = event.item ~= nil,
                }
            end,
        }):Open({ focus = 500 })
    end)
    Shop.Settle(self.mock)
end

function TestLazyListRows:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestLazyListRows:test_collection_size_is_the_count()
    lu.assertEquals(self.mock.shopApp.size, 10000)
end

function TestLazyListRows:test_opens_focused_on_the_given_index()
    lu.assertEquals(self.mock.shopApp.focus, 499)
end

function TestLazyListRows:test_focused_row_is_built()
    lu.assertEquals(self.mock.player.rowLabel(499), "Row 500")
end

function TestLazyListRows:test_rows_around_the_focus_are_built()
    lu.assertEquals(self.mock.player.rowLabel(495), "Row 496")
end

function TestLazyListRows:test_select_event_has_index_and_data_but_no_item()
    self.mock.player.press("select")
    Shop.Settle(self.mock)

    lu.assertEquals(self.log.lazy, { index = 500, n = 500, hasItem = false })
end

os.exit(lu.LuaUnit.run())
