-- Integration tests for native-shop's keyboard over the shop: the menu kept
-- while the game stops the app, the app launched again when it stays stopped,
-- and input taken again afterwards

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Makes and opens the "type" menu, whose "name" row asks for a name on
--- the keyboard and shows it on its right, then focuses that row.
---@param Mock table The mock.
---@return table calls { typed = string[], selects = integer }
local function openTypeMenu(Mock)
    local calls = { typed = {}, selects = 0 }
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "type",
            title = "Type",
            items = {
                { id = "first", label = "First" },
                {
                    id = "name",
                    label = "Name",
                    onSelect = function(event)
                        calls.selects = calls.selects + 1
                        local text = api.ShowKeyboard({ title = "Name" })
                        calls.typed[#calls.typed + 1] = text
                        event.item:Set("rightText", text)
                    end,
                },
            },
        })
        api.GetMenu("type"):Open()
    end)
    Mock.ticks(6)
    Mock.player.focus(1)
    Mock.ticks(3)
    return calls
end

--- Checks whether the shop is open.
---@param Mock table The mock.
---@return boolean
local function isOpen(Mock)
    return Shop.Call(Mock, function(api)
        return api.IsOpen()
    end)
end

--- Presses Select and has the game stop the app while the keyboard is up,
--- checking the shop is open meanwhile, then runs the app again.
---@param Mock table The mock.
---@return boolean openWhileHidden Whether the shop was open while stopped.
local function typeWhileHidden(Mock)
    Mock.player.press("select")
    Mock.ticks(3)
    Mock.shopApp.running = false
    Mock.ticks(10)
    local openWhileHidden = isOpen(Mock)
    Mock.ticks(25)
    Mock.shopApp.running = true
    Mock.ticks(10)
    return openWhileHidden
end

--- Presses Select and has the game stop the app for good while the keyboard
--- is up, dropping its queued events.
---@param Mock table The mock.
local function typeWhileStopped(Mock)
    Mock.player.press("select")
    Mock.ticks(3)
    Mock.shopApp.running = false
    Mock.shopApp.queue = {}
    Mock.ticks(110)
end

TestKeyboardHiddenApp = {}

function TestKeyboardHiddenApp:setUp()
    self.mock = Shop.Start()
    local keyboard = Shop.InstallKeyboard(self.mock, 30)
    keyboard.typed = "typed"
    self.calls = openTypeMenu(self.mock)
    self.launches = self.mock.shopApp.launches
end

function TestKeyboardHiddenApp:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestKeyboardHiddenApp:test_menu_is_kept_while_keyboard_hides_app()
    local openWhileHidden = typeWhileHidden(self.mock)

    lu.assertTrue(openWhileHidden)
end

function TestKeyboardHiddenApp:test_keyboard_returns_typed_text()
    typeWhileHidden(self.mock)

    lu.assertEquals(self.calls.typed[1], "typed")
end

function TestKeyboardHiddenApp:test_app_is_not_launched_again_when_it_comes_back()
    typeWhileHidden(self.mock)

    lu.assertEquals(self.mock.shopApp.launches, self.launches)
end

function TestKeyboardHiddenApp:test_row_updates_after_keyboard()
    typeWhileHidden(self.mock)

    lu.assertEquals(self.mock.player.row(1).rightRawText, "typed")
end

function TestKeyboardHiddenApp:test_same_menu_shows_after_keyboard()
    typeWhileHidden(self.mock)

    lu.assertEquals(self.mock.player.title(), "Type")
end

function TestKeyboardHiddenApp:test_app_is_launched_again_when_it_stays_stopped()
    typeWhileHidden(self.mock)

    typeWhileStopped(self.mock)

    lu.assertEquals(self.mock.shopApp.launches, self.launches + 1)
end

function TestKeyboardHiddenApp:test_menu_opens_again_when_app_stays_stopped()
    typeWhileHidden(self.mock)

    typeWhileStopped(self.mock)

    lu.assertTrue(isOpen(self.mock))
    lu.assertEquals(self.mock.player.title(), "Type")
end

function TestKeyboardHiddenApp:test_focus_is_kept_when_menu_opens_again()
    typeWhileHidden(self.mock)

    typeWhileStopped(self.mock)

    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestKeyboardHiddenApp:test_keyboard_returns_text_when_app_stays_stopped()
    typeWhileHidden(self.mock)

    typeWhileStopped(self.mock)

    lu.assertEquals(self.calls.typed[2], "typed")
end

function TestKeyboardHiddenApp:test_select_works_after_keyboard()
    typeWhileHidden(self.mock)
    typeWhileStopped(self.mock)

    self.mock.player.press("select")
    self.mock.ticks(40)

    lu.assertEquals(self.calls.selects, 3)
end

os.exit(lu.LuaUnit.run())
