-- Integration tests for native-lib's UiEvents and GameEvents in a resource,
-- run against the mock: UI events drained in order and read through DataView,
-- and the game's events read by 8-byte slot

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

TestLibraryUiEvents = {}

function TestLibraryUiEvents:setUp()
    self.mock = Lib.Start()
    self.mock.PostUiEvent("ability_events", {
        event = "ITEM_FOCUSED",
        intParam = 3,
        hash = "CARD_SLOT",
        datastore = 9,
    })
    self.mock.PostUiEvent("ability_events", {
        event = "ITEM_SELECTED",
        intParam = -1,
        hash = 0xD47D24A1,
    })
end

function TestLibraryUiEvents:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Drains ability_events as native-emotes.
---@return table[] seen The events, in order.
---@return integer count What Drain returned.
function TestLibraryUiEvents:Drain()
    local seen = {}
    local count = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.UiEvents.Drain("ability_events", function(event)
            seen[#seen + 1] = {
                event = event.event,
                intParam = event.intParam,
                hash = event.hash,
                rawHash = event.rawHash,
                datastore = event.datastore,
            }
        end)
    end)
    return seen, count
end

--- Checks whether ability_events has an event, as native-emotes.
---@return boolean
function TestLibraryUiEvents:IsPending()
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.UiEvents.IsPending("ability_events")
    end)
end

function TestLibraryUiEvents:test_IsPending_returns_true_when_event_waits()
    lu.assertTrue(self:IsPending())
end

function TestLibraryUiEvents:test_Drain_returns_event_count()
    local _, count = self:Drain()

    lu.assertEquals(count, 2)
end

function TestLibraryUiEvents:test_Drain_empties_channel()
    self:Drain()

    lu.assertFalse(self:IsPending())
end

function TestLibraryUiEvents:test_Drain_reads_event_kind()
    local seen = self:Drain()

    lu.assertEquals(seen[1].event, Lib.Get(self.mock, "native-emotes").Enums.UiEventTypes.ITEM_FOCUSED)
end

function TestLibraryUiEvents:test_Drain_reads_int()
    local seen = self:Drain()

    lu.assertEquals(seen[1].intParam, 3)
end

function TestLibraryUiEvents:test_Drain_reads_hash_of_name_unsigned()
    local seen = self:Drain()

    lu.assertEquals(seen[1].hash, self.mock.u32(self.mock.joaat("CARD_SLOT")))
end

function TestLibraryUiEvents:test_Drain_reads_datastore()
    local seen = self:Drain()

    lu.assertEquals(seen[1].datastore, 9)
end

function TestLibraryUiEvents:test_Drain_reads_negative_int()
    local seen = self:Drain()

    lu.assertEquals(seen[2].intParam, -1)
end

function TestLibraryUiEvents:test_Drain_reads_hash_unsigned()
    local seen = self:Drain()

    lu.assertEquals(seen[2].hash, 0xD47D24A1)
end

function TestLibraryUiEvents:test_Drain_reads_raw_hash_signed()
    local seen = self:Drain()

    lu.assertTrue(seen[2].rawHash < 0)
end

TestLibraryGameEvents = {}

function TestLibraryGameEvents:setUp()
    self.mock = Lib.Start()
    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", { 1, 2, 3, 4, 5, 6, 7, 8, 9 })
end

function TestLibraryGameEvents:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Reads the damage events as native-emotes.
---@return integer count What ForEach returned.
---@return integer[]? fields The first and last field of the last event.
function TestLibraryGameEvents:ReadDamage()
    local fields
    local count = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.GameEvents.ForEach(0, "EVENT_ENTITY_DAMAGED", 9, function(view)
            fields = { view:GetInt32(0), view:GetInt32(8 * 8) }
        end)
    end)
    return count, fields
end

function TestLibraryGameEvents:test_ForEach_returns_event_count()
    local count = self:ReadDamage()

    lu.assertEquals(count, 1)
end

function TestLibraryGameEvents:test_ForEach_reads_fields_by_8_byte_slot()
    local _, fields = self:ReadDamage()

    lu.assertEquals(fields, { 1, 9 })
end

os.exit(lu.LuaUnit.run())
