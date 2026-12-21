-- Integration tests for what native-shop runs while the shop is open: the
-- orbit camera and hold-to-close changed live, menus' onTick, the session held
-- while another app takes the screen, and no core thread while the shop is closed

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Turns the orbit camera on or off, then runs three frames.
---@param Mock table The mock.
---@param enabled boolean
local function setOrbitCamera(Mock, enabled)
    Shop.Call(Mock, function(api)
        api.SetOrbitCamera(enabled)
    end)
    Mock.ticks(3)
end

TestLiveShopOptions = {}

function TestLiveShopOptions:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "live_options",
            title = "Live",
            items = { { label = "Row" } },
        })
        api.GetMenu("live_options"):Open()
    end)
    self.mock.ticks(6)
end

function TestLiveShopOptions:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLiveShopOptions:test_no_orbit_camera_by_default()
    lu.assertFalse(self.mock.camera)
end

function TestLiveShopOptions:test_orbit_camera_turns_on_while_open()
    setOrbitCamera(self.mock, true)

    lu.assertTrue(self.mock.camera)
end

function TestLiveShopOptions:test_orbit_camera_turns_off_while_open()
    setOrbitCamera(self.mock, true)

    setOrbitCamera(self.mock, false)

    lu.assertFalse(self.mock.camera)
end

function TestLiveShopOptions:test_holding_back_does_not_close_when_hold_to_close_is_off()
    Shop.Call(self.mock, function(api)
        api.SetHoldToClose(false)
    end)
    self.mock.ticks(6)
    local cancel = self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_CANCEL"))

    self.mock.pressed[cancel] = true
    self.mock.ticks(120)
    self.mock.pressed[cancel] = nil

    local open = Shop.Call(self.mock, function(api)
        return api.IsOpen()
    end)
    lu.assertTrue(open)
end

TestMenuTicks = {}

function TestMenuTicks:setUp()
    self.mock = Shop.Start()
    local calls = { ticks = 0, slowRuns = 0 }
    self.calls = calls
    local Mock = self.mock
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "ticking",
            title = "Ticking",
            tickInterval = 100,
            onTick = function(event)
                calls.ticks = calls.ticks + 1
                calls.event = event
            end,
            items = { { label = "Child", opens = "tick_child" } },
        })
        api.CreateMenu({
            id = "tick_child",
            title = "Child",
            parent = "ticking",
            items = { { label = "A" } },
        })
        api.CreateMenu({
            id = "slow_tick",
            title = "Slow",
            tickInterval = 0,
            onTick = function()
                calls.slowRuns = calls.slowRuns + 1
                Mock.globals.Wait(500)
            end,
            items = { { label = "A" } },
        })
    end)
end

function TestMenuTicks:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens a menu by id through NativeShop.Open with its handle, then runs six
--- frames.
---@param Mock table The mock.
---@param id string
local function openMenu(Mock, id)
    Shop.Call(Mock, function(api)
        api.Open(api.GetMenu(id))
    end)
    Mock.ticks(6)
end

function TestMenuTicks:test_onTick_runs_about_once_per_interval()
    openMenu(self.mock, "ticking")
    local start = self.calls.ticks

    self.mock.ticks(120) -- about 2 s

    local ran = self.calls.ticks - start
    lu.assertTrue(ran >= 10 and ran <= 30, ("%d ticks"):format(ran))
end

function TestMenuTicks:test_onTick_gets_menu_and_tick()
    openMenu(self.mock, "ticking")

    self.mock.ticks(120)

    local event = self.calls.event
    lu.assertEquals(event and event.menu and event.menu.id, "ticking")
    lu.assertEquals(type(event and event.tick), "number")
end

function TestMenuTicks:test_onTick_does_not_run_while_another_menu_shows()
    openMenu(self.mock, "ticking")
    self.mock.player.press("select")
    self.mock.ticks(10)
    local onChild = self.calls.ticks

    self.mock.ticks(60)

    lu.assertEquals(self.calls.ticks, onChild)
end

function TestMenuTicks:test_onTick_does_not_run_after_closing()
    openMenu(self.mock, "ticking")
    Shop.Call(self.mock, function(api)
        api.Close()
    end)
    self.mock.ticks(10)
    local closed = self.calls.ticks

    self.mock.ticks(120)

    lu.assertEquals(self.calls.ticks, closed)
