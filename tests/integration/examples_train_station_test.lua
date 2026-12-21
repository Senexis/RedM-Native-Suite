-- Integration tests for example-train-station, run against the mock with
-- native-shop: the station the player is at, distances, nearest first, and a
-- ticket that travels

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

TestTrainStation = {}

function TestTrainStation:setUp()
    World = Examples.Start({ "example-train-station" })
    Mock = World.Mock
    self.mock = Mock
    World.Open("train_station")
end

function TestTrainStation:tearDown()
    World.Close("example-train-station")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Gets the station ids in the order the rows show.
---@return string[]
local function order()
    local ids = {}
    local station = World.environments["example-train-station"].NativeShop
    Mock.run("example-train-station", function()
        for index, handle in ipairs(station.GetMenu("store"):GetItems()) do
            ids[index] = handle.id
        end
    end)

    return ids
end

--- Focuses the row of a station.
---@param id string
local function focusStation(id)
    for index, shown in ipairs(order()) do
        if shown == id then
            World.Focus(index - 1)
        end
    end
end

--- Focuses Emerald, then moves the player near it and lets the rows sort.
---@return integer? fare Emerald's fare before the move, in cents.
local function moveTowardEmerald()
    World.Focus(1)
    local fare = World.GetCents()
    World.player.pos = { x = 1000.0, y = 400.0, z = 90.0 }
    Mock.ticks(80)
    return fare
end

function TestTrainStation.test_lists_stations_nearest_first()
    local ids = order()

    lu.assertEquals(Mock.shopApp.size, 15)
    lu.assertEquals(ids[1], "valentine")
    lu.assertEquals(ids[2], "emerald")
end

function TestTrainStation.test_station_player_is_at_shows_no_price()
    World.Focus(0)

    lu.assertFalse(World.IsPriceShown())
    lu.assertEquals(World.GetTooltip(), "~COLOR_RED~You are at this station")
end

function TestTrainStation.test_other_station_shows_distance_and_fare()
    World.Focus(1)

    lu.assertStrMatches(World.GetTooltip(), "[%d,.]+ %a+ away")
    lu.assertTrue(World.GetCents() > 0)
end

function TestTrainStation.test_moving_resorts_rows_and_keeps_focus()
    local fare = moveTowardEmerald()

    lu.assertEquals(order()[1], "emerald")
    lu.assertEquals(Mock.player.rowLabel(Mock.shopApp.focus), "STATION_EMERALD")
    lu.assertNotEquals(World.GetCents(), fare)
end

function TestTrainStation.test_station_left_behind_shows_fare()
    moveTowardEmerald()

    focusStation("valentine")

    lu.assertTrue(World.IsPriceShown())
    lu.assertTrue(World.GetCents() > 0)
end

function TestTrainStation.test_ticket_travels_and_closes_shop()
    moveTowardEmerald()
    focusStation("valentine")
    focusStation("emerald")

    World.Press("select")
    Mock.ticks(120)

    lu.assertEquals(World.player.pos.x, 1519.545)
    local running = Mock.globals.IsUiappRunning()
    lu.assertEvalToTrue(not running or running == 0, "the shop is still open after travel")
end

os.exit(lu.LuaUnit.run())
