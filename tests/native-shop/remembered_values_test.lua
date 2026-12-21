-- Integration tests for native-shop's row defaults and remembered values:
-- Restore Default, changed and reset in onChange, values kept for the session
-- or in KVP, and menu:ResetValues

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local CONSUMER <const> = "rememberer"
local SPEED_KEY <const> = "value:rememberer:remember:speed"

--- Makes the menu's definition: a remembered toggle, a range kept in KVP, an
--- options row that does not remember and one with its own Option prompt.
---@param changes table Gets { id, value, changed, reset } per change.
---@return table definition
local function getDefinition(changes)
    return {
        id = "remember",
        title = "Remember",
        scene = "description",
        onChange = function(event)
            changes[#changes + 1] = {
                id = event.item:Get("id"),
                value = event.value,
                changed = event.changed,
                reset = event.reset,
            }
        end,
        items = {
            { id = "god", label = "God Mode", toggle = true, default = false, remember = true },
            {
                id = "speed",
                label = "Speed",
                range = { min = 0, max = 10 },
                default = 5,
                remember = "kvp",
            },
            { id = "size", label = "Size", options = { "Small", "Large" }, default = 1 },
            {
                id = "own",
                label = "Own",
                options = { "A", "B" },
                default = 1,
                value = 2,
                prompts = { option = "Mine" },
            },
        },
    }
end

--- Calls body as the consumer, with its NativeShop.
---@param test table The test, with mock and env.
---@param body function Gets NativeShop.
---@return any ... What body returns.
local function call(test, body)
    return test.mock.run(CONSUMER, body, test.env.NativeShop)
end

--- Defines the menu again, as a resource does when it builds it anew.
---@param test table The test, with mock, env and changes.
local function defineMenu(test)
    call(test, function(api)
        test.env.menu = api.CreateMenu(getDefinition(test.changes))
    end)
end

--- Gets a row's value.
---@param test table The test, with mock and env.
---@param id string
---@return any
local function getValue(test, id)
    return call(test, function()
        return test.env.menu:GetItem(id):Get("value")
    end)
end

--- Runs a player action and the frames after it.
---@param test table The test, with mock.
---@param action function Gets the player.
local function act(test, action)
    action(test.mock.player)
    test.mock.ticks(6)
end

--- Turns god mode on, sets the speed to 7 and the size to Large.
---@param test table The test, with mock.
local function changeRows(test)
    act(test, function(player)
        player.focus(1)
    end)
    act(test, function(player)
        player.adjust(1)
    end)
    act(test, function(player)
        player.adjust(1)
    end)
    act(test, function(player)
        player.focus(0)
    end)
    act(test, function(player)
        player.press("select")
    end)
    act(test, function(player)
        player.focus(2)
    end)
    act(test, function(player)
        player.adjust(1)
    end)
end

--- Changes the rows, closes the shop and defines the menu again.
---@param test table The test, with mock, env and changes.
local function changeAndDefineAgain(test)
    changeRows(test)
    call(test, function(api)
        api.Close()
    end)
    test.mock.ticks(6)
    defineMenu(test)
end

--- Forgets the values kept for the session, as a restart of the core does.
--- The core has no API for it, so this clears its remembered values.
---@param test table The test, with mock.
local function forgetSession(test)
    Shop.GetCore(test.mock).NativeShop.Values.remembered = {}
end

--- Gets the label of the Option prompt, or nil when it does not show.
---@param Mock table The mock.
---@return string?
local function getOptionLabel(Mock)
    local prompt = Mock.player.prompt("option")
    return prompt and prompt.label
end

TestShopRememberedValues = {}

function TestShopRememberedValues:setUp()
    self.mock = Shop.Start()
    self.env = Shop.StartConsumer(self.mock, CONSUMER)
    self.changes = {}
    defineMenu(self)
    call(self, function()
        self.env.menu:Open({ focus = "speed" })
    end)
    self.mock.ticks(6)
end

function TestShopRememberedValues:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopRememberedValues:test_Range_starts_on_its_default_without_Restore()
    lu.assertEquals(self.mock.text(self.mock.player.row(1).uiItemStepperText), "5")
    lu.assertNil(getOptionLabel(self.mock))
end

function TestShopRememberedValues:test_Change_off_default_says_changed()
    act(self, function(player)
        player.adjust(1)
    end)

    lu.assertTrue(self.changes[#self.changes].changed)
    lu.assertTrue(call(self, function()
        return self.env.menu:GetItem("speed"):IsChanged()
    end))
end

function TestShopRememberedValues:test_Change_off_default_shows_Restore_Default()
    act(self, function(player)
        player.adjust(1)
    end)

    lu.assertEquals(getOptionLabel(self.mock), "Restore Default")
end

function TestShopRememberedValues:test_Restore_Default_puts_default_back()
    act(self, function(player)
        player.adjust(1)
    end)

    act(self, function(player)
        player.press("option")
    end)

    lu.assertEquals(self.mock.text(self.mock.player.row(1).uiItemStepperText), "5")
    lu.assertNil(getOptionLabel(self.mock))
end

function TestShopRememberedValues:test_Restore_Default_runs_onChange_with_reset()
    act(self, function(player)
        player.adjust(1)
    end)

    act(self, function(player)
        player.press("option")
    end)

    lu.assertTrue(self.changes[#self.changes].reset)
    lu.assertFalse(self.changes[#self.changes].changed)
end

function TestShopRememberedValues:test_Own_Option_prompt_wins_over_Restore_Default()
    act(self, function(player)
        player.focus(3)
    end)

    lu.assertEquals(getOptionLabel(self.mock), "Mine")
end

function TestShopRememberedValues:test_Kvp_row_value_is_saved()
    changeRows(self)

    lu.assertEquals(self.mock.kvp["native-shop"][SPEED_KEY], "n:7")
end

function TestShopRememberedValues:test_Remembered_rows_keep_values_when_defined_again()
    changeAndDefineAgain(self)

    lu.assertTrue(getValue(self, "god"))
    lu.assertEquals(getValue(self, "speed"), 7)
end

function TestShopRememberedValues:test_Row_that_does_not_remember_starts_again()
    changeAndDefineAgain(self)

    lu.assertEquals(getValue(self, "size"), 1)
end

function TestShopRememberedValues:test_Restart_forgets_session_values_and_keeps_kvp()
    changeAndDefineAgain(self)

    forgetSession(self)
    defineMenu(self)

    lu.assertFalse(getValue(self, "god"))
    lu.assertEquals(getValue(self, "speed"), 7)
end

function TestShopRememberedValues:test_ResetValues_puts_changed_rows_back()
    changeAndDefineAgain(self)
    forgetSession(self)
    defineMenu(self)

    local count = call(self, function()
        return self.env.menu:ResetValues()
    end)

    lu.assertEquals(count, 2)
    lu.assertEquals(getValue(self, "speed"), 5)
    lu.assertEquals(getValue(self, "own"), 1)
    lu.assertEquals(self.mock.kvp["native-shop"][SPEED_KEY], "n:5")
    Fixture.AssertNoWarnings(self.mock)
end

os.exit(lu.LuaUnit.run())
