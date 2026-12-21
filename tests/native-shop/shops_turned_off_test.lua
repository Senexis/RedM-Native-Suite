-- Integration tests for a resource turning shops off and on: the open shop
-- closing with a notice, Open refused while off, and IsDisabled

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Counts the notices posted to the feed so far.
---@param Mock table The mock.
---@return integer
local function countNotices(Mock)
    local count = 0
    for _, call in ipairs(Mock.natives or {}) do
        if call.hash == 0x049D5C615BD38BAD then
            count = count + 1
        end
    end

    return count
end

TestShopTurnedOff = {}

function TestShopTurnedOff:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "switch")
    local closes = {}
    Mock.run("switch", function()
        env.NativeShop.AddEventHandler("close", function(event)
            closes[#closes + 1] = event.reason
        end)
        env.menu = env.NativeShop.CreateMenu({
            id = "off",
            title = "Off",
            subtitle = "Rows",
            items = { { id = "a", label = "A", tooltip = "A" } },
        })
        env.menu:Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
    self.closes = closes
end

function TestShopTurnedOff:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as the consumer, with its NativeShop.
---@param test table The test.
---@param body function Gets NativeShop.
---@return any ... What body returns.
local function call(test, body)
    return test.mock.run("switch", body, test.env.NativeShop)
end

--- Turns shops off with a reason and lets the close run.
---@param test table The test.
local function disable(test)
    call(test, function(api)
        api.Disable("Not now")
    end)
    test.mock.ticks(6)
end

function TestShopTurnedOff:test_Disable_closes_open_shop_with_notice()
    local notices = countNotices(self.mock)

    disable(self)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertEquals(self.closes[#self.closes], "disabled")
    lu.assertEquals(countNotices(self.mock), notices + 1)
end

function TestShopTurnedOff:test_Open_fails_while_off()
    disable(self)

    local ok, failure = call(self, function()
        return self.env.menu:Open()
    end)

    lu.assertFalse(ok)
    lu.assertEquals(failure, "disabled")
end

function TestShopTurnedOff:test_IsDisabled_is_true_while_off()
    disable(self)

    lu.assertTrue(call(self, function(api)
        return api.IsDisabled()
    end))
end

function TestShopTurnedOff:test_Open_works_again_after_Enable()
    disable(self)

    call(self, function(api)
        api.Enable()
    end)
    local ok = call(self, function()
        return self.env.menu:Open()
    end)
    self.mock.ticks(6)

    lu.assertTrue(ok)
end

os.exit(lu.LuaUnit.run())
