-- Integration tests for example-world-states' modes, run against the mock with
-- native-shop: Online Defaults, Story Start and Endless Summer, switching
-- between them, Unlock Buildings and Reset All

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")
local WorldStates = require("support.world_states")

-- The running test's mock and the examples' world
local Mock, World

TestWorldStatesModes = {}

function TestWorldStatesModes:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
    World.Open("world_states")
end

function TestWorldStatesModes:tearDown()
    World.Close("example-world-states")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Gets a map piece the story world loads and the online one doesn't, and one
--- the other way round.
---@return integer? storyIpl
---@return integer? onlineIpl
local function getOneWorldIpls()
    local storyWorld = WorldStates.GetEntry(World, "story_world")
    local initial = WorldStates.GetEntry(World, "online_initial_map_pieces")
    local storyIpl = nil
    local onlineIpl = nil
    for ipl, load in pairs(storyWorld.on.ipls) do
        if load == true and initial.on.ipls[ipl] == nil then
            storyIpl = ipl
            break
        end
    end

    for ipl, load in pairs(initial.on.ipls) do
        if load == true and storyWorld.on.ipls[ipl] == nil then
            onlineIpl = ipl
            break
        end
    end

    return storyIpl, onlineIpl
end

function TestWorldStatesModes.test_online_defaults_lists_every_default_entry()
    local defaultCount = 0
    for _, entry in ipairs(WorldStates.Get(World).WorldStates) do
        if entry.default and not entry.hidden then
            defaultCount = defaultCount + 1
        end
    end

    WorldStates.OpenLabel(World, "Online Defaults")

    lu.assertEquals(Mock.player.subtitle(), "Online Defaults")
    lu.assertEquals(Mock.player.rowLabel(0), "Search")
    lu.assertEquals(Mock.player.rowLabel(1), "Filter")
    lu.assertEquals(Mock.shopApp.size, defaultCount + 2)
    lu.assertEquals(Mock.player.row(2).rightRawText, "On")
end

function TestWorldStatesModes.test_online_defaults_search_keeps_focus_on_search_row()
    WorldStates.OpenLabel(World, "Online Defaults")
    World.keyboard.text = "Valentine"
    World.Focus(0)

    World.Press("select")
    Mock.ticks(30)

    lu.assertEquals(Mock.shopApp.focus, 0)
    lu.assertEquals(Mock.player.rowLabel(0), "Search")
end

function TestWorldStatesModes.test_online_defaults_info_switches_a_lazy_row_to_details()
    WorldStates.OpenLabel(World, "Online Defaults")
    World.Focus(2)

    World.Press("info")
    Mock.ticks(6)

    lu.assertEquals(World.GetPromptLabel("info"), "Summary")
end

function TestWorldStatesModes.test_one_world_loads_pieces_the_other_does_not()
    local storyIpl, onlineIpl = getOneWorldIpls()

    lu.assertNotNil(storyIpl)
    lu.assertNotNil(onlineIpl)
end

function TestWorldStatesModes.test_online_defaults_is_active_and_story_start_can_switch()
    local storyRow = WorldStates.FocusLabel(World, "Story Start")

    local onlineRow = WorldStates.FocusLabel(World, "Online Defaults")
    World.Focus(storyRow)

    lu.assertEquals(Mock.player.row(onlineRow).rightRawText, "Active")
    lu.assertEquals(World.GetPromptLabel("option"), "Switch")
end

function TestWorldStatesModes.test_story_start_lists_story_world_first_off_online()
    WorldStates.OpenLabel(World, "Story Start")

    lu.assertEquals(Mock.player.subtitle(), "Story Start")
    lu.assertEquals(Mock.player.rowLabel(2), WorldStates.GetEntry(World, "story_world").label)
    lu.assertEquals(Mock.player.row(2).rightRawText, "Off")
end

function TestWorldStatesModes.test_switch_to_story_start_makes_it_active()
    WorldStates.Switch(World, "Story Start")

    local storyRow = WorldStates.FocusLabel(World, "Story Start")
    lu.assertEquals(WorldStates.Get(World).States.mode, "story")
    lu.assertEquals(Mock.player.row(storyRow).rightRawText, "Active")
    lu.assertEquals(Mock.player.subtitle(), "The Story's Start")
