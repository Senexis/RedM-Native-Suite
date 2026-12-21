-- Integration tests for example-fasttravel's /fasttravel_example command, run
-- against the mock with native-fasttravel: the stations it opens, fares over
-- the player's cash, refusing Saint Denis, moving the player after a stand-in
-- for the server, and where the player lands on foot, on a horse and on a wagon

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CHANNEL <const> = "FAST_TRAVEL_MENU"

TestFastTravelCommand = {}

function TestFastTravelCommand:setUp()
    self.mock = Fixture.NewMock()
    local globals = self.mock.globals
    globals.AddTextEntry("NFT_FOOTER", "Travel to ~1p~.")
    globals.AddTextEntry("STATION_VALENTINE", "Valentine")

    -- The screen fade
    globals.DoScreenFadeOut = function()
        self.mock.faded = true
    end
    globals.DoScreenFadeIn = function()
        self.mock.faded = false
    end

    -- The player's horse or wagon, 0 for none, and the wagon's draft horses by
    -- harness slot; the road node and ground the move finds (ground returns the
    -- ground's height at x, y, nil for none); every move, heading, freeze,
    -- invincibility and reseat the example makes
    self.mount = 0
    self.vehicle = 0
    self.harness = {}
    self.onMount = true
    self.inVehicle = true
    self.road = { x = -170.0, y = 630.0, z = 113.0, heading = 95.0 }
    self.ground = function()
        return 113.5
    end
    self.positions = { [1] = globals.vector3(0.0, 0.0, 0.0) }
    self.moves = {}
    self.headings = {}
    self.frozen = {}
    self.invincible = {}
    self.remounts = 0
    self.reseats = 0
    self.placed = {}
    globals.GetMount = function()
        return self.mount
    end
    globals.GetVehiclePedIsIn = function()
        return self.vehicle
    end
    globals.DoesEntityExist = function(entity)
        return entity ~= 0
    end
    globals.IsPedOnMount = function()
        return self.onMount
    end
    globals.SetPedOntoMount = function(_, mount)
        self.remounts = self.remounts + 1
        self.remountedOnto = mount
    end
    globals.IsPedInVehicle = function()
        return self.inVehicle
    end
    globals.SetPedIntoVehicle = function(_, vehicle, seat)
        self.reseats = self.reseats + 1
        self.reseatedInto = { vehicle = vehicle, seat = seat }
    end
    globals.GetPedInDraftHarness = function(_, slot)
        return self.harness[slot] or 0
    end
    globals.GetEntityCoords = function(entity)
        return self.positions[entity] or globals.vector3(0.0, 0.0, 0.0)
    end
    globals.GetEntityHeading = function(entity)
        return self.headings[entity] or 0.0
    end
    self.yokeCanBreak = {}
    self.animalsCanDetach = {}
    globals.SetDraftVehicleYokeCanBreak = function(vehicle, canBreak)
        self.yokeCanBreak[vehicle] = canBreak
    end
    globals.SetDraftVehicleAnimalsCanDetach = function(vehicle, canDetach)
        self.animalsCanDetach[vehicle] = canDetach
    end
    globals.SetFocusPosAndVel = function(x, y, z)
        self.focus = { x = x, y = y, z = z }
    end
    globals.ClearFocus = function()
        self.focusCleared = true
    end
    globals.LoadSceneStartSphere = function(x, y, z, radius)
        self.loadScene = { x = x, y = y, z = z, radius = radius }
    end
    globals.IsLoadSceneLoaded = function()
        self.loadedBeforeMove = #self.moves == 0
        return true
    end
    globals.LoadSceneStop = function()
        self.loadSceneStopped = true
    end
    globals.SetEntityCoordsAndHeading = function(entity, x, y, z, heading)
        self.positions[entity] = globals.vector3(x, y, z)
        self.headings[entity] = heading
        self.moves[#self.moves + 1] = {
            entity = entity,
            x = x,
            y = y,
            z = z,
            heading = heading,
            frozen = self.frozen[entity],
        }
    end
    globals.RequestCollisionAtCoord = function() end
    globals.SetEntityCoords = function(entity, x, y, z)
        self.positions[entity] = globals.vector3(x, y, z)
        self.moves[#self.moves + 1] = {
            entity = entity,
            x = x,
            y = y,
            z = z,
            frozen = self.frozen[entity],
        }
    end
    globals.SetEntityHeading = function(entity, heading)
        self.headings[entity] = heading
    end
    globals.FreezeEntityPosition = function(entity, frozen)
        self.frozen[entity] = frozen
    end
    globals.SetEntityInvincible = function(entity, invincible)
        self.invincible[entity] = invincible
    end
    globals.PlaceEntityOnGroundProperly = function(entity)
        self.placed[entity] = "entity"
    end
    globals.SetVehicleOnGroundProperly = function(entity)
        self.placed[entity] = "vehicle"
    end
    globals.HasCollisionLoadedAroundEntity = function()
        return true
    end
    globals.GetClosestVehicleNodeWithHeading = function()
        local road = self.road
        if not road then return false, globals.vector3(0.0, 0.0, 0.0), 0.0 end
        return true, globals.vector3(road.x, road.y, road.z), road.heading
    end
    globals.GetGroundZFor_3dCoord = function(x, y, z)
        self.probedFrom = self.probedFrom or z
        local groundZ = self.ground(x, y)
        if not groundZ or groundZ > z then return false, 0.0 end
        return true, groundZ
    end

    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-fasttravel")
    Fixture.StartResource(self.mock, "resources/[examples]/example-fasttravel")
    self.mock.start("other", {
        "resources/native-lib/client/init.lua",
        "resources/native-fasttravel/client/api.lua",
    })
    self.mock.ticks(2)
end

function TestFastTravelCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /fasttravel_example with arguments, then ten frames.
---@param ... string Its arguments.
function TestFastTravelCommand:RunFastTravel(...)
    Fixture.RunCommand(self.mock, "fasttravel_example", { ... }, 10)
end

--- Calls body as "other", with its NativeFastTravel.
---@param body function Gets NativeFastTravel.
---@return any ... What body returns.
function TestFastTravelCommand:CallMenu(body)
    return Fixture.CallApi(self.mock, "other", "NativeFastTravel", body)
end

--- Checks whether the menu is open.
---@return boolean
function TestFastTravelCommand:IsOpen()
    return self:CallMenu(function(api)
        return api.IsOpen()
    end)
end

--- Gets the menu's rows by label.
---@return table<string, table> rows
---@return integer count
function TestFastTravelCommand:GetRows()
    local list = self.mock.get("FastTravel.locationList")
    local rows = {}
    local count = 0
    for _, item in ipairs(type(list) == "table" and list.items or {}) do
        local row = self.mock.databinding.entries[item.entry]
        rows[row.fields.dynamic_list_item_raw_text_entry.value] = row
        count = count + 1
    end

    return rows, count
end

--- Picks the row with a label, or Back without one, then runs frames.
---@param label string?
function TestFastTravelCommand:Pick(label)
    local row = label and self:GetRows()[label]
    self.mock.PostUiEvent(CHANNEL, {
        event = "ITEM_SELECTED",
        hash = label and "FAST_TRAVEL_UI_EVENT_LOCATION" or "FAST_TRAVEL_UI_EVENT_EXIT",
        datastore = row and row.id or 0,
    })
    self.mock.ticks(3)
end

function TestFastTravelCommand:test_opens_menu()
    self:RunFastTravel()

    lu.assertTrue(self:IsOpen())
end

function TestFastTravelCommand:test_shows_every_station()
    self:RunFastTravel()

    local _, count = self:GetRows()
    lu.assertEquals(count, 15)
end

function TestFastTravelCommand:test_Close_returns_false_for_another_resource()
    self:RunFastTravel()

    local ok = self:CallMenu(function(api)
        return api.Close()
    end)

    lu.assertFalse(ok)
    lu.assertTrue(self:IsOpen())
end

function TestFastTravelCommand:test_tells_open_to_resource_listening_to_all()
    local opens = 0
    self:CallMenu(function(api)
        api.AddEventHandler("open", function()
            opens = opens + 1
        end, { allResources = true })
    end)

    self:RunFastTravel()

    lu.assertEquals(opens, 1)
end

function TestFastTravelCommand:test_disables_station_costing_more_than_cash()
    self:RunFastTravel("cash", "2.5")

    self:RunFastTravel()

    lu.assertFalse(self:GetRows().STATION_TUMBLEWEED.fields.dynamic_list_item_enabled.value)
end

function TestFastTravelCommand:test_every_region_and_station_has_footer()
    self:RunFastTravel("cash", "2.5")
    self:RunFastTravel()

    for region = 1, 6 do
        for label, row in pairs(self:GetRows()) do
            self.mock.PostUiEvent(CHANNEL, {
                event = "ITEM_FOCUSED",
                hash = "FAST_TRAVEL_UI_EVENT_LOCATION",
                datastore = row.id,
            })
            self.mock.ticks(2)

            lu.assertNotEquals(self.mock.get("FastTravel.footer") or "", "", ("region %d, %s"):format(region, label))
        end

        self.mock.PostUiEvent(CHANNEL, {
            event = "TAB_PAGE_INCREMENT",
            hash = "FAST_TRAVEL_UI_EVENT_FILTER",
        })
        self.mock.ticks(2)
    end
end

function TestFastTravelCommand:test_refuse_keeps_menu_open_for_saint_denis()
    self:RunFastTravel("refuse")
    self:RunFastTravel()

    self:Pick("STATION_SAINT_DENIS")

    lu.assertTrue(self:IsOpen())
    lu.assertStrContains(tostring(self.mock.get("FastTravel.footer")), "closed")
end

function TestFastTravelCommand:test_pick_closes_menu()
    self:RunFastTravel()

    self:Pick("Valentine")

    lu.assertFalse(self:IsOpen())
end

function TestFastTravelCommand:test_manual_moves_player_after_stand_in_server()
    self:RunFastTravel("manual")
    self:RunFastTravel()

    self:Pick("Valentine")
    self.mock.time = self.mock.time + 2000
    self.mock.ticks(100)

    lu.assertEquals(#self.moves, 2)
end

--- Picks Valentine and runs the trip, the clock moving past every wait.
function TestFastTravelCommand:Travel()
    self:RunFastTravel()
    self:Pick("Valentine")
    for _ = 1, 30 do
        self.mock.time = self.mock.time + 1000
        self.mock.ticks(5)
    end
end

--- Gets the moves of one entity.
---@param entity integer
---@return table[] moves
function TestFastTravelCommand:MovesOf(entity)
    local moves = {}
    for _, move in ipairs(self.moves) do
        if move.entity == entity then
            moves[#moves + 1] = move
        end
    end

    return moves
end

--- Gives the player a wagon near Valentine, turned 30 degrees, with a draft horse
--- in its harness.
function TestFastTravelCommand:GiveWagon()
    self.vehicle = 60
    self.harness = { [0] = 70 }
    self.positions[60] = self.mock.globals.vector3(-237.0, 682.0, 110.0)
    self.positions[70] = self.mock.globals.vector3(-237.0, 685.0, 110.0)
    self.headings[60] = 30.0
    self.headings[70] = 40.0
end

function TestFastTravelCommand:test_on_foot_waits_frozen_above_station()
    self:Travel()

    local hold = self.moves[1]
    lu.assertEquals(hold.entity, 1)
    lu.assertTrue(hold.frozen)
    lu.assertAlmostEquals(hold.x, -175.067, 0.001)
    lu.assertAlmostEquals(hold.z, 114.133 + 15.0, 0.001)
end

function TestFastTravelCommand:test_on_foot_lands_on_ground_at_station()
    self:Travel()

    local arrival = self.moves[#self.moves]
    lu.assertEquals(#self.moves, 2)
    lu.assertAlmostEquals(arrival.x, -175.067, 0.001)
    lu.assertAlmostEquals(arrival.y, 640.543, 0.001)
    lu.assertEquals(arrival.z, 113.5)
    lu.assertAlmostEquals(self.probedFrom, 115.133, 0.001)
    lu.assertFalse(self.frozen[1])
    lu.assertEquals(self.placed[1], "entity")
    lu.assertEquals(self.remounts, 0)
    lu.assertEquals(self.reseats, 0)
end

function TestFastTravelCommand:test_on_foot_takes_ground_a_little_above_station()
    self.ground = function()
        return 118.0
    end

    self:Travel()

    lu.assertEquals(self.moves[#self.moves].z, 118.0)
end

function TestFastTravelCommand:test_without_ground_goes_back_unfrozen()
    self.ground = function()
        return nil
    end
    self.positions[1] = self.mock.globals.vector3(-500.0, 900.0, 110.0)

    self:Travel()

    local last = self.moves[#self.moves]
    lu.assertEquals({ last.x, last.y, last.z }, { -500.0, 900.0, 110.0 })
    lu.assertTrue(last.frozen)
    lu.assertFalse(self.frozen[1])
    for _, move in ipairs(self.moves) do
        lu.assertTrue(move.frozen)
        lu.assertNotEquals(move.z, 114.133)
    end
end

function TestFastTravelCommand:test_ground_far_below_counts_as_none()
    self.ground = function()
        return -150.0
    end

    self:Travel()

    local last = self.moves[#self.moves]
    lu.assertEquals(last.z, 0.0)
    lu.assertNil(self.placed[1])
end

function TestFastTravelCommand:test_without_ground_refunds_fare()
    self.ground = function()
        return nil
    end
    self:RunFastTravel("cash", "3")

    self:Travel()
    self:RunFastTravel()

    lu.assertTrue(self:GetRows().Valentine.fields.dynamic_list_item_enabled.value)
end

function TestFastTravelCommand:test_mounted_moves_horse_to_road_along_it()
    self.mount = 50

    self:Travel()

    local arrival = self.moves[#self.moves]
    lu.assertEquals(arrival.entity, 50)
    lu.assertEquals(arrival.x, -170.0)
    lu.assertEquals(arrival.y, 630.0)
    lu.assertEquals(arrival.z, 113.5)
    lu.assertEquals(self.headings[50], 95.0)
    lu.assertFalse(self.frozen[50])
    lu.assertEquals(self.placed[50], "entity")
    lu.assertNil(self.frozen[1])
end

function TestFastTravelCommand:test_mounted_puts_thrown_rider_back_on_horse()
    self.mount = 50
    self.onMount = false

    self:Travel()

    lu.assertEquals(self.remounts, 1)
    lu.assertEquals(self.remountedOnto, 50)
end

function TestFastTravelCommand:test_mounted_rider_still_on_stays()
    self.mount = 50

    self:Travel()

    lu.assertEquals(self.remounts, 0)
end

function TestFastTravelCommand:test_mounted_without_close_road_arrives_at_station()
    self.mount = 50
    self.road = { x = 500.0, y = 900.0, z = 100.0, heading = 10.0 }

    self:Travel()

    local arrival = self.moves[#self.moves]
    lu.assertAlmostEquals(arrival.x, -175.067, 0.001)
    lu.assertNil(self.headings[50])
end

function TestFastTravelCommand:test_mounted_without_road_loaded_arrives_at_station()
    self.mount = 50
    self.road = nil

    self:Travel()

    local arrival = self.moves[#self.moves]
    lu.assertEquals(arrival.entity, 50)
    lu.assertAlmostEquals(arrival.y, 640.543, 0.001)
    lu.assertFalse(self.frozen[50])
end

function TestFastTravelCommand:test_mounted_road_without_ground_falls_back_to_station()
    self.mount = 50
    self.ground = function(x)
        return x ~= -170.0 and 113.5 or nil
    end

    self:Travel()

    local moves = self:MovesOf(50)
    local arrival = moves[#moves]
    lu.assertEquals(#moves, 3)
    lu.assertAlmostEquals(moves[2].z, 114.133 + 15.0, 0.001)
    lu.assertAlmostEquals(arrival.x, -175.067, 0.001)
    lu.assertEquals(arrival.z, 113.5)
end

function TestFastTravelCommand:test_wagon_loads_station_before_moving()
    self:GiveWagon()

    self:Travel()

    lu.assertAlmostEquals(self.loadScene.x, -175.067, 0.001)
    lu.assertEquals(self.loadScene.radius, 50.0)
    lu.assertTrue(self.loadedBeforeMove)
    lu.assertAlmostEquals(self.focus.x, -175.067, 0.001)
    lu.assertTrue(self.loadSceneStopped)
    lu.assertTrue(self.focusCleared)
end

function TestFastTravelCommand:test_wagon_moves_once_to_road_along_it()
    self:GiveWagon()

    self:Travel()

    local moves = self:MovesOf(60)
    lu.assertEquals(#moves, 1)
    lu.assertEquals({ moves[1].x, moves[1].y, moves[1].z }, { -170.0, 630.0, 113.5 })
    lu.assertEquals(moves[1].heading, 95.0)
    lu.assertEquals(self.placed[60], "vehicle")
end

function TestFastTravelCommand:test_wagon_draft_horse_follows_in_harness()
    self:GiveWagon()

    self:Travel()

    lu.assertEquals(#self:MovesOf(70), 0)
    lu.assertEquals(self.placed[70], "entity")
    lu.assertFalse(self.yokeCanBreak[60])
    lu.assertFalse(self.animalsCanDetach[60])
end

function TestFastTravelCommand:test_wagon_and_horse_never_frozen()
    self:GiveWagon()

    self:Travel()

    lu.assertNil(self.frozen[60])
    lu.assertNil(self.frozen[70])
    lu.assertNil(self.frozen[1])
end

function TestFastTravelCommand:test_wagon_and_horse_invincible_through_landing()
    self:GiveWagon()
    local invincibleOnMove
    local move = self.mock.globals.SetEntityCoordsAndHeading
    self.mock.globals.SetEntityCoordsAndHeading = function(entity, ...)
        invincibleOnMove = { self.invincible[60], self.invincible[70] }
        move(entity, ...)
    end

    self:Travel()

    lu.assertEquals(invincibleOnMove, { true, true })
    lu.assertFalse(self.invincible[60])
    lu.assertFalse(self.invincible[70])
end

function TestFastTravelCommand:test_wagon_road_without_ground_lands_at_station()
    self:GiveWagon()
    self.ground = function(x)
        return x ~= -170.0 and 113.5 or nil
    end

    self:Travel()

    local moves = self:MovesOf(60)
    lu.assertEquals(#moves, 1)
    lu.assertAlmostEquals(moves[1].x, -175.067, 0.001)
    lu.assertEquals(moves[1].heading, 30.0)
end

function TestFastTravelCommand:test_wagon_seats_driver_again()
    self:GiveWagon()
    self.inVehicle = false

    self:Travel()

    lu.assertEquals(self.reseats, 1)
    lu.assertEquals(self.reseatedInto, { vehicle = 60, seat = -1 })
    lu.assertEquals(self.remounts, 0)
end

function TestFastTravelCommand:test_wagon_driver_still_seated_stays()
    self:GiveWagon()

    self:Travel()

    lu.assertEquals(self.reseats, 0)
end

function TestFastTravelCommand:test_wagon_without_ground_stays()
    self:GiveWagon()
    self.ground = function()
        return nil
    end

    self:Travel()

    lu.assertEquals(#self.moves, 0)
    lu.assertNil(self.placed[60])
    lu.assertNil(self.invincible[60])
    lu.assertTrue(self.loadSceneStopped)
    lu.assertFalse(self.mock.faded)
end

os.exit(lu.LuaUnit.run())
