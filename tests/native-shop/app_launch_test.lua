-- Integration tests for launching native-shop's UI app: a launch that fails,
-- one that waits while the app of the shop it replaces closes, and one that
-- stays blocked

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestShopAppLaunch = {}

function TestShopAppLaunch:setUp()
    local Mock = Shop.Start()
    self.menus = Shop.Call(Mock, function(api)
        return {
            blocked = api.CreateMenu({
                id = "blocked",
                title = "Blocked",
                subtitle = "Rows",
                items = { { id = "a", label = "A", tooltip = "A" } },
            }),
            from = api.CreateMenu({
                id = "closing_from",
                title = "From",
                subtitle = "Rows",
                items = { { id = "a", label = "A", tooltip = "A" } },
            }),
            to = api.CreateMenu({
                id = "closing_to",
                title = "To",
                subtitle = "Rows",
                items = { { id = "b", label = "B", tooltip = "B" } },
            }),
        }
    end)
    self.mock = Mock
end

function TestShopAppLaunch:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens a menu as the consumer.
---@param test table The test, with mock and menus.
---@param name string "blocked", "from" or "to".
---@param options table? The open options.
local function open(test, name, options)
    Shop.Call(test.mock, function()
        test.menus[name]:Open(options)
    end)
end

--- Opens the blocked menu with the app's launch failing.
---@param test table The test, with mock and menus.
local function openWithFailedLaunch(test)
    open(test, "blocked")
    test.mock.shopApp.launchResult = 2
    test.mock.ticks(6)
    test.mock.shopApp.launchResult = nil
end

function TestShopAppLaunch:test_Failed_launch_ends_session_and_warns()
    openWithFailedLaunch(self)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertTrue(Shop.HasLog(self.mock, "APP_LAUNCH_FAILED"))
end

function TestShopAppLaunch:test_Shop_opens_again_after_failed_launch()
    openWithFailedLaunch(self)

    open(self, "blocked")
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.title(), "Blocked")
end

function TestShopAppLaunch:test_Launch_waits_while_replaced_app_closes()
    open(self, "from")
    self.mock.ticks(6)
    local firstTitle = self.mock.player.title()

    -- The app takes 500 ms to close, about as long as the game's close
    -- animation
    self.mock.shopApp.closeMs = 500
    open(self, "to", { replace = true })
    self.mock.ticks(60)
    self.mock.shopApp.closeMs = nil

    lu.assertEquals(firstTitle, "From")
    lu.assertEquals(self.mock.player.title(), "To")
    lu.assertFalse(Shop.HasLog(self.mock, "did not launch"))
end

function TestShopAppLaunch:test_Blocked_launch_keeps_waiting()
    open(self, "blocked")
    self.mock.shopApp.launchResult = 1

    self.mock.ticks(60)

    lu.assertTrue(Shop.IsOpen(self.mock))
end

function TestShopAppLaunch:test_Blocked_launch_ends_session_after_wait()
    open(self, "blocked")
    self.mock.shopApp.launchResult = 1

    self.mock.ticks(220)
    self.mock.shopApp.launchResult = nil

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertTrue(Shop.HasLog(self.mock, "APP_LAUNCH_BLOCKED"))
end

os.exit(lu.LuaUnit.run())
