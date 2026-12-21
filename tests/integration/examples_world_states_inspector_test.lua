-- Integration tests for example-world-states' inspector, run against the mock
-- with native-shop: its layers outline, list and label what is near the
-- player, and All Layers shows and hides them

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")
local WorldStates = require("support.world_states")

-- The running test's mock and the examples' world
local Mock, World

-- Where the player stands in Valentine
local VALENTINE <const> = { x = -307.4, y = 813.5, z = 118.83 }

TestWorldStatesInspector = {}

function TestWorldStatesInspector:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
    World.player.pos = { x = VALENTINE.x, y = VALENTINE.y, z = VALENTINE.z }
    World.Open("world_states")
    WorldStates.OpenLabel(World, "Inspector")
end

function TestWorldStatesInspector:tearDown()
    World.Close("example-world-states")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Gets the example's inspector.
---@return table Inspector
local function getInspector()
    return WorldStates.Get(World).Inspector
end

--- Turns on the layer of a row by its label.
---@param label string
local function turnOn(label)
    WorldStates.OpenLabel(World, label)
end

--- Moves the player and runs frames.
---@param position table { x, y, z }
---@param frames integer
local function moveTo(position, frames)
    World.player.pos = { x = position.x, y = position.y, z = position.z }
    Mock.ticks(frames)
end

--- Counts the text lines drawn over a number of frames.
---@param frames integer
---@return integer drawn
local function countTextsDrawn(frames)
    local texts = World.gameWorld.texts
    Mock.ticks(frames)
    return World.gameWorld.texts - texts
end

--- Finds a volume with spawn flags that isn't an aggregate.
---@return string? key
---@return table? volume
local function findSpawnVolume()
    for key, volume in pairs(WorldStates.Get(World).Effects.GetVolumes()) do
        if not volume.value.parts and volume.value.spawnRestriction and volume.value.spawnRestriction[1] ~= 0 then
            return key, volume.value
        end
    end
end

--- Finds where the Twin Rocks guard zone's first volume is.
---@return table? coords
local function findTwinRocks()
    local coords
    Mock.run("example-world-states", function()
        local Effects = WorldStates.Get(World).Effects
        local zone = Effects.GetApplied("guardZones").TWIN_ROCKS
        local volumes = Effects.GetVolumes()
        local volume = zone and volumes[zone.value.registrationStart or zone.value.restricted or zone.value.threat]
        coords = volume and (volume.value.parts and volume.value.parts[1] or volume.value).coords
    end)

    return coords
end

--- Steps Element States to All.
---@return integer row The Element States row.
local function showAllElements()
    local row = WorldStates.FocusLabel(World, "Element States")
    for _ = 1, 4 do
        Mock.player.adjust(1)
        Mock.ticks(6)
    end

    return row
end

