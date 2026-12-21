-- Integration tests for native-huntmap, run against the mock with two consumer
-- resources: the zone handles, opening the map (the flow block, state machine
-- and item interaction the game's script uses), closing it, owners stopping and
-- the core restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-huntmap"
local API <const> = "resources/native-huntmap/client/api.lua"

-- The map's first zone's drawing, the game's default for it
local ZONE_1_DRAWING <const> = 0x9EAEA85F

--- Starts native-lib, native-huntmap and the consumers "first" and "second".
---@return table Mock
local function startHuntMap()
    local Mock = Fixture.NewMock()
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeHuntMap.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeHuntMap.
---@return any ... What body returns.
local function callHuntMap(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeHuntMap", body)
end

--- Opens the map as a consumer, adding each close event to a list.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param closes table The list close events go to.
---@return boolean ok
---@return string? reason
local function openMap(Mock, resource, closes)
    return callHuntMap(Mock, resource, function(api)
        return api.Open({
            onClose = function(event)
                closes[#closes + 1] = event
            end,
        })
    end)
end

--- Reads one of a zone's fields.
---@param Mock table The mock.
---@param zone integer 1 to 28.
---@param name string The field.
---@return any
local function readZone(Mock, zone, name)
    return Mock.get(("DynamicAnimalMap.Zone%d.%s"):format(zone, name))
end

--- Gets the unsigned hash of a name.
---@param Mock table The mock.
---@param name string
---@return integer
local function hash(Mock, name)
    return Mock.u32(Mock.joaat(name))
end

TestHuntMapZones = {}

function TestHuntMapZones:setUp()
    self.mock = startHuntMap()
end

function TestHuntMapZones:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestHuntMapZones:test_runs_no_thread_when_started()
    local threads = self.mock.liveThreads("native-huntmap")

    lu.assertEquals(threads, 0)
end

function TestHuntMapZones:test_writes_nothing_while_map_is_closed()
    local container = self.mock.get("DynamicAnimalMap")

    lu.assertNil(container)
end

function TestHuntMapZones:test_GetZone_returns_one_handle_per_zone()
    local same, different = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(1) == api.GetZone(1), api.GetZone(1) ~= api.GetZone(2)
    end)

    lu.assertTrue(same)
    lu.assertTrue(different)
end

function TestHuntMapZones:test_GetZone_returns_nil_when_zone_is_past_last()
    local zone = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(29)
    end)

    lu.assertNil(zone)
end

function TestHuntMapZones:test_ZONE_COUNT_is_28()
    local count = callHuntMap(self.mock, "first", function(api)
        return api.ZONE_COUNT
    end)

    lu.assertEquals(count, 28)
end

function TestHuntMapZones:test_GetAnimal_returns_game_drawing_by_default()
    local animal = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(1):GetAnimal()
    end)

    lu.assertEquals(animal, ZONE_1_DRAWING)
end

function TestHuntMapZones:test_GetVisible_returns_false_by_default()
    local visible = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(28):GetVisible()
    end)

    lu.assertFalse(visible)
end

function TestHuntMapZones:test_SetVisible_returns_true_when_value_is_boolean()
    local ok = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(1):SetVisible(true)
    end)

    lu.assertTrue(ok)
end

function TestHuntMapZones:test_Set_sets_key_when_given_key_and_value()
    local visible = callHuntMap(self.mock, "first", function(api)
        api.GetZone(2):Set("visible", true)
        return api.GetZone(2):GetVisible()
    end)

    lu.assertTrue(visible)
end

function TestHuntMapZones:test_Set_sets_drawing_when_given_table()
    local animal = callHuntMap(self.mock, "first", function(api)
        api.GetZone(3):Set({ visible = true, animal = "SOME_DRAWING" })
        return api.GetZone(3):Get("animal")
    end)

    lu.assertEquals(animal, "SOME_DRAWING")
end

function TestHuntMapZones:test_Update_sets_drawing()
    local animal = callHuntMap(self.mock, "first", function(api)
        api.GetZone(4):Update({ visible = true, animal = 0x12345678 })
        return api.GetZone(4):GetAnimal()
    end)

    lu.assertEquals(animal, 0x12345678)
