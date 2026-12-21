-- Integration tests for what closes native-shop besides the player: the idle
-- interrupt, close conditions, and a menu's own allowWalking and interrupts
-- while it or a menu gone to from it shows

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The rows every menu here shows
local ROWS <const> = {
    { id = "a", label = "A", tooltip = "A" },
    { id = "b", label = "B", tooltip = "B" },
    { id = "c", label = "C", tooltip = "C" },
}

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

--- Starts the shop and the "closer" consumer, which logs each close's reason.
---@param test table The test, which gets mock, env and closes.
---@param create function Creates the menus; gets NativeShop and the env.
local function startCloser(test, create)
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "closer")
    local closes = {}
    Mock.run("closer", function()
        env.NativeShop.AddEventHandler("close", function(event)
            closes[#closes + 1] = event.reason
        end)
        create(env.NativeShop, env)
    end)
    test.mock = Mock
    test.env = env
    test.closes = closes
end

--- Calls body as the consumer, with its NativeShop.
---@param test table The test.
---@param body function Gets NativeShop.
---@return any ... What body returns.
local function call(test, body)
    return test.mock.run("closer", body, test.env.NativeShop)
end

--- Opens a menu of the consumer and lets it show.
---@param test table The test.
---@param menu string The env key of the menu.
---@param options table? Open options.
local function open(test, menu, options)
    call(test, function()
        test.env[menu]:Open(options)
    end)
    test.mock.ticks(6)
end

--- Moves the clock on and runs two frames.
---@param Mock table The mock.
---@param duration integer In ms.
local function wait(Mock, duration)
    Mock.time = Mock.time + duration
    Mock.ticks(2)
end

-- ===================================================================
-- Idle
-- ===================================================================

TestShopIdle = {}

function TestShopIdle:setUp()
    startCloser(self, function(api, env)
        env.idle = api.CreateMenu({ id = "idle", title = "Idle", subtitle = "Rows", items = ROWS })
    end)
end

function TestShopIdle:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopIdle:test_Menu_input_keeps_idle_shop_open()
    open(self, "idle", { interrupts = { idle = 1000 } })

    for _ = 1, 4 do
        self.mock.time = self.mock.time + 400
        self.mock.player.down()
        self.mock.ticks(2)
    end

    lu.assertTrue(Shop.IsOpen(self.mock))
end

function TestShopIdle:test_Input_outside_shop_keeps_idle_shop_open()
    open(self, "idle", { interrupts = { idle = 1000 } })

    for _ = 1, 3 do
        self.mock.time = self.mock.time + 600
        self.mock.inputAt = self.mock.time
        self.mock.ticks(2)
    end

    lu.assertTrue(Shop.IsOpen(self.mock))
end

function TestShopIdle:test_Idle_closes_shop_with_notice()
    open(self, "idle", { interrupts = { idle = 1000 } })
    local notices = countNotices(self.mock)

    wait(self.mock, 1100)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertEquals(self.closes[#self.closes], "idle")
    lu.assertEquals(countNotices(self.mock), notices + 1)
end

function TestShopIdle:test_Shop_opened_while_idle_gets_full_time()
    self.mock.time = self.mock.time + 5000

    open(self, "idle", { interrupts = { idle = 1000 } })
    local openAtFirst = Shop.IsOpen(self.mock)
    wait(self.mock, 1100)

    lu.assertTrue(openAtFirst)
    lu.assertFalse(Shop.IsOpen(self.mock))
end

function TestShopIdle:test_Shop_without_idle_stays_open()
    open(self, "idle")

    wait(self.mock, 600000)

    lu.assertTrue(Shop.IsOpen(self.mock))
end

function TestShopIdle:test_Close_closes_shop_with_reason_script()
    open(self, "idle")

    call(self, function(api)
        api.Close()
    end)
    self.mock.ticks(2)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertEquals(self.closes[#self.closes], "script")
end

-- ===================================================================
-- Close conditions
-- ===================================================================

TestShopCloseWhen = {}

function TestShopCloseWhen:setUp()
    startCloser(self, function(api, env)
        api.CreateMenu({ id = "idle", title = "Idle", subtitle = "Rows", items = ROWS })
        env.watched = api.CreateMenu({
            id = "watched",
            title = "Watched",
            subtitle = "Rows",
            closeWhen = function(event)
                env.watchedEvent = event
                return env.closeReason, env.closeText
            end,
            items = { { id = "a", label = "A", tooltip = "A", opens = "idle" } },
        })
    end)
end

function TestShopCloseWhen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the watched menu with a context and goes to the menu it opens.
---@param test table The test.
local function goDeeper(test)
    open(test, "watched", { context = "keeper" })
    test.mock.player.press("select")
    test.mock.ticks(8)
end

function TestShopCloseWhen:test_Condition_holding_back_keeps_deeper_menu_open()
    goDeeper(self)

    lu.assertEquals(self.mock.player.title(), "Idle")
    lu.assertTrue(Shop.IsOpen(self.mock))
end

function TestShopCloseWhen:test_Condition_gets_context()
    goDeeper(self)

    -- Conditions are checked every 250 ms
    self.mock.ticks(20)

    lu.assertEquals(self.env.watchedEvent and self.env.watchedEvent.context, "keeper")
end

function TestShopCloseWhen:test_Condition_closes_with_its_reason_and_text()
    goDeeper(self)
    local notices = countNotices(self.mock)

    self.env.closeReason = "far"
    self.env.closeText = "You walked away."
    self.mock.ticks(20)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertEquals(self.closes[#self.closes], "far")
    lu.assertEquals(countNotices(self.mock), notices + 1)
end

function TestShopCloseWhen:test_Condition_true_closes_as_condition_without_notice()
    open(self, "watched")
    local notices = countNotices(self.mock)

    self.env.closeReason = true
    self.mock.ticks(20)

    lu.assertEquals(self.closes[#self.closes], "condition")
    lu.assertEquals(countNotices(self.mock), notices)
end

-- ===================================================================
-- A menu's own walking and interrupts
-- ===================================================================

TestShopMenuKeys = {}

function TestShopMenuKeys:setUp()
    startCloser(self, function(api, env)
        env.base = api.CreateMenu({
            id = "keys_base",
            title = "Base",
            subtitle = "Rows",
            items = { { id = "a", label = "A", tooltip = "A", opens = "keys_walk" } },
        })
        env.walk = api.CreateMenu({
            id = "keys_walk",
            title = "Walk",
            subtitle = "Rows",
            allowWalking = true,
            orbitCamera = true,
            closeOnInterrupt = false,
            interrupts = { idle = 1000, damage = false },
            items = { { id = "a", label = "A", tooltip = "A", opens = "keys_deep" } },
        })
        api.CreateMenu({ id = "keys_deep", title = "Deep", subtitle = "Rows", items = { ROWS[1] } })
    end)
    self.core = Shop.GetCore(self.mock)
end

function TestShopMenuKeys:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Gets the session's options, which hold the keys in effect.
---@param test table The test.
---@return table options
local function getOptions(test)
    return test.core.NativeShop.Nav.session.options
end

--- Selects the focused row and lets the menu it opens show.
---@param test table The test.
local function select(test)
    test.mock.player.press("select")
    test.mock.ticks(8)
end

function TestShopMenuKeys:test_First_menu_has_shop_own_keys()
    open(self, "base")

    lu.assertFalse(getOptions(self).allowWalking)
    lu.assertNil(getOptions(self).idleMs)
end

function TestShopMenuKeys:test_Menu_keys_apply_while_it_shows()
    open(self, "base")

    select(self)

    local options = getOptions(self)
    lu.assertEquals(self.mock.player.title(), "Walk")
    lu.assertTrue(options.allowWalking)
    lu.assertTrue(options.orbitCamera)
    lu.assertFalse(options.closeOnInterrupt)
    lu.assertTrue(self.core.NativeShop.Nav.session.orbit)
    lu.assertEquals(options.idleMs, 1000)
end

function TestShopMenuKeys:test_Menu_interrupt_off_keeps_shop_other_interrupts()
    open(self, "base")

    select(self)

    local interrupts = getOptions(self).interrupts
    lu.assertFalse(interrupts.damage)
    lu.assertEquals(interrupts.combat, self.core.NativeLib.GetInterrupts().combat == true)
end

function TestShopMenuKeys:test_Menu_gone_to_from_it_keeps_its_keys()
    open(self, "base")
    select(self)

    select(self)

    lu.assertEquals(self.mock.player.title(), "Deep")
    lu.assertTrue(getOptions(self).allowWalking)
    lu.assertEquals(getOptions(self).idleMs, 1000)
end

function TestShopMenuKeys:test_Menu_key_wins_over_AllowWalking()
    open(self, "base")
    select(self)
    select(self)

    call(self, function(api)
        api.AllowWalking(false)
    end)

    lu.assertTrue(getOptions(self).allowWalking)
end

function TestShopMenuKeys:test_Back_past_menu_brings_shop_own_keys_back()
    open(self, "base")
    select(self)
    select(self)

    self.mock.player.back()
    self.mock.ticks(8)
    self.mock.player.back()
    self.mock.ticks(8)

    local options = getOptions(self)
    lu.assertEquals(self.mock.player.title(), "Base")
    lu.assertFalse(options.allowWalking)
    lu.assertFalse(options.orbitCamera)
    lu.assertEquals(options.closeOnInterrupt, self.core.NativeShop.Config.closeOnInterrupt)
    lu.assertFalse(self.core.NativeShop.Nav.session.orbit)
    lu.assertNil(options.idleMs)
    lu.assertEquals(options.interrupts.damage, self.core.NativeLib.GetInterrupts().damage == true)
end

function TestShopMenuKeys:test_Menu_idle_closes_shop()
    open(self, "base")
    select(self)

    wait(self.mock, 1100)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertEquals(self.closes[#self.closes], "idle")
end

function TestShopMenuKeys:test_Shop_opened_on_menu_has_its_keys()
    open(self, "walk")

    lu.assertTrue(getOptions(self).allowWalking)
end

function TestShopMenuKeys:test_Menu_keys_stay_apart_after_Hide_and_Resume()
    open(self, "walk")

    call(self, function(api)
        api.Hide()
    end)
    self.mock.ticks(4)
    call(self, function(api)
        api.Resume()
    end)
    self.mock.ticks(8)

    local session = self.core.NativeShop.Nav.session
    lu.assertFalse(session.own.allowWalking)
    lu.assertTrue(session.options.allowWalking)
end

os.exit(lu.LuaUnit.run())
