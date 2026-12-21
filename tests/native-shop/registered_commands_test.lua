-- Integration tests for native-shop's RegisterCommand: running a command,
-- its subcommands and their help, and the core's own /native_shop command

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Registers /shop_test with a "card" subcommand, both logging their words.
---@param Mock table The mock.
---@return boolean registered What RegisterCommand returned.
---@return string[] calls The runs, as "run:words" or "card:words".
local function registerCommand(Mock)
    local calls = {}
    local registered = Shop.Call(Mock, function(api)
        return api.RegisterCommand("shop_test", {
            help = "Opens the shop",
            run = function(words)
                calls[#calls + 1] = "run:" .. table.concat(words, ",")
            end,
            subcommands = {
                card = {
                    help = "Shows a card",
                    args = { { name = "kind", help = "horse or info", optional = true } },
                    run = function(words)
                        calls[#calls + 1] = "card:" .. table.concat(words, ",")
                    end,
                },
            },
        })
    end)
    return registered, calls
end

--- Runs /shop_test with the words given as the player typing it.
---@param Mock table The mock.
---@param words string[]
local function runCommand(Mock, words)
    Mock.run("shop", Mock.commands.shop_test.handler, 0, words)
    Mock.ticks(2)
end

TestRegisterCommand = {}

function TestRegisterCommand:setUp()
    self.mock = Shop.Start()
    self.registered, self.calls = registerCommand(self.mock)
end

function TestRegisterCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestRegisterCommand:test_RegisterCommand_returns_true()
    lu.assertTrue(self.registered)
end

function TestRegisterCommand:test_command_is_registered()
    lu.assertNotNil(self.mock.commands.shop_test)
end

function TestRegisterCommand:test_command_runs_when_no_word_is_given()
    runCommand(self.mock, {})

    lu.assertEquals(self.calls, { "run:" })
end

function TestRegisterCommand:test_subcommand_gets_words_after_it()
    runCommand(self.mock, { "card", "horse" })

    lu.assertEquals(self.calls, { "card:horse" })
end

function TestRegisterCommand:test_command_gets_word_that_names_no_subcommand()
    runCommand(self.mock, { "store" })

    lu.assertEquals(self.calls, { "run:store" })
end

function TestRegisterCommand:test_help_lists_subcommands()
    self.mock.log = {}

    runCommand(self.mock, { "help" })

    lu.assertTrue(Shop.HasLog(self.mock, "/shop_test card %[kind%]: Shows a card"))
end

TestCoreCommand = {}

function TestCoreCommand:setUp()
    self.mock = Shop.Start()
end

function TestCoreCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCoreCommand:test_core_registers_native_shop_command()
    lu.assertNotNil(self.mock.commands.native_shop)
end

function TestCoreCommand:test_state_subcommand_prints_state()
    self.mock.log = {}

    self.mock.run("native-shop", self.mock.commands.native_shop.handler, 0, { "state" })

    lu.assertTrue(Shop.HasLog(self.mock, "The shop's state"))
end

os.exit(lu.LuaUnit.run())