end

function TestWorldStatesModes.test_switch_to_story_start_swaps_map_pieces()
    local storyIpl, onlineIpl = getOneWorldIpls()

    WorldStates.Switch(World, "Story Start")

    lu.assertTrue(World.gameWorld.ipls[storyIpl])
    lu.assertNotEquals(World.gameWorld.ipls[onlineIpl], true)
end

function TestWorldStatesModes.test_story_start_has_shack_and_saloon_windows()
    WorldStates.Switch(World, "Story Start")

    local States = WorldStates.Get(World).States
    lu.assertEquals(States.GetDefault(WorldStates.GetEntry(World, "beechers_hope")), 2)
    lu.assertTrue(States.Resolve({}).entitySets.front_windows.value)
end

function TestWorldStatesModes.test_endless_summer_decorates_the_house()
    local beechers = WorldStates.GetEntry(World, "beechers_hope")
    WorldStates.Switch(World, "Story Start")

    WorldStates.Switch(World, "Endless Summer")

    local States = WorldStates.Get(World).States
    local decorated = States.GetDefault(beechers)
    local decoratedIpl, decoratedOn = WorldStates.GetFirstIpl(beechers.options[decorated].effects)
    lu.assertEquals(States.mode, "endless")
    lu.assertEquals(Mock.player.subtitle(), "Endless Summer")
    lu.assertEquals(beechers.options[decorated].label, "House Fully Decorated")
    lu.assertEquals(World.gameWorld.ipls[decoratedIpl], decoratedOn)
end

function TestWorldStatesModes.test_endless_summer_keeps_story_world_and_leaves_camp()
    WorldStates.Switch(World, "Story Start")

    WorldStates.Switch(World, "Endless Summer")

    local States = WorldStates.Get(World).States
    local clemens = WorldStates.GetEntry(World, "camp_clemens_point")
    lu.assertTrue(States.GetDefault(WorldStates.GetEntry(World, "story_world")))
    lu.assertEquals(clemens.options[States.GetDefault(clemens)].label, "After the Gang")
end

--- Switches to story mode, Endless Summer and back online.
local function switchRound()
    WorldStates.Switch(World, "Story Start")
    WorldStates.Switch(World, "Endless Summer")
    WorldStates.Switch(World, "Online Defaults")
end

function TestWorldStatesModes.test_switching_back_matches_every_map_piece()
    switchRound()

    local wantedIpls = WorldStates.Get(World).States.Resolve(WorldStates.GetOverrides(World)).ipls
    lu.assertEquals(WorldStates.Get(World).States.mode, "online")
    for ipl, want in pairs(wantedIpls) do
        lu.assertEquals(World.gameWorld.ipls[ipl] == true, want.value == true, ("map piece %08X"):format(ipl))
    end
end

function TestWorldStatesModes.test_dropped_map_piece_is_asked_for_again()
    local _, onlineIpl = getOneWorldIpls()
    local beechers = WorldStates.GetEntry(World, "beechers_hope")
    switchRound()
    local shackIpl
    for ipl, on in pairs(beechers.options[WorldStates.Get(World).States.GetDefault(beechers)].effects.ipls) do
        if on then
            shackIpl = ipl
            break
        end
    end

    World.gameWorld.ipls[shackIpl] = false
    Mock.ticks(150)

    lu.assertTrue(World.gameWorld.ipls[shackIpl])
    lu.assertTrue(World.gameWorld.ipls[onlineIpl])
end

