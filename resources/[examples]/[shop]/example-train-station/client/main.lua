-- A train station ticket office: every station on region tabs, with the game's own
-- names and descriptions, nearest first. The fare shows on each row and the
-- distance in its tooltip; refreshEvery builds the rows again every second while
-- the menu shows, so the distance, the fare and the order follow the player (walk
-- around with the shop open to see it). Select buys a ticket and travels there.
-- /train_station opens it, with walking on (the command is in config.lua)

local Config <const> = ExampleTrainStation.Config

local STATIONS <const> = {
    { id = "annesberg", region = "new_hanover", position = { 2934.167, 1273.326, 44.653 } },
    { id = "armadillo", region = "new_austin", position = { -3734.225, -2602.259, -12.917 } },
    { id = "blackwater", region = "west_elizabeth", position = { -738.595, -1252.058, 44.734 } },
    { id = "colter", region = "ambarino", position = { -1294.828, 2416.529, 305.952 } },
    { id = "emerald", region = "new_hanover", position = { 1519.545, 431.535, 90.681 } },
    { id = "lagras", region = "lemoyne", position = { 2108.463, -584.866, 41.675 } },
    { id = "macfarlanes", region = "new_austin", position = { -2490.510, -2438.064, 60.583 } },
    { id = "manzanita", region = "west_elizabeth", position = { -1995.512, -1610.602, 118.119 } },
    { id = "rhodes", region = "lemoyne", position = { 1269.275, -1297.568, 76.957 } },
    { id = "saint_denis", region = "lemoyne", position = { 2695.005, -1446.752, 46.266 } },
    { id = "strawberry", region = "west_elizabeth", position = { -1783.893, -430.469, 156.470 } },
    { id = "tumbleweed", region = "new_austin", position = { -5425.016, -2919.998, 0.940 } },
    { id = "valentine", region = "new_hanover", position = { -175.067, 640.543, 114.133 } },
    { id = "van_horn", region = "new_hanover", position = { 2892.003, 619.931, 57.734 } },
    { id = "wapiti", region = "ambarino", position = { 486.875, 2209.392, 246.876 } },
}

--- Gets the player's distance to a station.
---@param station table An entry of STATIONS.
---@return number distance The distance in meters.
local function getDistanceTo(station)
    return #(GetEntityCoords(PlayerPedId()) - vector3(table.unpack(station.position)))
end

--- Gets the fare for a distance: Config.farePerKm a kilometer, at least
--- Config.minimumFare.
---@param meters number The distance in meters.
---@return integer fare The fare in dollars.
local function getFare(meters)
    return math.max(Config.minimumFare, math.floor(meters / 1000 * Config.farePerKm + 0.5))
end

--- Gets the parts of a row that follow the player. Also keeps the distance on the
--- station, for the order.
---@param station table An entry of STATIONS.
---@return table state The row's changing fields.
local function getRowState(station)
    local distance = getDistanceTo(station)
    station.distance = distance
    if distance < Config.hereDistance then
        -- Leave out the fare, which hides the price footer
        return { enabled = false, reason = "You are at this station" }
    end

    return {
        price = { cash = getFare(distance), label = "Fare" },
        tooltip = NativeShop.GetText("station.away", {
            distance = NativeShop.FormatDistance(distance),
        }),
    }
end

--- Gets the stations nearest first, by the distances getRowState last kept.
---@return table[] stations The entries of STATIONS, sorted.
local function getStationsByDistance()
    local order = {}
    for index, station in ipairs(STATIONS) do
        order[index] = station
    end

    table.sort(order, function(nearer, farther)
        return nearer.distance < farther.distance
    end)

    return order
end

--- Closes the shop and moves the player to a station behind a screen fade.
---@param station table An entry of STATIONS.
local function travelTo(station)
    NativeShop.Close()

    local ped = PlayerPedId()
    DoScreenFadeOut(Config.fadeMs)
    NativeShop.WaitFor(function()
        local faded = IsScreenFadedOut()
        return faded == true or faded == 1
    end, 3000)

    -- Move the player, then wait for the ground to load
    -- Fading in sooner shows the player falling through it
    SetEntityCoords(ped, station.position[1], station.position[2], station.position[3], false, false, false, false)
    NativeShop.WaitFor(function()
        local loaded = HasCollisionLoadedAroundEntity(ped)
        return loaded == true or loaded == 1
    end, 5000)

    DoScreenFadeIn(Config.fadeMs)
end

--- Gets every station's row, nearest first.
---@return table[] items The rows for the menu.
local function getStationItems()
    local items = {}
    for _, station in ipairs(STATIONS) do
        local key = station.id:upper()
        local row = getRowState(station)
        row.id = station.id
        row.tabs = { station.region }
        -- Use the game's own texts, by their label keys
        row.label = NativeShop.GetGameText("STATION_" .. key)
        row.description = NativeShop.GetGameText("NFT_" .. key .. "_DESC")
        row.prompts = { select = "Travel" }
        row.onSelect = function()
            travelTo(station)
        end
        station.row = row
    end

    for index, station in ipairs(getStationsByDistance()) do
        items[index] = station.row
    end

    return items
end

local store = NativeShop.CreateMenu({
    id = "store",
    title = "TRAIN STATION",
    scene = "description",
    tabs = {
        { id = "all", label = "All", all = true },
        { id = "ambarino", label = "Ambarino" },
        { id = "new_hanover", label = "New Hanover" },
        { id = "lemoyne", label = "Lemoyne" },
        { id = "west_elizabeth", label = "West Elizabeth" },
        { id = "new_austin", label = "New Austin" },
    },
    -- The rows are made fresh, nearest first, each time the menu is entered and every
    -- second while it shows; the focus stays on its station as rows move
    items = getStationItems,
    refreshEvery = 1000,
})

NativeShop.RegisterCommand(Config.command, {
    help = "Opens the train station's ticket office",
    run = function()
        store:Open({ allowWalking = true, orbitCamera = true })
    end,
})
