-- Integration tests for example-world-states' entry rows, run against the mock
-- with native-shop: Valentine's doctor lockdown turned on and off, the
-- worldstates permission, Info and Teleport

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")
local WorldStates = require("support.world_states")

-- The running test's mock and the examples' world
local Mock, World

-- The lockdown the tests turn on and off
local DOCTOR <const> = "valentine_lockdown_doctor"

TestWorldStatesLockdown = {}

function TestWorldStatesLockdown:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
    World.Open("world_states")
    WorldStates.OpenLabel(World, "Valentine")
    self.doctor = WorldStates.GetEntry(World, DOCTOR)
    self.row = WorldStates.FocusLabel(World, self.doctor.label)
end

function TestWorldStatesLockdown:tearDown()
    World.Close("example-world-states")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    self.doctor = nil
    self.row = nil
    Mock = nil
    World = nil
end

--- Turns the focused lockdown on or off and lets the world follow.
local function toggleDoctor()
    World.Press("select")
    Mock.ticks(40)
end

function TestWorldStatesLockdown.test_place_opens_with_its_title()
    lu.assertEquals(Mock.player.title(), "VALENTINE")
end

function TestWorldStatesLockdown:test_lockdown_starts_off_as_online_has_it()
    lu.assertEquals(Mock.player.row(self.row).rightRawText, "Off")
    lu.assertEquals(World.GetTooltip(), "As the online world has it")
end

function TestWorldStatesLockdown.test_without_permission_grays_select_and_keeps_teleport()
    WorldStates.SetAce(World, false)

    lu.assertFalse(Mock.player.prompt("select").enabled)
    lu.assertTrue(Mock.player.prompt("option").enabled)
    lu.assertEquals(World.GetTooltip(), "~COLOR_RED~Needs the worldstates permission")
end

function TestWorldStatesLockdown.test_server_refuses_change_without_permission()
    WorldStates.SetAce(World, false)
    local refused
    local shop = WorldStates.GetShop(World)

    Mock.spawn("example-world-states", function()
        refused = { shop.Request("set", DOCTOR, true) }
    end)
    Mock.ticks(10)

    lu.assertFalse(refused[1])
    lu.assertEquals(shop.ToString(refused[2]), "Needs the worldstates permission")
    lu.assertNil(WorldStates.GetOverrides(World)[DOCTOR])
end

--- Sends the server a change and gives back what it answered.
---@param value any
---@return table answer { ok, text }
local function requestSet(value)
    local answer
    local shop = WorldStates.GetShop(World)
    Mock.spawn("example-world-states", function()
        answer = { shop.Request("set", DOCTOR, value) }
    end)
    Mock.ticks(10)
    return answer
end

function TestWorldStatesLockdown.test_server_refuses_changes_past_its_rate_limit()
    local limit = WorldStates.Get(World).Config.rateLimit
    for index = 1, limit.count do
        requestSet(index % 2 == 1)
    end

    local answer = requestSet(true)

    lu.assertFalse(answer[1])
end

