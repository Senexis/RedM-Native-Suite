-- Integration tests for leaving and coming back to the native-shop, run
-- against the mock: Hide and Resume, focus kept across a reopen, opening deep
-- in a path, GoHome, Open while open, and holding Back to close

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestHideResume = {}

function TestHideResume:setUp()
    self.mock = Shop.Start()
    self.store = Shop.CreateStore(self.mock, {})
    Shop.Call(self.mock, function()
        self.store:Open({ focus = 1 })
    end)
    Shop.Settle(self.mock)
    self.mock.player.down()
    Shop.Settle(self.mock)
end

function TestHideResume:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Hides the shop as the consumer.
function TestHideResume:Hide()
    Shop.Call(self.mock, function(api)
        api.Hide()
    end)
    Shop.Settle(self.mock, 2)
end

--- Resumes the shop as the consumer.
---@return boolean resumed
function TestHideResume:Resume()
    local resumed = Shop.Call(self.mock, function(api)
        return api.Resume()
    end)
    Shop.Settle(self.mock)
    return resumed
end

function TestHideResume:test_Hide_closes_the_shop()
    self:Hide()

    lu.assertFalse(Shop.IsOpen(self.mock))
end

function TestHideResume:test_Resume_returns_true_after_Hide()
    self:Hide()

    lu.assertTrue(self:Resume())
end

function TestHideResume:test_Resume_keeps_the_focus()
    self:Hide()

    self:Resume()

    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestHideResume:test_reopening_focuses_where_the_player_was()
    Shop.Close(self.mock)

    Shop.Call(self.mock, function()
        self.store:Open()
    end)
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.shopApp.focus, 1)
end

TestDeepOpen = {}

function TestDeepOpen:setUp()
    self.mock = Shop.Start()
    Shop.CreateStore(self.mock, {})
    Shop.Call(self.mock, function(api)
        api.Open("store_tools", { path = { "store" } })
    end)
    Shop.Settle(self.mock)
end

function TestDeepOpen:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestDeepOpen:test_Open_with_a_path_shows_the_menu()
    lu.assertEquals(self.mock.player.title(), "Tools")
end

function TestDeepOpen:test_menu_opened_with_a_path_offers_Back()
    lu.assertEquals(self.mock.player.prompt("back").label, "Back")
end

function TestDeepOpen:test_GoHome_goes_to_the_paths_first_menu()
    Shop.Call(self.mock, function(api)
        api.GoHome()
    end)
    Shop.Settle(self.mock, 8)

    lu.assertEquals(self.mock.player.title(), "General Store")
end

function TestDeepOpen:test_Open_while_open_fails_as_busy()
    local opened, failure = Shop.Call(self.mock, function(api)
        return api.Open("store")
    end)

    lu.assertFalse(opened)
    lu.assertEquals(failure, "busy")
end

TestHoldToClose = {}

function TestHoldToClose:setUp()
    self.mock = Shop.Start()
    local store = Shop.CreateStore(self.mock, {})
    Shop.Call(self.mock, function()
        store:Open()
    end)
    Shop.Settle(self.mock)
    self.mock.pressed[self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_CANCEL"))] = true
    self.mock.ticks(25)
end

function TestHoldToClose:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestHoldToClose:test_holding_Back_shows_Closing()
    lu.assertEquals(self.mock.player.prompt("back").label, "Closing")
end

function TestHoldToClose:test_holding_Back_long_enough_closes()
    self.mock.ticks(60)
    self.mock.pressed = {}

    lu.assertFalse(Shop.IsOpen(self.mock))
end

os.exit(lu.LuaUnit.run())
