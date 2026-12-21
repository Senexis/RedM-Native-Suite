-- Integration tests for example-map's /map_example command, run against the
-- mock with native-map: opening the map on its cards, the mine's card counting
-- its selects, joining the race and clearing its cards and zones

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Map = require("support.map")

local EXAMPLE <const> = "example-map"

TestMapExampleCommand = {}

function TestMapExampleCommand:setUp()
    local Mock = Fixture.NewMock()
    self.mock = Mock
    self.game = Map.InstallGame(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-map")
    Fixture.StartResource(Mock, "resources/[examples]/example-map")
    Mock.ticks(2)
end

function TestMapExampleCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /map_example with arguments, then four frames.
---@param ... string Its arguments.
function TestMapExampleCommand:RunExample(...)
    Fixture.RunCommand(self.mock, "map_example", { ... }, 4)
end

--- Runs /native_map state and gets what it printed.
---@return string
function TestMapExampleCommand:State()
    local before = #self.mock.log
    Fixture.RunCommand(self.mock, "native_map", { "state" }, 0)
    return Fixture.GetLogSince(self.mock, before)
end

--- Finds one of the example's blips by its card's type, not a town.
---@param kind string
---@return integer? blip
function TestMapExampleCommand:BlipOfType(kind)
    return Map.FindBlipOfType(self.mock, self.game, EXAMPLE, kind)
end

--- Hovers the mine's blip and selects it a number of times.
---@param count integer
function TestMapExampleCommand:SelectMine(count)
    local mine = self:BlipOfType("mission")
    Map.Send(self.mock, "ITEM_FOCUSED", "BLIP", mine)
    for _ = 1, count do
        Map.Send(self.mock, "ITEM_SELECTED", "BLIP", mine)
        self.mock.ticks(4)
    end
end

function TestMapExampleCommand:test_opens_map_on_its_cards()
    self:RunExample()

    lu.assertTrue(self.game.app.running)
    lu.assertStrContains(self:State(), "example-map: 5 cards, 3 zones")
end

function TestMapExampleCommand:test_names_every_blip()
    self:RunExample()

    local names = {}
    for _, blip in pairs(self.game.blips) do
        names[#names + 1] = blip.name or "(none)"
    end
    table.sort(names)
    lu.assertEquals(names, {
        "Horse Race",
        "Hunters' Camp",
        "Lost Mine",
        "Valentine",
        "Your Friend",
    })
end

function TestMapExampleCommand:test_centers_map_on_player_with_radius()
    self:RunExample()

    lu.assertEquals(self.game.center.radius, 120.0)
end

function TestMapExampleCommand:test_mine_card_counts_selects()
    self:RunExample()

    self:SelectMine(1)

    lu.assertStrContains(Map.ReadCardText(self.mock, "description") or "", "this card once.")
end

function TestMapExampleCommand:test_mine_card_counts_selects_in_plural()
    self:RunExample()

    self:SelectMine(2)

    lu.assertStrContains(Map.ReadCardText(self.mock, "description") or "", "2 times")
end

function TestMapExampleCommand:test_mine_count_goes_on_when_panel_is_already_open()
    self:RunExample()
    self:SelectMine(1)
    self.game.app.refuse = 1

    self:SelectMine(1)

    lu.assertStrContains(Map.ReadCardText(self.mock, "description") or "", "this card 2 times")
end

function TestMapExampleCommand:test_joining_race_turns_its_prompt_off()
    self:RunExample()
    local race = self:BlipOfType("playlist")
    Map.Send(self.mock, "ITEM_FOCUSED", "BLIP", race)

    Map.Send(self.mock, "ITEM_SELECTED", "CARD", 0)
    self.mock.ticks(4)

    local card = Fixture.CallApi(self.mock, EXAMPLE, "NativeMap", function(api)
        return api.GetCard(race)
    end)
    lu.assertFalse(card.prompt.enabled)
end

function TestMapExampleCommand:test_clear_takes_cards_and_zones_away()
    self:RunExample()

    self:RunExample("clear")

    lu.assertNotStrContains(self:State(), "example-map")
end

function TestMapExampleCommand:test_says_map_did_not_open_when_it_is_open()
    self:RunExample()
    local before = #self.mock.log

    self:RunExample()

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "The map didn't open: open")
end

function TestMapExampleCommand:test_stopping_removes_its_blips()
    self:RunExample()

    self.mock.stop(EXAMPLE)

    lu.assertNil(next(self.game.blips))
end

os.exit(lu.LuaUnit.run())
