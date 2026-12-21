-- Integration tests for example-business's /businessdemo and /traderdemo
-- commands, run against the mock with native-business in debug mode: the sample
-- boards, the plays that run a business and the trader's menu over one

local lu = require("luaunit")
local Fixture = require("support.fixture")

--- Reads a trader board field.
---@param Mock table The mock.
---@param name string
---@return any
local function readTrader(Mock, name)
    return Mock.get("Trader_ProgressBars." .. name)
end

--- Reads a moonshine board field.
---@param Mock table The mock.
---@param name string
---@return any
local function readMoonshine(Mock, name)
    return Mock.get("Moonshine_ProgressBars." .. name)
end

--- Reads a trader menu field.
---@param Mock table The mock.
---@param name string
---@return any
local function readMenu(Mock, name)
    return Mock.get("TraderMenu." .. name)
end

--- Checks whether a HUD context is enabled.
---@param Mock table The mock.
---@param name string The context's name.
---@return boolean
local function isContextOn(Mock, name)
    return Mock.hudContexts[Mock.u32(Mock.joaat(name))] == true
end

TestBusinessDemoCommand = {}

function TestBusinessDemoCommand:setUp()
    self.mock = Fixture.NewMock()
    self.mock.convars.native_business_debug = "1"
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-business")
    Fixture.StartResource(self.mock, "resources/[examples]/example-business")
    self.mock.ticks(2)
end

function TestBusinessDemoCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /businessdemo with arguments, then lets it play for some frames.
---@param arguments string[] Its arguments.
---@param frames integer The frames to run.
function TestBusinessDemoCommand:RunDemo(arguments, frames)
    Fixture.RunCommand(self.mock, "businessdemo", arguments, frames)
end

function TestBusinessDemoCommand:test_trader_shows_materials_preview()
    self:RunDemo({ "trader" }, 2)

    lu.assertEquals(readTrader(self.mock, "TraderMaterialsDeltaValue"), 75)
end

function TestBusinessDemoCommand:test_halted_halts_production()
    self:RunDemo({ "halted" }, 2)

    lu.assertEquals(readTrader(self.mock, "ProductionOperational"), 0)
end

function TestBusinessDemoCommand:test_stew_daily_shows_daily_stew()
    self:RunDemo({ "stew", "daily" }, 2)

    lu.assertEquals(readTrader(self.mock, "ProductionOperational"), 7)
end

function TestBusinessDemoCommand:test_moonshine_shows_wild_cider()
    self:RunDemo({ "moonshine" }, 2)

    lu.assertEquals(readMoonshine(self.mock, "MoonshineFlavor"), 9)
end

function TestBusinessDemoCommand:test_production_carries_on_after_delivery()
    self:RunDemo({ "production" }, 60 * 30)

    lu.assertEquals(readTrader(self.mock, "ProductionOperational"), 1)
    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 0)
end

function TestBusinessDemoCommand:test_distilling_fills_bottles_and_shows_flavor()
    self:RunDemo({ "distilling" }, 60 * 20)

    lu.assertEquals(readMoonshine(self.mock, "MoonshineBottlesValue"), 50)
    lu.assertTrue(readMoonshine(self.mock, "MoonshineFlavorTimeMeterShowLabel"))
end

function TestBusinessDemoCommand:test_flavors_ends_on_wild_creek()
    self:RunDemo({ "flavors" }, 60 * 25)

    lu.assertEquals(readMoonshine(self.mock, "MoonshineFlavor"), 10)
end

function TestBusinessDemoCommand:test_off_hides_board()
    self:RunDemo({ "moonshine" }, 2)

    self:RunDemo({ "off" }, 2)

    lu.assertFalse(isContextOn(self.mock, "HUD_CTX_MP_MOONSHINE_BUSINESS"))
    lu.assertFalse(isContextOn(self.mock, "HUD_CTX_MP_TRADER"))
end

TestTraderDemoCommand = {}

