-- Integration tests for rows native-shop adds with a maximum: the oldest rows
-- dropped at the end or the start, and a position given alone

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestShopMaxRows = {}

function TestShopMaxRows:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "hooks")
    Mock.run("hooks", function()
        env.feed = env.NativeShop.CreateMenu({
            id = "feed",
            items = { { id = "start", label = "Start" } },
        })
        env.feed:Open()
    end)
    Mock.ticks(6)
    Mock.run("hooks", function()
        for count = 1, 4 do
            env.feed:AddItem({
                id = "line" .. count,
                label = "Line " .. count,
                data = count,
                onSelect = function() end,
            }, { max = 3 })
        end
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
end

function TestShopMaxRows:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Adds a row to the feed menu and lets it show.
---@param test table The test, with mock and env.
---@param item table The row.
---@param options any AddItem's position or options.
local function addRow(test, item, options)
    test.mock.run("hooks", function()
        test.env.feed:AddItem(item, options)
    end)
    test.mock.ticks(6)
end

function TestShopMaxRows:test_Added_at_end_drops_first_rows()
    lu.assertEquals(Shop.GetRowLabels(self.mock, self.mock.shopApp.size), "Line 2,Line 3,Line 4")
end

function TestShopMaxRows:test_Dropped_row_is_gone()
    lu.assertNil(self.mock.run("hooks", function()
        return self.env.feed:GetItem("line1")
    end))
end

function TestShopMaxRows:test_Added_first_drops_last_rows()
    addRow(self, { id = "top", label = "Top" }, { position = 1, max = 3 })

    lu.assertEquals(Shop.GetRowLabels(self.mock, self.mock.shopApp.size), "Top,Line 2,Line 3")
end

function TestShopMaxRows:test_Position_alone_adds_without_dropping()
    addRow(self, { id = "top", label = "Top" }, { position = 1, max = 3 })

    addRow(self, { id = "plain", label = "Plain" }, 2)

    lu.assertEquals(Shop.GetRowLabels(self.mock, self.mock.shopApp.size), "Top,Plain,Line 2,Line 3")
end

function TestShopMaxRows:test_Added_under_first_row_drops_last_rows()
    addRow(self, { id = "top", label = "Top" }, { position = 1, max = 3 })
    addRow(self, { id = "plain", label = "Plain" }, 2)

    addRow(self, { id = "second", label = "Second" }, { position = 2, max = 4 })

    lu.assertEquals(Shop.GetRowLabels(self.mock, self.mock.shopApp.size), "Top,Second,Plain,Line 2")
end

function TestShopMaxRows:test_Close_closes_shop_with_added_rows()
    Shop.Close(self.mock)

    lu.assertFalse(Shop.IsOpen(self.mock))
end

os.exit(lu.LuaUnit.run())
