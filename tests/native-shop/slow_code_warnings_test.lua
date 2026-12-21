-- Integration tests for native-shop's debug warnings: builders and handlers
-- that hold up a frame, time after a Wait, and menus with too many rows

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestShopDebugWarnings = {}

-- The slow code moves only the clock that counts within a frame:
-- GetSystemTime stands still, as it does in the game
function TestShopDebugWarnings:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "hooks")
    local wait = Mock.globals.Wait
    Mock.run("hooks", function()
        env.NativeShop.SetDebug(true)
        env.NativeShop
            .CreateMenu({
                id = "slow",
                items = function()
                    Mock.frameWorkMs = Mock.frameWorkMs + 20
                    return {
                        {
                            id = "slowSelect",
                            label = "Slow",
                            onSelect = function()
                                Mock.frameWorkMs = Mock.frameWorkMs + 20
                            end,
                        },
                        {
                            id = "waitSelect",
                            label = "Waits",
                            onSelect = function()
                                wait(0)
                                Mock.frameWorkMs = Mock.frameWorkMs + 20
                            end,
                        },
                    }
                end,
            })
            :Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
end

function TestShopDebugWarnings:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopDebugWarnings:test_Slow_builder_warns()
    lu.assertTrue(Shop.HasLog(self.mock, "An items builder held up the game for more than 5 ms"))
end

function TestShopDebugWarnings:test_Slow_handler_warns()
    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertTrue(Shop.HasLog(self.mock, "A handler held up the game"))
end

function TestShopDebugWarnings:test_Time_after_Wait_does_not_count()
    self.mock.player.down()
    self.mock.ticks(6)
    local from = #self.mock.log

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertNotStrContains(Fixture.GetLogSince(self.mock, from), "held up the game")
end

function TestShopDebugWarnings:test_Menu_with_more_than_250_rows_warns()
    self.mock.run("hooks", function()
        local rows = {}
        for count = 1, 251 do
            rows[count] = { label = "Row " .. count }
        end

        self.env.NativeShop.CreateMenu({ id = "long", items = rows })
    end)

    lu.assertTrue(Shop.HasLog(self.mock, "The menu has more than 250 rows"))
end

os.exit(lu.LuaUnit.run())
