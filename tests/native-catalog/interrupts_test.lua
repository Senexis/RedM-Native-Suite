-- Integration tests for what keeps native-catalog's handheld book shut or
-- closes it, run against the mock with native-shop and a consumer: damage,
-- burning, a black screen, combat, interrupts turned off, shops turned off, the
-- player's state and another book open, each with the notice it gives

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CatalogBook = require("support.catalog")

-- The fields of the damage event the book reacts to
local DAMAGE <const> = { 1, 2, 0, 0, 0, 0, 0, 0, 0 }

--- Starts the mock with the Wheeler catalog on a test.
---@param test table The test class.
local function startWheeler(test)
    test.mock, test.game = CatalogBook.Start()
    test.log = {}
    test.catalog = CatalogBook.CreateWheeler(test.mock, test.log)
end

--- Calls body as the consumer with its NativeShop.
---@param Mock table The mock.
---@param body function Gets NativeShop.
---@return any ... What body returns.
local function callShop(Mock, body)
    return CatalogBook.Call(Mock, function(_, shop)
        return body(shop)
    end)
end

-- ===================================================================
-- Closing an Open Book
-- ===================================================================

TestCatalogInterrupt = {}

function TestCatalogInterrupt:setUp()
    startWheeler(self)
    CatalogBook.Open(self.mock, self.catalog, { item = "rifle" })
    self.notices = CatalogBook.CountNotices(self.mock)
end

