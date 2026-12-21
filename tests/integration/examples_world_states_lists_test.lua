-- Integration tests for example-world-states' other lists, run against the
-- mock with native-shop: List By type, script and place, Map Pieces with its
-- Change rows, and entity sets something else keeps switching back

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")
local WorldStates = require("support.world_states")

-- The running test's mock and the examples' world
local Mock, World

TestWorldStatesListBy = {}

function TestWorldStatesListBy:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
    World.Open("world_states")
end

function TestWorldStatesListBy:tearDown()
    World.Close("example-world-states")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Steps List By on a number of times.
---@param steps integer
---@return integer row The List By row.
local function stepListBy(steps)
    local row = nil
    for _ = 1, steps do
        row = WorldStates.FocusLabel(World, "List By")
        Mock.player.adjust(1)
        Mock.ticks(6)
    end

    return row
end

function TestWorldStatesListBy.test_list_by_steps_to_type()
    local row = stepListBy(1)

    lu.assertEquals(WorldStates.GetStepperText(World, row), "Type")
end

function TestWorldStatesListBy.test_list_by_type_lists_volumes()
    stepListBy(1)

    WorldStates.OpenLabel(World, "Volumes")

    lu.assertEquals(Mock.player.title(), "VOLUMES")
end

function TestWorldStatesListBy.test_long_kind_opens_by_place()
    stepListBy(1)
    WorldStates.OpenLabel(World, "Volumes")

    WorldStates.OpenLabel(World, "Valentine")

    lu.assertEquals(Mock.player.title(), "VOLUMES")
    lu.assertTrue(Mock.shopApp.size > 0)
end

function TestWorldStatesListBy.test_list_by_type_lists_script_changes()
    stepListBy(1)

    WorldStates.OpenLabel(World, "Script Changes")

    lu.assertEquals(Mock.player.title(), "SCRIPT CHANGES")
end

function TestWorldStatesListBy.test_list_by_steps_to_script()
    local row = stepListBy(2)

    lu.assertEquals(WorldStates.GetStepperText(World, row), "Script")
end

function TestWorldStatesListBy.test_list_by_script_splits_online_and_story()
    stepListBy(2)

    WorldStates.FocusLabel(World, "Story Scripts")
    WorldStates.OpenLabel(World, "Online Scripts")

    lu.assertEquals(Mock.player.title(), "ONLINE SCRIPTS")
    lu.assertEquals(Mock.player.rowLabel(0), "Search")
end

function TestWorldStatesListBy.test_script_lists_its_world_states()
    stepListBy(2)
    WorldStates.OpenLabel(World, "Online Scripts")

    WorldStates.OpenLabel(World, "long_update")

    lu.assertEquals(Mock.player.title(), "LONG_UPDATE")
end

function TestWorldStatesListBy.test_back_from_script_refocuses_it_on_lazy_list()
    stepListBy(2)
    WorldStates.OpenLabel(World, "Online Scripts")
    WorldStates.OpenLabel(World, "long_update")

    Mock.player.back()
    Mock.ticks(8)

    lu.assertEquals(Mock.player.title(), "ONLINE SCRIPTS")
    lu.assertEquals(Mock.player.rowLabel(Mock.shopApp.focus), "long_update")
end

function TestWorldStatesListBy.test_list_by_place_again_is_saved()
    local row = stepListBy(3)

    lu.assertEquals(WorldStates.GetStepperText(World, row), "Place")
    lu.assertEquals(World.kvp["example-world-states:listBy"], "place")
end

TestWorldStatesMapPieces = {}

function TestWorldStatesMapPieces:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
    World.Open("world_states")
end

function TestWorldStatesMapPieces:tearDown()
    World.Close("example-world-states")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Opens Map Pieces' places from the main menu.
local function openPlaces()
    WorldStates.FocusLabel(World, "Map Pieces")
    World.Press("select")
    Mock.ticks(10)
    WorldStates.FocusLabel(World, "Map Pieces")
    World.Press("select")
    Mock.ticks(10)
end

--- Gets Valentine's first map piece with its label.
---@return table piece
local function getValentinePiece()
    local piece
    Mock.run("example-world-states", function()
        local Pieces = WorldStates.Get(World).Pieces
        piece = Pieces.GetInPlace("ipls", "Valentine")[1]
        piece.label = Pieces.GetLabel(piece)
    end)

    return piece
end