function TestWorldStatesModes.test_guard_zones_go_before_their_volumes_across_switches()
    WorldStates.FocusLabel(World, "Story Start")
    World.Press("option")
    WorldStates.Confirm(World)
    Mock.ticks(120)

    WorldStates.FocusLabel(World, "Online Defaults")
    World.Press("option")
    WorldStates.Confirm(World)
    Mock.ticks(120)

    lu.assertEquals(#World.deletedInZones, 0)
    lu.assertNotNil(World.guardZones.ANNESBURG_MINES)
end

function TestWorldStatesModes.test_unlock_buildings_counts_closed_ones()
    WorldStates.FocusLabel(World, "Unlock Buildings")

    Mock.ticks(6)

    lu.assertStrMatches(tostring(WorldStates.GetItemRightText(World, "Unlock Buildings")), "%d+ Closed")
end

function TestWorldStatesModes.test_unlock_buildings_opens_closed_buildings_online()
    WorldStates.FocusLabel(World, "Unlock Buildings")
    Mock.ticks(6)

    World.Press("select")
    Mock.ticks(60)

    local overrides = WorldStates.GetOverrides(World)
    lu.assertFalse(overrides.mp_strawberry_dr_milo)
    lu.assertFalse(overrides.online_no_doctors_office)
    lu.assertTrue(overrides.story_std_doctors_office)
    lu.assertEquals(WorldStates.GetItemRightText(World, "Unlock Buildings"), "All Open")
end

function TestWorldStatesModes.test_unlock_buildings_in_story_ends_lockdown_and_leaves_story_doctor()
    WorldStates.FocusLabel(World, "Story Start")
    World.Press("option")
    WorldStates.Confirm(World)
    Mock.ticks(60)
    WorldStates.ServerSet(World, "valentine_lockdown_doctor", true)
    WorldStates.FocusLabel(World, "Unlock Buildings")

    World.Press("select")
    Mock.ticks(60)

    local overrides = WorldStates.GetOverrides(World)
    lu.assertNil(overrides.valentine_lockdown_doctor)
    lu.assertNil(overrides.mp_strawberry_dr_milo)
end

function TestWorldStatesModes.test_server_change_shows_as_override()
    WorldStates.ServerSet(World, "mp_hideout_twin_rocks", true)

    lu.assertTrue(WorldStates.GetOverrides(World).mp_hideout_twin_rocks)
end

function TestWorldStatesModes.test_reset_all_dialog_starts_on_no()
    WorldStates.FocusLabel(World, "Reset All")

    World.Press("select")
    Mock.ticks(10)

    lu.assertEquals(Mock.player.subtitle(), "Reset Every World State?")
    lu.assertEquals(Mock.shopApp.focus, 1)
    lu.assertEquals(Mock.get("GenericShop.Scene.ItemTooltip"), "Resets it for everyone")
end

function TestWorldStatesModes.test_switch_dialog_has_its_footer()
    WorldStates.FocusLabel(World, "Story Start")

    World.Press("option")
    Mock.ticks(10)

    lu.assertStrContains(Mock.player.subtitle(), "Switch to ")
    lu.assertEquals(Mock.get("GenericShop.Scene.ItemTooltip"), "Every world state goes to its defaults")
end

function TestWorldStatesModes.test_reset_all_no_keeps_changes()
    WorldStates.ServerSet(World, "mp_hideout_twin_rocks", true)
    WorldStates.FocusLabel(World, "Reset All")
    World.Press("select")
    Mock.ticks(10)

    World.Press("select")
    Mock.ticks(30)

    lu.assertTrue(WorldStates.GetOverrides(World).mp_hideout_twin_rocks)
end

function TestWorldStatesModes.test_reset_all_yes_clears_changes_and_badges()
    WorldStates.ServerSet(World, "mp_hideout_twin_rocks", true)
    WorldStates.FocusLabel(World, "Reset All")
    World.Press("select")

    WorldStates.Confirm(World)
    Mock.ticks(60)

    local initial = WorldStates.GetEntry(World, "online_initial_map_pieces")
    local hash = WorldStates.GetFirstIpl(initial.on)
    lu.assertNil(next(WorldStates.GetOverrides(World)))
    lu.assertNil(World.GetBadge(Mock.player.row(WorldStates.FocusLabel(World, "Story Start"))))
    lu.assertTrue(World.gameWorld.ipls[hash])
end

os.exit(lu.LuaUnit.run())