end

function TestHuntMapZones:test_Set_refuses_key_when_unknown()
    local ok = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(1):Set("color", 1)
    end)

    lu.assertFalse(ok)
end

function TestHuntMapZones:test_SetVisible_refuses_value_when_not_boolean()
    local ok = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(1):SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestHuntMapZones:test_unset_gives_game_drawing_back()
    callHuntMap(self.mock, "first", function(api)
        api.GetZone(4):Update({ animal = 0x12345678 })
    end)

    local animal = callHuntMap(self.mock, "first", function(api)
        api.GetZone(4):Update({ animal = api.unset })
        return api.GetZone(4):GetAnimal()
    end)

    lu.assertEquals(animal, 0x82A3E98D)
end

TestHuntMapOpen = {}

function TestHuntMapOpen:setUp()
    self.mock = startHuntMap()
    self.closes = {}
    callHuntMap(self.mock, "first", function(api)
        api.GetZone(1):SetVisible(true)
        api.GetZone(3):SetAnimal("SOME_DRAWING")
    end)
end

function TestHuntMapOpen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the map as "first" and runs two frames.
---@return boolean ok
function TestHuntMapOpen:OpenMap()
    local ok = openMap(self.mock, "first", self.closes)
    self.mock.ticks(2)
    return ok
end

--- Opens the map as "first" and has the player take it out.
function TestHuntMapOpen:OpenAndShow()
    self:OpenMap()
    self.mock.itemInteraction.running = true
    self.mock.ticks(2)
end

function TestHuntMapOpen:test_Open_returns_true()
    local ok = self:OpenMap()

    lu.assertTrue(ok)
end

function TestHuntMapOpen:test_Open_requests_and_enters_flow_block()
    self:OpenMap()

    local flow = self.mock.flows[hash(self.mock, "MP_LEGENDARY_ANIMAL_MAP/LEGENDARY_ANIMAL_MAP_FLOW")]
    lu.assertTrue(flow.requested)
    lu.assertEquals(flow.entered, hash(self.mock, "LEGENDARY_ANIMAL_MAP"))
end

function TestHuntMapOpen:test_Open_creates_state_machine()
    self:OpenMap()

    lu.assertNotNil(self.mock.machines[hash(self.mock, "LEGENDARY_ANIMAL_MAP")])
end

function TestHuntMapOpen:test_Open_writes_zone_visibility()
    self:OpenMap()

    lu.assertTrue(readZone(self.mock, 1, "isVisible"))
    lu.assertFalse(readZone(self.mock, 5, "isVisible"))
end

function TestHuntMapOpen:test_Open_writes_every_zone_drawing()
    self:OpenMap()

    lu.assertEquals(readZone(self.mock, 1, "animalType"), ZONE_1_DRAWING)
    lu.assertEquals(readZone(self.mock, 28, "animalType"), 0xC18D8744)
end

function TestHuntMapOpen:test_Open_writes_drawing_by_name_as_hash()
    self:OpenMap()

    lu.assertEquals(readZone(self.mock, 3, "animalType"), hash(self.mock, "SOME_DRAWING"))
end

function TestHuntMapOpen:test_Open_has_player_unfold_legendary_animal_map()
    self:OpenMap()

    local started = self.mock.itemInteraction.started
    lu.assertEquals(started.item, hash(self.mock, "DOCUMENT_MAP_ROLE_NATURALIST_LEGENDARY_ANIMAL"))
    lu.assertEquals(started.state, hash(self.mock, "DOCUMENT_INSPECT@PAPER_W48-2_H32-2_FOLDVERTICALHORIZONTAL_INTRO"))
end

function TestHuntMapOpen:test_IsOpen_returns_true_from_any_resource()
    self:OpenAndShow()

    local open = callHuntMap(self.mock, "second", function(api)
        return api.IsOpen()
    end)

    lu.assertTrue(open)
end

function TestHuntMapOpen:test_Open_returns_busy_when_map_is_open()
    self:OpenAndShow()

    local ok, reason = openMap(self.mock, "second", self.closes)

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
end