--- Opens Valentine's map pieces, by page first when the list is long, and
--- focuses the first.
---@param piece table The first piece.
local function focusFirstValentinePiece(piece)
    openPlaces()
    WorldStates.FocusLabel(World, "Valentine")
    World.Press("select")
    Mock.ticks(10)
    if Mock.player.rowLabel(0) ~= piece.label then
        World.Focus(0)
        World.Press("select")
        Mock.ticks(10)
    end

    World.Focus(0)
end

--- Presses Change on the focused piece and lets the world follow.
local function change()
    World.Press("select")
    Mock.ticks(60)
end

function TestWorldStatesMapPieces.test_opens_with_its_title()
    WorldStates.FocusLabel(World, "Map Pieces")

    World.Press("select")
    Mock.ticks(10)

    lu.assertEquals(Mock.player.title(), "MAP PIECES")
end

function TestWorldStatesMapPieces.test_lists_places_with_piece_count()
    openPlaces()

    lu.assertEquals(Mock.player.title(), "MAP PIECES")
    lu.assertStrMatches(Mock.player.subtitle(), "%d+ Pieces")
end

function TestWorldStatesMapPieces.test_lists_valentine_pieces_first_to_last()
    local piece = getValentinePiece()

    focusFirstValentinePiece(piece)

    lu.assertNotNil(piece)
    lu.assertEquals(Mock.player.rowLabel(0), piece.label)
end

function TestWorldStatesMapPieces.test_change_loads_the_piece()
    local piece = getValentinePiece()
    focusFirstValentinePiece(piece)

    change()

    lu.assertTrue(WorldStates.Get(World).Effects.GetPiece("ipls", piece.key))
    lu.assertTrue(World.gameWorld.ipls[piece.key])
end

function TestWorldStatesMapPieces.test_change_twice_removes_the_piece()
    local piece = getValentinePiece()
    focusFirstValentinePiece(piece)
    change()

    change()

    lu.assertFalse(WorldStates.Get(World).Effects.GetPiece("ipls", piece.key))
    lu.assertFalse(World.gameWorld.ipls[piece.key])
end

function TestWorldStatesMapPieces.test_change_thrice_leaves_the_piece_to_world_states()
    local piece = getValentinePiece()
    focusFirstValentinePiece(piece)
    change()
    change()

    change()

    lu.assertNil(WorldStates.Get(World).Effects.GetPiece("ipls", piece.key))
end

function TestWorldStatesMapPieces.test_main_menu_counts_a_set_piece()
    local piece = getValentinePiece()
    focusFirstValentinePiece(piece)
    change()

    for _ = 1, 4 do
        if Mock.player.title() == "WORLD STATES" then
            break
        end

        Mock.player.back()
        Mock.ticks(8)
    end

    lu.assertEquals(WorldStates.GetItemRightText(World, "Map Pieces"), "1 Set")
end

TestWorldStatesEntitySets = {}

function TestWorldStatesEntitySets:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
end

function TestWorldStatesEntitySets:tearDown()
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Finds an entity set outside an interior that isn't refreshed.
---@return string? name
local function findPlainSet()
    for name, entitySet in pairs(WorldStates.Get(World).EntitySets) do
        if not entitySet.refresh and not entitySet.interior then return name end
    end
end

--- Fakes one interior whose entity sets something else switches off, and
--- counts the activations of one set.
---@param setName string
---@return table counts { activations }, and active sets by name.
local function fakeInterior(setName)
    local state = { activations = 0, active = {} }
    local globals = Mock.globals
    globals.GetInteriorAtCoords = function()
        return 1
    end
    globals.IsValidInterior = function()
        return true
    end
    globals.IsInteriorEntitySetActive = function(_, name)
        return state.active[name] == true
    end
    globals.ActivateInteriorEntitySet = function(_, name)
        state.active[name] = true
        if name == setName then
            state.activations = state.activations + 1
        end
    end
    globals.DeactivateInteriorEntitySet = function(_, name)
        state.active[name] = false
    end
    return state
end

function TestWorldStatesEntitySets.test_set_switched_back_is_left_alone_after_tries_with_warning()
    local setName = findPlainSet()
    lu.assertNotNil(setName)
    local state = fakeInterior(setName)
    Mock.trigger("example-world-states:pieceChanged", "entitySets", setName, true)
    Mock.ticks(10)

    for _ = 1, 6 do
        state.active[setName] = false
        Mock.ticks(70)
    end

    lu.assertEquals(state.activations, 4)
    lu.assertTrue(Fixture.TakeLogLines(Mock, "keeps switching an entity set back") > 0)
end

os.exit(lu.LuaUnit.run())
