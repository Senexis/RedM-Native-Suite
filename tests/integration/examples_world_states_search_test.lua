-- Integration tests for example-world-states' search, run against the mock
-- with native-shop: Beecher's Hope's options, no results, hidden entries,
-- volume rows and map pieces found by hash

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")
local WorldStates = require("support.world_states")

-- The running test's mock and the examples' world
local Mock, World

TestWorldStatesSearch = {}

function TestWorldStatesSearch:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
    World.Open("world_states")
end

function TestWorldStatesSearch:tearDown()
    World.Close("example-world-states")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Searches for Beecher's Hope and opens its options.
---@return table beechers The entry.
local function openBeechersOptions()
    local beechers = WorldStates.GetEntry(World, "beechers_hope")
    WorldStates.Search(World, "Beecher")
    WorldStates.OpenLabel(World, beechers.label)
    return beechers
end

--- Applies Beecher's Hope's finished house from its options.
---@return integer row The house's row.
local function applyHouse(beechers)
    local house = WorldStates.FocusLabel(World, beechers.options[7].label)
    World.Press("select")
    Mock.ticks(60)
    return house
end

--- Counts the live volumes.
---@return integer count
local function countVolumes()
    local count = 0
    for _ in pairs(World.liveVolumes) do
        count = count + 1
    end

    return count
end

function TestWorldStatesSearch.test_opens_with_only_the_search_row()
    WorldStates.OpenLabel(World, "Search")

    lu.assertEquals(Mock.player.title(), "SEARCH")
    lu.assertEquals(Mock.shopApp.size, 1)
end

function TestWorldStatesSearch.test_beechers_hope_starts_at_the_shack()
    local beechers = WorldStates.GetEntry(World, "beechers_hope")

    WorldStates.Search(World, "Beecher")

    local row = WorldStates.FocusLabel(World, beechers.label)
    local startIndex = WorldStates.Get(World).States.GetDefault(beechers)
    lu.assertEquals(startIndex, 2)
    lu.assertEquals(Mock.player.row(row).rightRawText, beechers.options[startIndex].label)
end

function TestWorldStatesSearch.test_beechers_hope_options_tick_the_applied_one()
    local beechers = openBeechersOptions()

    lu.assertEquals(Mock.player.subtitle(), beechers.label)
    lu.assertTrue(Mock.player.row(1).equipped)
end

function TestWorldStatesSearch.test_applying_house_saves_it_and_moves_tick()
    local beechers = openBeechersOptions()

    local house = applyHouse(beechers)

    lu.assertEquals(WorldStates.GetOverrides(World).beechers_hope, 7)
    lu.assertTrue(Mock.player.row(house).equipped)
    lu.assertNotEquals(Mock.player.row(1).equipped, true)
    lu.assertFalse(Mock.player.prompt("select").enabled)
end

function TestWorldStatesSearch.test_applying_house_changes_map_pieces()
    local beechers = openBeechersOptions()

    applyHouse(beechers)

    local houseIpl, houseOn = WorldStates.GetFirstIpl(beechers.options[7].effects)
    lu.assertEquals(World.gameWorld.ipls[houseIpl], houseOn)
end

function TestWorldStatesSearch.test_applied_house_shows_on_its_row()
    local beechers = openBeechersOptions()
    applyHouse(beechers)

    Mock.player.back()
    Mock.ticks(8)

    local row = WorldStates.FocusLabel(World, beechers.label)
    lu.assertEquals(Mock.player.row(row).rightRawText, beechers.options[7].label)
end

function TestWorldStatesSearch.test_search_without_matches_shows_no_results()
    WorldStates.Search(World, "nothing like this")

    lu.assertEquals(Mock.player.rowLabel(1), "No Results")
end

function TestWorldStatesSearch.test_finds_hidden_entry()
    WorldStates.Search(World, "bank lights")

    WorldStates.FocusLabel(World, WorldStates.GetEntry(World, "rhodes_bank_lights_off").label)

    lu.assertStrContains(World.GetTooltip(), "Hidden")
end

function TestWorldStatesSearch.test_volume_row_removes_and_makes_its_volume()
    local wantedVolumes = countVolumes()
    WorldStates.Search(World, "Barber Avoidance")
    WorldStates.FocusLabel(World, WorldStates.GetEntry(World, "valentine_barber_avoidance").label)

    World.Press("select")
    Mock.ticks(60)
    local turnedOff = countVolumes()
    World.Press("select")
    Mock.ticks(60)

    lu.assertEquals(turnedOff, wantedVolumes - 1)
    lu.assertEquals(countVolumes(), wantedVolumes)
end

function TestWorldStatesSearch.test_finds_map_piece_by_hash()
    local piece
    Mock.run("example-world-states", function()
        local Pieces = WorldStates.Get(World).Pieces
        piece = Pieces.GetInPlace("ipls", "Valentine")[1]
        piece.label = Pieces.GetLabel(piece)
    end)

    WorldStates.Search(World, ("%08x"):format(piece.key))

    lu.assertEquals(math.type(piece.key), "integer")
    lu.assertNotNil(WorldStates.FocusLabel(World, piece.label))
end

os.exit(lu.LuaUnit.run())
