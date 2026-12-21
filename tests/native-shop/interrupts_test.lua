-- Integration tests for native-shop's interrupts: damage, water, falling,
-- riding and a black screen closing a shop the player walks in, refusing to
-- open one while they hold, and interrupts turned off

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The game event arguments of the player's ped being damaged
local DAMAGE <const> = { 1, 2, 0, 0, 0, 0, 0, 0, 0 }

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

--- Starts the shop and the "interrupts" consumer, which logs each close's
--- reason and has the menus "walk" and "fade".
---@param test table The test, which gets mock, env and closes.
local function startInterrupts(test)
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "interrupts")
    local closes = {}
    Mock.run("interrupts", function()
        env.NativeShop.AddEventHandler("close", function(event)
            closes[#closes + 1] = event.reason
        end)
        env.walk = env.NativeShop.CreateMenu({
            id = "walk",
            title = "Walk",
            subtitle = "Rows",
            items = { { id = "a", label = "A", tooltip = "A" } },
        })
        env.fade = env.NativeShop.CreateMenu({
            id = "fade",
            title = "Fade",
            subtitle = "Rows",
            items = {
                { id = "a", label = "A", tooltip = "A" },
                { id = "b", label = "B", tooltip = "B" },
            },
        })
    end)
    test.mock = Mock
    test.env = env
    test.closes = closes
end

--- Opens a menu of the consumer and lets it show.
---@param test table The test.
---@param menu string "walk" or "fade".
---@param options table? Open options.
---@return boolean? ok What Open returned.
---@return string? failure Why it did not open.
local function open(test, menu, options)
    local ok, failure = test.mock.run("interrupts", function()
        return test.env[menu]:Open(options)
    end)
    test.mock.ticks(6)
    return ok, failure
end

--- Asks the consumer whether a shop is open.
---@param test table The test.
---@return boolean
local function isOpen(test)
    return test.mock.run("interrupts", function()
        return test.env.NativeShop.IsOpen()
    end)
end

--- Gets the reason of the last close.
---@param test table The test.
---@return string?
local function getLastReason(test)
    return test.closes[#test.closes]
end

--- Turns a ped flag on for one frame step.
---@param Mock table The mock.
---@param flag string Such as "falling".
local function pulsePed(Mock, flag)
    Mock.ped[flag] = true
    Mock.ticks(6)
    Mock.ped[flag] = nil
end

--- Blacks the screen out for ten frames, then shows it again.
---@param Mock table The mock.
---@param after integer Frames to run after the screen shows.
local function fadeOut(Mock, after)
    Mock.faded = true
    Mock.ticks(10)
    Mock.faded = false
    Mock.ticks(after)
end

-- ===================================================================
-- Walking shops
-- ===================================================================

TestShopInterruptWalking = {}

function TestShopInterruptWalking:setUp()
    startInterrupts(self)
end

function TestShopInterruptWalking:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopInterruptWalking:test_Damage_leaves_standing_shop_open()
    open(self, "walk")

    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", DAMAGE)
    self.mock.ticks(6)

    lu.assertTrue(isOpen(self))
end

function TestShopInterruptWalking:test_Damage_closes_walking_shop_with_notice()
    open(self, "walk", { allowWalking = true })
    local notices = countNotices(self.mock)

    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", DAMAGE)
    self.mock.ticks(6)

    lu.assertFalse(isOpen(self))
    lu.assertEquals(getLastReason(self), "damage")
    lu.assertEquals(countNotices(self.mock), notices + 1)
end

function TestShopInterruptWalking:test_Interrupt_turned_off_for_open_never_closes()
    self.mock.ped.mounted = true
    open(self, "walk", { allowWalking = true, interrupts = { mounted = false } })
    local openMounted = isOpen(self)

    self.mock.ped.mounted = nil
    self.mock.ticks(6)

    lu.assertTrue(openMounted)
    lu.assertTrue(isOpen(self))
end

function TestShopInterruptWalking:test_Swimming_closes_walking_shop_with_one_notice()
    open(self, "walk", { allowWalking = true })
    local notices = countNotices(self.mock)

    pulsePed(self.mock, "swimming")

    lu.assertFalse(isOpen(self))
    lu.assertEquals(getLastReason(self), "water")
    lu.assertEquals(countNotices(self.mock), notices + 1)
end

function TestShopInterruptWalking:test_closeOnInterrupt_false_keeps_shop_open()
    open(self, "walk", { allowWalking = true, closeOnInterrupt = false })

    pulsePed(self.mock, "falling")

    lu.assertTrue(isOpen(self))
end

function TestShopInterruptWalking:test_Interrupts_turned_off_ignore_falling_and_fade()
    open(self, "fade", { allowWalking = true, interrupts = { moving = false, fade = false } })

    pulsePed(self.mock, "falling")
    fadeOut(self.mock, 6)

    lu.assertTrue(isOpen(self))
end

function TestShopInterruptWalking:test_Damage_still_closes_with_other_interrupts_off()
    open(self, "fade", { allowWalking = true, interrupts = { moving = false, fade = false } })

    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", DAMAGE)
    self.mock.ticks(6)

    lu.assertFalse(isOpen(self))
    lu.assertEquals(getLastReason(self), "damage")
end

-- ===================================================================
-- Opening while an interrupt holds
-- ===================================================================

TestShopInterruptOpen = {}

function TestShopInterruptOpen:setUp()
    startInterrupts(self)
end

function TestShopInterruptOpen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopInterruptOpen:test_Falling_refuses_walking_shop_with_notice()
    self.mock.ped.falling = true
    local notices = countNotices(self.mock)

    local ok, failure = open(self, "walk", { allowWalking = true })

    lu.assertFalse(isOpen(self))
    lu.assertFalse(ok)
    lu.assertEquals(failure, "moving")
    lu.assertEquals(countNotices(self.mock), notices + 1)
end

function TestShopInterruptOpen:test_Falling_lets_standing_shop_open()
    self.mock.ped.falling = true

    open(self, "walk")

    lu.assertTrue(isOpen(self))
end

function TestShopInterruptOpen:test_Walking_shop_opens_once_fall_ends()
    self.mock.ped.falling = true
    open(self, "walk", { allowWalking = true })
    self.mock.ped.falling = nil

    open(self, "walk", { allowWalking = true })

    lu.assertTrue(isOpen(self))
end

function TestShopInterruptOpen:test_Riding_neither_refuses_nor_closes_by_default()
    self.mock.ped.mounted = true
    open(self, "walk", { allowWalking = true })
    local openRiding = isOpen(self)

    self.mock.ped.mounted = nil
    self.mock.ticks(6)
    self.mock.ped.mounted = true
    self.mock.ticks(6)

    lu.assertTrue(openRiding)
    lu.assertTrue(isOpen(self))
end

-- ===================================================================
-- Black screen
-- ===================================================================

TestShopInterruptFade = {}

function TestShopInterruptFade:setUp()
    startInterrupts(self)
end

function TestShopInterruptFade:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopInterruptFade:test_Black_screen_closes_walking_shop_without_notice()
    open(self, "fade", { allowWalking = true })
    local notices = countNotices(self.mock)

    fadeOut(self.mock, 20)

    lu.assertFalse(isOpen(self))
    lu.assertEquals(getLastReason(self), "fade")
    lu.assertEquals(countNotices(self.mock), notices)
end

function TestShopInterruptFade:test_Shop_opened_on_black_screen_stays_open()
    self.mock.faded = true

    open(self, "fade", { allowWalking = true })
    local openFaded = isOpen(self)
    self.mock.faded = false
    self.mock.ticks(6)

    lu.assertTrue(openFaded)
    lu.assertTrue(isOpen(self))
end

function TestShopInterruptFade:test_Black_screen_leaves_standing_shop_open()
    open(self, "fade")

    fadeOut(self.mock, 6)

    lu.assertTrue(isOpen(self))
end

os.exit(lu.LuaUnit.run())