end

function TestMenuTicks:test_tick_still_running_is_skipped()
    openMenu(self.mock, "slow_tick")

    self.mock.ticks(60) -- about 1 s: a tick every frame would be 60 runs

    local runs = self.calls.slowRuns
    lu.assertTrue(runs >= 1 and runs <= 3, ("%d runs"):format(runs))
end

TestShopTakeover = {}

function TestShopTakeover:setUp()
    self.mock = Shop.Start()
    local calls = { ticks = 0, closes = {} }
    self.calls = calls
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "held",
            title = "Held",
            tickInterval = 100,
            onTick = function()
                calls.ticks = calls.ticks + 1
            end,
            items = { { label = "Row" } },
        })
        api.AddEventHandler("close", function(event)
            calls.closes[#calls.closes + 1] = event.reason
        end)
        api.GetMenu("held"):Open()
    end)
    self.mock.ticks(6)
    setOrbitCamera(self.mock, true)
end

function TestShopTakeover:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Stops the shop's app under another app that took the screen: not running,
--- still active.
function TestShopTakeover:TakeOver()
    self.mock.shopApp.running = false
    self.mock.shopApp.takenOver = true
end

--- Runs the shop's app again, as the game does once the app over it closes.
function TestShopTakeover:Return()
    self.mock.shopApp.takenOver = nil
    self.mock.shopApp.running = true
end

function TestShopTakeover:test_orbit_camera_stays_while_taken_over()
    self:TakeOver()

    self.mock.ticks(120)

    lu.assertTrue(self.mock.camera)
end

function TestShopTakeover:test_session_stays_open_while_taken_over()
    self:TakeOver()

    self.mock.ticks(120)

    lu.assertTrue(Shop.IsOpen(self.mock))
    lu.assertEquals(self.calls.closes, {})
end

function TestShopTakeover:test_onTick_runs_while_taken_over()
    self:TakeOver()
    self.mock.ticks(2)
    local start = self.calls.ticks

    self.mock.ticks(60)

    lu.assertTrue(self.calls.ticks > start)
end

function TestShopTakeover:test_session_is_driven_again_after_takeover()
    self:TakeOver()
    self.mock.ticks(60)
    self:Return()
    self.mock.ticks(6)

    Shop.Close(self.mock)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertEquals(self.calls.closes, { "script" })
end

function TestShopTakeover:test_session_ends_when_game_closes_taken_over_app()
    self:TakeOver()
    self.mock.ticks(20)

    self.mock.shopApp.takenOver = nil
    self.mock.ticks(2)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertFalse(self.mock.camera)
    lu.assertEquals(self.calls.closes, { "player" })
end

function TestShopTakeover:test_close_during_takeover_closes_app_when_it_returns()
    self:TakeOver()
    self.mock.ticks(20)
    Shop.Call(self.mock, function(api)
        api.Close()
    end)
    self.mock.ticks(2)

    self:Return()
    self.mock.ticks(3)

    lu.assertFalse(self.mock.shopApp.running)
    lu.assertFalse(self.mock.camera)
end

TestClosedShopIdle = {}

function TestClosedShopIdle:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({ id = "store", title = "Store", items = { { label = "Row" } } })
        api.Close()
    end)
end

function TestClosedShopIdle:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the "store" menu, then runs six frames.
---@param Mock table The mock.
local function openStore(Mock)
    Shop.Call(Mock, function(api)
        api.GetMenu("store"):Open()
    end)
    Mock.ticks(6)
end

function TestClosedShopIdle:test_no_core_thread_while_closed()
    self.mock.ticks(100)

    lu.assertEquals(self.mock.liveThreads("native-shop"), 0)
end

function TestClosedShopIdle:test_shop_loop_runs_while_open()
    self.mock.ticks(100)

    openStore(self.mock)

    lu.assertTrue(self.mock.liveThreads("native-shop") >= 1)
    lu.assertNotNil(self.mock.player.title())
end

function TestClosedShopIdle:test_core_threads_stop_after_closing()
    openStore(self.mock)

    Shop.Call(self.mock, function(api)
        api.Close()
    end)
    self.mock.ticks(100)

    lu.assertEquals(self.mock.liveThreads("native-shop"), 0)
end

os.exit(lu.LuaUnit.run())