function TestTraderDemoCommand:setUp()
    self.mock = Fixture.NewMock()
    self.mock.convars.native_business_debug = "1"
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-business")
    Fixture.StartResource(self.mock, "resources/[examples]/example-business")
    self.mock.ticks(2)
    Fixture.RunCommand(self.mock, "traderdemo", {}, 1)
end

function TestTraderDemoCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Sends one of the menu's events, then runs a frame.
---@param name string The event's name.
function TestTraderDemoCommand:Send(name)
    self.mock.PostUiEvent("TRADER_MENU", { event = 0, hash = name })
    self.mock.tick()
end

function TestTraderDemoCommand:test_opens_menu_with_board()
    lu.assertTrue(self.mock.GetApp("TRADER").running)
    lu.assertTrue(isContextOn(self.mock, "HUD_CTX_MP_TRADER"))
end

function TestTraderDemoCommand:test_starts_with_20_materials()
    lu.assertEquals(readMenu(self.mock, "Materials.Progress"), 0.2)
end

function TestTraderDemoCommand:test_donate_adds_materials()
    self:Send("DONATE_MATERIALS")

    lu.assertEquals(readMenu(self.mock, "Materials.Progress"), 0.35)
end

function TestTraderDemoCommand:test_order_supplies_restarts_production()
    self:Send("DONATE_QUICK_RESUPPLY")

    lu.assertEquals(readMenu(self.mock, "Production.Description"), "TRADER_PRODUCTION_OPS")
end

function TestTraderDemoCommand:test_halted_production_shows_supplies_price_with_rank()
    self:Send("FOCUS_PRODUCTION")

    lu.assertEquals(readMenu(self.mock, "Info.Price.purchasePrice"), 200)
    lu.assertTrue(readMenu(self.mock, "Info.Price.rankLocked"))
    lu.assertEquals(readMenu(self.mock, "Info.Price.rank"), "4")
end

--- Fails unless every row shows a footer when focused.
---@param where string What the business is doing, for the message.
function TestTraderDemoCommand:AssertFooters(where)
    for _, row in ipairs({ "MATERIALS", "PRODUCTION", "GOODS" }) do
        self:Send("FOCUS_" .. row)

        lu.assertNotEquals(readMenu(self.mock, "footer_tooltip_text") or "", "", ("%s, %s"):format(where, row))
    end
end

function TestTraderDemoCommand:test_every_row_has_footer_when_halted()
    self:AssertFooters("halted")
end

function TestTraderDemoCommand:test_every_row_has_footer_after_donating()
    self:Send("DONATE_MATERIALS")

    self:AssertFooters("donated")
end

function TestTraderDemoCommand:test_every_row_has_footer_with_goods_full()
    for _ = 1, 3 do
        self:Send("DONATE_MATERIALS")
    end

    self.mock.ticks(60 * 40)

    lu.assertEquals(readMenu(self.mock, "Goods.Progress"), 1)
    self:AssertFooters("goods full")
end

function TestTraderDemoCommand:test_donate_restarts_production()
    self:Send("DONATE_MATERIALS")

    lu.assertEquals(readMenu(self.mock, "Production.Description"), "TRADER_PRODUCTION_OPS")
end

function TestTraderDemoCommand:test_production_makes_goods()
    self:Send("DONATE_MATERIALS")
    self:Send("DONATE_QUICK_RESUPPLY")

    self.mock.ticks(60 * 3)

    lu.assertTrue(readMenu(self.mock, "Goods.Progress") > 0.3)
end

function TestTraderDemoCommand:test_distant_delivery_sells_goods_and_closes_menu()
    local from = #self.mock.log
    self:Send("TOGGLE_DISTANT_DELIVERY")

    self:Send("START_DISTANT_DELIVERY")
    self.mock.ticks(3)

    lu.assertFalse(self.mock.GetApp("TRADER").running)
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "distant delivery")
end

os.exit(lu.LuaUnit.run())
