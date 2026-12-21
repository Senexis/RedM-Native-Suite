-- Integration tests for example-world-states, run against the mock with
-- native-shop: its data, the defaults applied on start and the main menu

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")
local WorldStates = require("support.world_states")

-- The running test's mock and the examples' world
local Mock, World

--- Writes a volume's shape, parts and all, to compare it.
---@param volume table
---@return string
local function getShapeText(volume)
    if volume.shape == "aggregate" then
        local parts = {}
        for index, part in ipairs(volume.parts) do
            parts[index] = getShapeText(part)
        end

        return ("aggregate[%s]"):format(table.concat(parts, ";"))
    end

    local text = { volume.shape }
    for _, vector in ipairs({ volume.coords, volume.rotation, volume.scale }) do
        text[#text + 1] = ("%.3f,%.3f,%.3f"):format(vector.x, vector.y, vector.z)
    end

    return table.concat(text, " ")
end

TestWorldStatesData = {}

function TestWorldStatesData:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
end

function TestWorldStatesData:tearDown()
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

function TestWorldStatesData.test_volumes_of_one_shape_share_a_name_across_entries()
    local example = WorldStates.Get(World)
    local names = {}

    for _, entry in ipairs(example.WorldStates) do
        local own = {}
        for _, side in ipairs({ entry.on or {}, entry.off or {} }) do
            for name, volume in pairs(side.volumes or {}) do
                local shape = getShapeText(volume)
                own[shape] = own[shape] or {}
                own[shape][name] = true
            end
        end

        for shape, entryNames in pairs(own) do
            local shared = false
            for name in pairs(entryNames) do
                shared = shared or names[shape] == nil or names[shape][name]
            end

            lu.assertTrue(shared, entry.id .. "'s volumes overlap another entry's under another name")
            names[shape] = names[shape] or entryNames
        end
    end
end

function TestWorldStatesData.test_formats_hashes_as_hex()
    local States = WorldStates.Get(World).States

    lu.assertEquals(States.FormatKey(-1), "0xFFFFFFFF")
    lu.assertEquals(States.FormatKey(0xA1B2), "0x0000A1B2")
end

function TestWorldStatesData.test_every_entry_names_a_script()
    for _, entry in ipairs(WorldStates.Get(World).WorldStates) do
        lu.assertNotNil(entry.scripts and entry.scripts[1], entry.id .. " names no script")
    end
end

function TestWorldStatesData.test_script_changes_leave_the_world_alone_while_off()
    for _, entry in ipairs(WorldStates.Get(World).States.byCategory.scripts) do
        lu.assertNil(entry.off, entry.id .. " changes something while off")
    end
end

function TestWorldStatesData.test_loads_online_map_pieces_on_start()
    local initial = WorldStates.GetEntry(World, "online_initial_map_pieces")

    local hash = WorldStates.GetFirstIpl(initial.on)

    lu.assertTrue(World.gameWorld.ipls[hash])
end

function TestWorldStatesData.test_windows_markers_and_store_are_on_by_default()
    local States = WorldStates.Get(World).States

    for _, id in ipairs({
        "valentine_bank_windows",
        "valentine_saloon_windows",
        "valentine_genstore_active",
        "fast_travel_markers",
    }) do
        lu.assertTrue(States.GetDefault(States.byId[id]), id)
    end
end

function TestWorldStatesData.test_no_later_entry_turns_saloon_windows_off_online()
    local saloonWindows = WorldStates.Get(World).States.Resolve({}).entitySets.front_windows

    lu.assertTrue(saloonWindows.value)
end

function TestWorldStatesData.test_clemens_point_ground_fills_the_hole_online()
    local clemensGround = WorldStates.Get(World).States.Resolve({}).ipls[0xA6CB6557]

    lu.assertTrue(clemensGround.value)
end

function TestWorldStatesData.test_makes_location_volumes_and_guard_zones()
    local wantedVolumes = 0
    for _ in pairs(WorldStates.Get(World).States.Resolve({}).volumes) do
        wantedVolumes = wantedVolumes + 1
    end

    local made = 0
    for _ in pairs(World.liveVolumes) do
        made = made + 1
    end

    lu.assertTrue(wantedVolumes > 500)
    lu.assertEquals(made, wantedVolumes)
    lu.assertNotNil(World.guardZones.ANNESBURG_MINES)
end

TestWorldStatesMainMenu = {}

function TestWorldStatesMainMenu:setUp()
    World = WorldStates.Start()
    Mock = World.Mock
    self.mock = Mock
    World.Open("world_states")
end

function TestWorldStatesMainMenu:tearDown()
    World.Close("example-world-states")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

function TestWorldStatesMainMenu.test_shows_its_title()
    lu.assertEquals(Mock.player.title(), "WORLD STATES")
end

function TestWorldStatesMainMenu.test_lists_a_row_per_place_and_eleven_more()
    local places = WorldStates.Get(World).Places.GetAll()

    lu.assertEquals(Mock.shopApp.size, #places + 11)
end

function TestWorldStatesMainMenu.test_lists_modes_before_places()
    lu.assertEquals(Mock.player.rowLabel(1), "List By")
    lu.assertEquals(Mock.player.rowLabel(2), "Online Defaults")
    lu.assertEquals(Mock.player.rowLabel(3), "Story Start")
    lu.assertEquals(Mock.player.rowLabel(4), "Endless Summer")
    lu.assertEquals(Mock.player.rowLabel(5), "Valentine")
end

function TestWorldStatesMainMenu.test_places_list_no_hidden_entry_and_end_with_everywhere()
    local places = WorldStates.Get(World).Places.GetAll()

    for _, place in ipairs(places) do
        for _, entry in ipairs(place.entries) do
            lu.assertFalse(entry.hidden == true, ("hidden %s listed under %s"):format(entry.id, place.label))
        end
    end

    lu.assertEquals(places[#places].label, "Everywhere")
end

function TestWorldStatesMainMenu.test_status_reads_applied()
    WorldStates.FocusLabel(World, "Status")

    lu.assertEquals(Mock.player.row(Mock.shopApp.focus).rightRawText, "Applied")
end

function TestWorldStatesMainMenu.test_every_row_of_every_place_and_group_has_tooltip_and_short_prompts()
    local places = WorldStates.Get(World).Places.GetAll()

    -- World.Focus fails on a row without a tooltip or with a long prompt
    for _, place in ipairs(places) do
        WorldStates.OpenLabel(World, place.label)
        for placeRow = 0, (Mock.shopApp.size or 0) - 1 do
            World.Focus(placeRow)
            if World.GetPromptLabel("select") == "Open" then
                World.Press("select")
                Mock.ticks(6)
                for groupRow = 0, (Mock.shopApp.size or 0) - 1 do
                    World.Focus(groupRow)
                end

                Mock.player.back()
                Mock.ticks(8)
            end
        end

        Mock.player.back()
        Mock.ticks(8)
    end

    lu.assertEquals(Mock.player.title(), "WORLD STATES")
end

os.exit(lu.LuaUnit.run())