function TestCatalogInterrupt:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogInterrupt:test_Open_at_item_unholsters_at_section()
    local states = self.game.book.setStates

    lu.assertEquals(self.mock.u32(states[#states]), self.mock.u32(self.mock.joaat("MP_CATALOGUE_UNHOLSTER_S2")))
    lu.assertEquals(CatalogBook.GetShownPages(self.mock, self.game)[0], 4)
end

function TestCatalogInterrupt:test_health_drop_alone_keeps_book_open()
    self.game.book.health = 150

    CatalogBook.Settle(self.mock)

    lu.assertNotEquals(self.log[#self.log], "close:damage")
    lu.assertTrue(CatalogBook.IsOpen(self.mock, self.catalog))
end

function TestCatalogInterrupt:test_damage_closes_book_with_notice()
    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", DAMAGE)

    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[#self.log], "close:damage")
    lu.assertEquals(CatalogBook.CountNotices(self.mock), self.notices + 1)
end

function TestCatalogInterrupt:test_game_putting_book_away_while_burning_is_damage()
    self.mock.globals.IsEntityOnFire = function()
        return true
    end

    self.game.book.running = false
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[#self.log], "close:damage")
    lu.assertEquals(CatalogBook.CountNotices(self.mock), self.notices + 1)
end

function TestCatalogInterrupt:test_game_putting_book_away_is_player_close_without_notice()
    self.game.book.running = false

    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[#self.log], "close:player")
    lu.assertEquals(CatalogBook.CountNotices(self.mock), self.notices)
end

function TestCatalogInterrupt:test_black_screen_closes_book_without_notice()
    self.mock.faded = true

    self.mock.ticks(5)

    lu.assertEquals(self.log[#self.log], "close:fade")
    lu.assertEquals(CatalogBook.CountNotices(self.mock), self.notices)
    lu.assertFalse(CatalogBook.IsOpen(self.mock, self.catalog))
end

function TestCatalogInterrupt:test_book_stays_closed_once_screen_shows()
    self.mock.faded = true
    self.mock.ticks(5)

    self.mock.faded = false
    CatalogBook.Settle(self.mock)

    lu.assertFalse(CatalogBook.IsOpen(self.mock, self.catalog))
end

function TestCatalogInterrupt:test_combat_closes_book_with_one_notice()
    self.mock.ped.combat = true

    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[#self.log], "close:combat")
    lu.assertEquals(CatalogBook.CountNotices(self.mock), self.notices + 1)
    lu.assertFalse(CatalogBook.IsOpen(self.mock, self.catalog))
end

-- ===================================================================
-- Interrupts Turned Off
-- ===================================================================

TestCatalogInterruptOff = {}

function TestCatalogInterruptOff:setUp()
    startWheeler(self)
end

function TestCatalogInterruptOff:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogInterruptOff:test_combat_off_opens_in_combat()
    self.mock.ped.combat = true

    local ok = CatalogBook.Open(self.mock, self.catalog, { interrupts = { combat = false } })

    lu.assertTrue(ok)
    lu.assertTrue(CatalogBook.IsOpen(self.mock, self.catalog))
end

function TestCatalogInterruptOff:test_fade_off_keeps_book_open_on_black_screen()
    CatalogBook.Open(self.mock, self.catalog, { interrupts = { fade = false } })

    self.mock.faded = true
    self.mock.ticks(5)
    self.mock.faded = false

    lu.assertTrue(CatalogBook.IsOpen(self.mock, self.catalog))
end

function TestCatalogInterruptOff:test_interrupts_false_keeps_book_open_when_hurt()
    CatalogBook.Open(self.mock, self.catalog, { interrupts = false })

    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", DAMAGE)
    CatalogBook.Settle(self.mock)

    lu.assertTrue(CatalogBook.IsOpen(self.mock, self.catalog))
end

-- ===================================================================
-- Shops Turned Off
-- ===================================================================

TestCatalogDisabled = {}

function TestCatalogDisabled:setUp()
    startWheeler(self)
end

function TestCatalogDisabled:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogDisabled:test_Disable_closes_open_book_with_notice()
    CatalogBook.Open(self.mock, self.catalog)
    local notices = CatalogBook.CountNotices(self.mock)

    callShop(self.mock, function(shop)
        shop.Disable()
    end)
    self.mock.ticks(2)

    lu.assertEquals(self.log[#self.log], "close:disabled")
    lu.assertEquals(CatalogBook.CountNotices(self.mock), notices + 1)
end

function TestCatalogDisabled:test_Open_fails_while_off_with_notice()
    callShop(self.mock, function(shop)
        shop.Disable()
    end)
    local notices = CatalogBook.CountNotices(self.mock)

    local ok, failure = CatalogBook.Invoke(self.mock, self.catalog, "Open")

    lu.assertFalse(ok)
    lu.assertEquals(failure, "disabled")
    lu.assertEquals(CatalogBook.CountNotices(self.mock), notices + 1)
end

function TestCatalogDisabled:test_Open_works_once_on_again()
    callShop(self.mock, function(shop)
        shop.Disable()
    end)

    callShop(self.mock, function(shop)
        shop.Enable()
    end)

    lu.assertTrue(CatalogBook.Open(self.mock, self.catalog))
end

function TestCatalogDisabled:test_named_reasons_keep_book_shut()
    for _, reason in ipairs({ "now", "notReady", "content", "instanced", "notOwned" }) do
        callShop(self.mock, function(shop)
            shop.Disable(reason)
        end)

        local ok, failure = CatalogBook.Invoke(self.mock, self.catalog, "Open")
        callShop(self.mock, function(shop)
            shop.Enable()
        end)

        lu.assertFalse(ok, reason)
        lu.assertEquals(failure, "disabled", reason)
    end

    lu.assertTrue(CatalogBook.Open(self.mock, self.catalog))
end

-- ===================================================================
-- The Player's State
-- ===================================================================

TestCatalogBlocked = {}

function TestCatalogBlocked:setUp()
    startWheeler(self)
end

function TestCatalogBlocked:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogBlocked:test_player_state_keeps_book_shut_with_notice()
    for _, flag in ipairs({ "combat", "looting", "horse", "spectating", "scenario" }) do
        self.mock.ped[flag] = true
        local notices = CatalogBook.CountNotices(self.mock)

        local ok, failure = CatalogBook.Invoke(self.mock, self.catalog, "Open")
        self.mock.ped[flag] = nil

        lu.assertFalse(ok, flag)
        lu.assertEquals(failure, "blocked", flag)
        lu.assertEquals(CatalogBook.CountNotices(self.mock), notices + 1, flag)
    end
end

function TestCatalogBlocked:test_seat_scenario_lets_player_read()
    self.mock.ped.scenario = true
    self.mock.ped.scenarioType = self.mock.joaat("PROP_PLAYER_SEAT_CHAIR_DYNAMIC")

    local ok = CatalogBook.Invoke(self.mock, self.catalog, "Open")

    lu.assertTrue(ok)
end

function TestCatalogBlocked:test_second_Open_is_busy_with_notice()
    CatalogBook.Open(self.mock, self.catalog)
    local notices = CatalogBook.CountNotices(self.mock)

    local ok, failure = CatalogBook.Invoke(self.mock, self.catalog, "Open")

    lu.assertFalse(ok)
    lu.assertEquals(failure, "busy")
    lu.assertEquals(CatalogBook.CountNotices(self.mock), notices + 1)
end

os.exit(lu.LuaUnit.run())
