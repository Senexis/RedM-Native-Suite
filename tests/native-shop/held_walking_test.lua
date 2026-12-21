-- Integration tests for a walking shop held under another app: the control
-- contexts it sets for walking go while the app is held and return when it runs

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestShopHeldWalking = {}

function TestShopHeldWalking:setUp()
    local Mock = Shop.Start()
    self.contexts = {}
    Mock.globals.SetControlContext = function(slot, context)
        self.contexts[slot] = context
    end
    self.menu = Shop.Call(Mock, function(api)
        return api.CreateMenu({
            id = "walker",
            title = "Walker",
            subtitle = "Rows",
            items = { { id = "a", label = "A", tooltip = "A" } },
        })
    end)
    Shop.Call(Mock, function()
        self.menu:Open({ allowWalking = true })
    end)
    Mock.ticks(6)
    self.mock = Mock
end

function TestShopHeldWalking:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Lets another app take the shop's app over.
---@param test table The test.
local function takeOver(test)
    test.mock.shopApp.running = false
    test.mock.shopApp.takenOver = true
    test.mock.ticks(3)
end

function TestShopHeldWalking:test_Walking_sets_the_control_contexts()
    lu.assertEquals(self.contexts[9], "OnlinePlayerMenu")
    lu.assertEquals(self.contexts[10], 0)
end

function TestShopHeldWalking:test_Takeover_clears_the_walking_contexts()
    takeOver(self)

    lu.assertEquals(self.contexts[9], 0)
    lu.assertEquals(self.contexts[10], 0)
end

function TestShopHeldWalking:test_Takeover_never_writes_the_base_context()
    local written = {}
    local set = self.mock.globals.SetControlContext
    self.mock.globals.SetControlContext = function(slot, context)
        written[slot] = true
        set(slot, context)
    end

    takeOver(self)

    lu.assertNil(written[0])
end

function TestShopHeldWalking:test_Walking_contexts_return_once_the_app_runs_again()
    takeOver(self)

    self.mock.shopApp.takenOver = nil
    self.mock.shopApp.running = true
    self.mock.ticks(3)

    lu.assertEquals(self.contexts[9], "OnlinePlayerMenu")
end

os.exit(lu.LuaUnit.run())