function TestWorldStatesInspector.test_opens_with_a_row_per_layer_and_two_more()
    lu.assertEquals(Mock.shopApp.size, #getInspector().LAYERS + 2)
end

function TestWorldStatesInspector.test_volume_outlines_start_off()
    WorldStates.FocusLabel(World, "Volume Outlines")

    lu.assertEquals(WorldStates.GetStepperText(World, Mock.shopApp.focus), "Off")
end

function TestWorldStatesInspector.test_volume_outlines_turn_on_and_draw()
    turnOn("Volume Outlines")
    local lines = World.gameWorld.lines

    Mock.ticks(10)

    lu.assertEquals(WorldStates.GetStepperText(World, Mock.shopApp.focus), "On")
    lu.assertTrue(getInspector().settings.layers.volumes)
    lu.assertTrue(World.gameWorld.lines > lines)
end

function TestWorldStatesInspector.test_inside_list_names_volume_with_its_flags()
    turnOn("Inside List")
    local key, volume = findSpawnVolume()
    lu.assertNotNil(key)

    World.player.pos = { x = volume.coords.x, y = volume.coords.y, z = volume.coords.z }

    local drawn = countTextsDrawn(30)

    local inside = getInspector().inside
    local named = false
    local flagged = false
    for _, text in ipairs(inside) do
        named = named or text:find(key, 1, true) ~= nil
        flagged = flagged or text:find("Spawn: include %u") ~= nil
    end

    lu.assertStrMatches(tostring(inside[1]), "In %d+ volume.*")
    lu.assertTrue(named and flagged, table.concat(inside, " | "))
    lu.assertTrue(drawn > 0)
end

function TestWorldStatesInspector.test_speed_zones_label_rhodes()
    turnOn("Speed Zones")
    moveTo({ x = 1331.1, y = -1284.6, z = 76.5 }, 30)

    local drawn = countTextsDrawn(5)

    lu.assertTrue(drawn > 0)
end

function TestWorldStatesInspector.test_guard_zones_label_zone_at_its_volumes()
    turnOn("Guard Zones")
    local twinRocks = findTwinRocks()
    lu.assertNotNil(twinRocks)
    World.player.pos = { x = twinRocks.x, y = twinRocks.y, z = twinRocks.z }

    local drawn = countTextsDrawn(30)

    lu.assertTrue(drawn > 0)
end

function TestWorldStatesInspector.test_guard_zone_label_lists_roles_inside_screen()
    turnOn("Guard Zones")
    local twinRocks = findTwinRocks()

    moveTo(twinRocks, 30)

    local guardLabel
    for _, label in ipairs(getInspector().labels) do
        if label.text:find("^Guard zone TWIN_ROCKS") then
            guardLabel = label
        end
    end

    lu.assertNotNil(guardLabel)
    lu.assertTrue(#guardLabel.lines >= 2)
    lu.assertStrMatches(guardLabel.lines[1], ".*:")
    local screen = guardLabel.screen
    lu.assertTrue(screen.x - screen.width / 2 >= 0 and screen.x + screen.width / 2 <= 1)
end

function TestWorldStatesInspector.test_inside_list_names_speed_zone()
    turnOn("Inside List")
    local rhodesZone
    for _, state in pairs(WorldStates.Get(World).Effects.GetApplied("speedZones")) do
        rhodesZone = rhodesZone or state.value
    end

    lu.assertNotNil(rhodesZone)
    moveTo({ x = rhodesZone[1], y = rhodesZone[2], z = rhodesZone[3] }, 30)

    local listed = false
    for _, text in ipairs(getInspector().inside) do
        listed = listed or text:find("^In 1 speed zone") ~= nil
    end

    lu.assertTrue(listed, table.concat(getInspector().inside, " | "))
end

function TestWorldStatesInspector.test_inside_list_names_guard_zone_roles()
    turnOn("Inside List")
    local twinRocks = findTwinRocks()

    moveTo(twinRocks, 30)

    local listed = false
    for _, text in ipairs(getInspector().inside) do
        listed = listed or text:find("^In %d+ guard zone") ~= nil
    end

    lu.assertTrue(listed, table.concat(getInspector().inside, " | "))
end

function TestWorldStatesInspector.test_element_states_all_labels_map_pieces()
    local row = showAllElements()

    local drawn = countTextsDrawn(30)

    local mapPieces = 0
    for _, label in ipairs(getInspector().labels) do
        if label.text:find("^Map piece ") then
            mapPieces = mapPieces + 1
        end
    end

    lu.assertEquals(WorldStates.GetStepperText(World, row), "All")
    lu.assertTrue(drawn > 0)
    lu.assertTrue(mapPieces > 0)
end

function TestWorldStatesInspector.test_labels_stack_and_list_draws_clear_of_menu()
    turnOn("Volume Outlines")
    turnOn("Inside List")
    turnOn("Speed Zones")
    turnOn("Guard Zones")
    showAllElements()

    Mock.ticks(30)

    local drawnLabels = {}
    for _, label in ipairs(getInspector().labels) do
        if label.screen then
            drawnLabels[#drawnLabels + 1] = label.screen
        end
    end

    local overlaps = 0
    for index, first in ipairs(drawnLabels) do
        for other = index + 1, #drawnLabels do
            local second = drawnLabels[other]
            local apart = first.y >= second.y + second.height or second.y >= first.y + first.height
            if math.abs(first.x - second.x) < (first.width + second.width) / 2 and not apart then
                overlaps = overlaps + 1
            end
        end
    end

    lu.assertTrue(#drawnLabels > 1)
    lu.assertEquals(overlaps, 0)
    lu.assertTrue(getInspector().listRight)
end

function TestWorldStatesInspector.test_all_layers_shows_every_layer()
    local allLayers = WorldStates.FocusLabel(World, "All Layers")

    World.Press("select")
    Mock.ticks(6)

    lu.assertTrue(getInspector().AreAllShown())
    lu.assertEquals(WorldStates.GetStepperText(World, allLayers + 1), "On")
end

function TestWorldStatesInspector.test_all_layers_again_hides_layers_and_elements_and_stops_drawing()
    local elementStates = showAllElements()
    local allLayers = WorldStates.FocusLabel(World, "All Layers")
    World.Press("select")
    Mock.ticks(6)

    World.Press("select")
    Mock.ticks(10)
    local lines = World.gameWorld.lines
    Mock.ticks(10)

    lu.assertFalse(getInspector().IsShown())
    lu.assertEquals(WorldStates.GetStepperText(World, allLayers + 1), "Off")
    lu.assertEquals(WorldStates.GetStepperText(World, elementStates), "None")
    lu.assertEquals(World.gameWorld.lines, lines)
end

os.exit(lu.LuaUnit.run())