function TestHuntMapOpen:test_set_writes_at_once_while_map_is_open()
    self:OpenAndShow()

    callHuntMap(self.mock, "second", function(api)
        api.GetZone(5):SetVisible(true)
    end)

    lu.assertTrue(readZone(self.mock, 5, "isVisible"))
end

function TestHuntMapOpen:test_Close_refuses_when_resource_is_not_owner()
    self:OpenAndShow()

    local ok = callHuntMap(self.mock, "second", function(api)
        return api.Close()
    end)

    lu.assertFalse(ok)
end

function TestHuntMapOpen:test_closes_for_player_when_player_puts_map_away()
    self:OpenAndShow()

    self.mock.itemInteraction.running = false
    self.mock.ticks(2)

    lu.assertEquals(#self.closes, 1)
    lu.assertEquals(self.closes[1].reason, "player")
    lu.assertTrue(self.closes[1].shown)
end

function TestHuntMapOpen:test_releases_game_side_when_map_closes()
    self:OpenAndShow()

    self.mock.itemInteraction.running = false
    self.mock.ticks(2)

    lu.assertNil(self.mock.get("DynamicAnimalMap"))
    lu.assertNil(self.mock.machines[hash(self.mock, "LEGENDARY_ANIMAL_MAP")])
    lu.assertTrue(self.mock.flows[hash(self.mock, "MP_LEGENDARY_ANIMAL_MAP/LEGENDARY_ANIMAL_MAP_FLOW")].released)
end

function TestHuntMapOpen:test_Close_returns_true_when_resource_is_owner()
    self:OpenAndShow()

    local ok = callHuntMap(self.mock, "first", function(api)
        return api.Close()
    end)

    lu.assertTrue(ok)
end

function TestHuntMapOpen:test_Close_clears_player_tasks_and_closes_for_script()
    self:OpenAndShow()

    callHuntMap(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertEquals(self.mock.itemInteraction.cleared, "tasks")
    lu.assertEquals(self.closes[1].reason, "script")
end

function TestHuntMapOpen:test_closes_with_error_when_map_never_shows()
    self:OpenMap()

    self.mock.clockMs = self.mock.clockMs + 3100
    self.mock.ticks(2)

    lu.assertEquals(self.closes[1].reason, "error")
    lu.assertFalse(self.closes[1].shown)
end

TestHuntMapOwners = {}

function TestHuntMapOwners:setUp()
    self.mock = startHuntMap()
    self.closes = {}
    callHuntMap(self.mock, "first", function(api)
        api.GetZone(3):SetAnimal("SOME_DRAWING")
    end)
    callHuntMap(self.mock, "second", function(api)
        api.GetZone(5):SetVisible(true)
    end)
end

function TestHuntMapOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the map as "second" and has the player take it out.
function TestHuntMapOwners:OpenAsSecond()
    openMap(self.mock, "second", self.closes)
    self.mock.ticks(2)
    self.mock.itemInteraction.running = true
    self.mock.ticks(1)
end

function TestHuntMapOwners:test_skips_callback_when_owner_stops()
    self:OpenAsSecond()

    self.mock.stop("second")
    self.mock.ticks(1)

    lu.assertEquals(#self.closes, 0)
end

function TestHuntMapOwners:test_closes_map_when_owner_stops()
    self:OpenAsSecond()

    self.mock.stop("second")
    self.mock.ticks(1)

    lu.assertFalse(callHuntMap(self.mock, "first", function(api)
        return api.IsOpen()
    end))
end

function TestHuntMapOwners:test_gives_keys_back_when_owner_stops()
    self.mock.stop("second")

    local visible = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(5):GetVisible()
    end)

    lu.assertFalse(visible)
end

function TestHuntMapOwners:test_gives_keys_again_when_core_restarts()
    callHuntMap(self.mock, "first", function(api)
        api.GetZone(6):SetVisible(true)
    end)
    self.mock.stop("native-huntmap")

    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)

    local visible, animal = callHuntMap(self.mock, "first", function(api)
        return api.GetZone(6):GetVisible(), api.GetZone(3):GetAnimal()
    end)
    lu.assertTrue(visible)
    lu.assertEquals(animal, "SOME_DRAWING")
end

os.exit(lu.LuaUnit.run())