function TestWorldStatesLockdown.test_server_takes_changes_again_once_its_window_passes()
    local limit = WorldStates.Get(World).Config.rateLimit
    for index = 1, limit.count do
        requestSet(index % 2 == 1)
    end

    Mock.ticks(limit.perMs // 16 + 10)
    local answer = requestSet(true)

    lu.assertTrue(answer[1])
    lu.assertTrue(WorldStates.GetOverrides(World)[DOCTOR])
end

function TestWorldStatesLockdown.test_permission_coming_back_restores_tooltip()
    WorldStates.SetAce(World, false)

    WorldStates.SetAce(World, true)

    lu.assertEquals(World.GetTooltip(), "As the online world has it")
end

function TestWorldStatesLockdown:test_turning_on_changes_its_map_piece()
    local doctorIpl, doctorOn = WorldStates.GetFirstIpl(self.doctor.on)

    toggleDoctor()

    lu.assertEquals(Mock.player.row(self.row).rightRawText, "On")
    lu.assertEquals(World.gameWorld.ipls[doctorIpl], doctorOn)
end

function TestWorldStatesLockdown.test_turned_on_shows_later_entry_overrides_it()
    toggleDoctor()

    lu.assertStrContains(World.GetTooltip(), "Overridden by Valentine Online Cover")
end

function TestWorldStatesLockdown.test_info_shows_details_then_summary()
    toggleDoctor()

    World.Press("info")
    Mock.ticks(6)
    local details = WorldStates.GetDescription(World)
    local infoLabel = World.GetPromptLabel("info")
    World.Press("info")
    Mock.ticks(6)

    lu.assertStrContains(details, "WS_VALENTINE_LOCKDOWN_DOCTOR")
    lu.assertEquals(infoLabel, "Summary")
    lu.assertStrContains(WorldStates.GetDescription(World), "When on")
end

function TestWorldStatesLockdown:test_teleport_lands_on_ground_at_location_facing_it()
    local player = World.player

    World.Press("option")
    Mock.ticks(10)

    lu.assertAlmostEquals(player.pos.x, self.doctor.location.x, 0.1)
    lu.assertAlmostEquals(player.pos.y, self.doctor.location.y, 0.1)
    lu.assertEquals(player.pos.z, 50.0)
    lu.assertEquals(player.heading, self.doctor.heading or 0)
end

function TestWorldStatesLockdown:test_turning_off_saves_no_override()
    toggleDoctor()
    World.Focus(self.row)

    toggleDoctor()

    lu.assertEquals(Mock.player.row(self.row).rightRawText, "Off")
    lu.assertNil(WorldStates.GetOverrides(World)[DOCTOR])
end

function TestWorldStatesLockdown:test_turning_off_leaves_no_clashes()
    toggleDoctor()
    World.Focus(self.row)
    toggleDoctor()

    Mock.player.back()
    Mock.ticks(8)

    lu.assertEquals(Mock.player.row(WorldStates.FocusLabel(World, "Clashes")).rightRawText, "None")
end

function TestWorldStatesLockdown:test_piece_set_here_wins_over_world_state()
    local doctorHash
    for key, value in pairs(self.doctor.on.ipls or {}) do
        if value == true then
            doctorHash = key
        end
    end

    Mock.trigger("example-world-states:pieceChanged", "ipls", doctorHash, false)
    Mock.trigger("example-world-states:changed", DOCTOR, true)
    Mock.ticks(60)

    local ipls = World.gameWorld.ipls
    lu.assertTrue(ipls[doctorHash & 0xFFFFFFFF] == false or ipls[doctorHash] == false)
end

TestWorldStatesTeleport = {}

function TestWorldStatesTeleport:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
    self.mines = WorldStates.GetEntry(World, "annesburg_guard_annesburg_mines")
end

function TestWorldStatesTeleport:tearDown()
    Examples.AssertClean(Fixture.ReleaseMock(self))
    self.mines = nil
    Mock = nil
    World = nil
end

--- Teleports to an entry as its row's Teleport does.
---@param entry table
---@param frames integer The frames to run after.
local function teleportTo(entry, frames)
    Mock.spawn("example-world-states", function()
        WorldStates.Get(World).Teleport.ToEntry(entry)
    end)
    Mock.ticks(frames)
end

--- Checks whether a point is in any of an entry's volumes.
---@param entry table
---@param point table { x, y, z }
---@return boolean
local function isInZone(entry, point)
    local isInsideShape = WorldStates.Get(World).Effects.IsInsideShape
    for _, volume in pairs(entry.on.volumes) do
        for _, part in ipairs(volume.parts or { volume }) do
            if isInsideShape(part, point) then return true end
        end
    end

    return false
end

function TestWorldStatesTeleport.test_lands_on_floor_under_a_roof()
    local shutters = WorldStates.GetEntry(World, "valentine_bank_shutters_closed")
    Mock.globals.GetGroundZAndNormalFor_3dCoord = function(_, _, top)
        if top > shutters.location.z + 10.0 then return true, shutters.location.z + 9.0 end

        return true, shutters.location.z
    end

    teleportTo(shutters, 10)

    lu.assertAlmostEquals(World.player.pos.z, shutters.location.z, 0.01)
end

function TestWorldStatesTeleport.test_mine_locations_are_outside_their_zones()
    for _, id in ipairs({
        "annesburg_guard_annesburg_mines",
        "story_annesburg_guard_annesburg_mines",
    }) do
        local entry = WorldStates.GetEntry(World, id)

        lu.assertFalse(isInZone(entry, entry.location), id)
    end
end

function TestWorldStatesTeleport:test_mines_land_at_location_facing_entrance_near_label()
    local mines = self.mines
    local player = World.player
    local zone = mines.on.guardZones.ANNESBURG_MINES.position

    teleportTo(mines, 10)

    local labelDistance = math.sqrt((player.pos.x - zone.x) ^ 2 + (player.pos.y - zone.y) ^ 2 + (mines.location.z - zone.z - 4.0) ^ 2)
    lu.assertAlmostEquals(player.pos.x, mines.location.x, 0.1)
    lu.assertAlmostEquals(player.pos.y, mines.location.y, 0.1)
    lu.assertEquals(player.heading, mines.heading)
    lu.assertTrue(mines.heading > 70.0 and mines.heading < 110.0)
    lu.assertTrue(labelDistance < WorldStates.Get(World).Config.inspectorDistance)
end

--- Makes an entry at the mines' zone position, which is inside the zone.
---@param test table The test class.
---@return table entry
local function getInsideEntry(test)
    return { location = test.mines.on.guardZones.ANNESBURG_MINES.position, on = test.mines.on }
end

--- Makes the ground probes answer 60 m low and 96 m high, noting each top,
--- and the collision load once loaded() is true.
---@param probes number[] Gets each probe's top.
---@param loaded fun(): boolean
local function fakeGround(probes, loaded)
    Mock.globals.HasCollisionLoadedAroundEntity = function()
        return loaded() and 1 or 0
    end
    Mock.globals.GetGroundZAndNormalFor_3dCoord = function(_, _, top)
        probes[#probes + 1] = top
        if top < 500.0 then return true, 60.0 end

        return true, 96.0
    end
end

function TestWorldStatesTeleport:test_zone_position_is_inside_zone()
    local inside = getInsideEntry(self)

    lu.assertTrue(isInZone(inside, inside.location))
end

function TestWorldStatesTeleport:test_waits_for_collision_before_searching_ground()
    local probes = {}
    fakeGround(probes, function()
        return false
    end)

    teleportTo(getInsideEntry(self), 5)

    lu.assertEquals(#probes, 0)
end

function TestWorldStatesTeleport:test_inside_location_lands_outside_facing_middle_on_highest_ground()
    local probes = {}
    local loaded = false
    fakeGround(probes, function()
        return loaded
    end)
    local inside = getInsideEntry(self)
    local player = World.player
    teleportTo(inside, 5)

    loaded = true
    Mock.ticks(10)

    local middle = { x = 0.0, y = 0.0, count = 0 }
    for _, volume in pairs(self.mines.on.volumes) do
        for _, part in ipairs(volume.parts or { volume }) do
            middle.x = middle.x + part.coords.x
            middle.y = middle.y + part.coords.y
            middle.count = middle.count + 1
        end
    end

    local facing = math.deg(math.atan(-(middle.x / middle.count - player.pos.x), middle.y / middle.count - player.pos.y)) % 360.0
    local headingOff = math.abs((player.heading - facing + 180.0) % 360.0 - 180.0)
    lu.assertFalse(isInZone(inside, { x = player.pos.x, y = player.pos.y, z = inside.location.z }))
    lu.assertTrue(headingOff < 1.0)
    lu.assertEquals(player.pos.z, 96.0)
end

os.exit(lu.LuaUnit.run())
