-- The fast travel example: every train station as a destination, with the game's
-- own names and descriptions, a fare by distance and the game's regions. The menu
-- only shows them: the example disables the station the player is at and the ones
-- that cost more than the cash it says the player has, takes the fare and moves
-- the player behind a screen fade, as the game's fast travel does, when a
-- destination is picked. Commands change the cash, show a bounty, refuse Saint
-- Denis, wait for a stand-in for the server before moving, and print every menu
-- event. Only the public API is used: NativeFastTravel from
-- @native-fasttravel/client/api.lua and the library's Util, Text, Format and Feed

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Feed <const> = NativeLib.Feed
local Config <const> = ExampleFasttravel.Config

local STATIONS <const> = {
    { id = "annesberg", region = "new_hanover", position = vector3(2934.167, 1273.326, 44.653) },
    { id = "armadillo", region = "new_austin", position = vector3(-3734.225, -2602.259, -12.917) },
    {
        id = "blackwater",
        region = "west_elizabeth",
        position = vector3(-738.595, -1252.058, 44.734),
    },
    { id = "colter", region = "ambarino", position = vector3(-1294.828, 2416.529, 305.952) },
    { id = "emerald", region = "new_hanover", position = vector3(1519.545, 431.535, 90.681) },
    { id = "lagras", region = "lemoyne", position = vector3(2108.463, -584.866, 41.675) },
    { id = "macfarlanes", region = "new_austin", position = vector3(-2490.510, -2438.064, 60.583) },
    {
        id = "manzanita",
        region = "west_elizabeth",
        position = vector3(-1995.512, -1610.602, 118.119),
    },
    { id = "rhodes", region = "lemoyne", position = vector3(1269.275, -1297.568, 76.957) },
    { id = "saint_denis", region = "lemoyne", position = vector3(2695.005, -1446.752, 46.266) },
    {
        id = "strawberry",
        region = "west_elizabeth",
        position = vector3(-1783.893, -430.469, 156.470),
    },
    { id = "tumbleweed", region = "new_austin", position = vector3(-5425.016, -2919.998, 0.940) },
    { id = "valentine", region = "new_hanover", position = vector3(-175.067, 640.543, 114.133) },
    { id = "van_horn", region = "new_hanover", position = vector3(2892.003, 619.931, 57.734) },
    { id = "wapiti", region = "ambarino", position = vector3(486.875, 2209.392, 246.876) },
}

-- The menu events, each printed while "events" is on
local EVENTS <const> = { "open", "close", "focus", "region", "select" }

-- How far above a station the player waits while the ground loads, over its roof
local HOLD_HEIGHT_M <const> = 15.0

-- The draft harness slots a vehicle has
local DRAFT_SLOTS <const> = 6

-- The radius loaded around a station before a vehicle moves there, as the game's
-- fast travel loads it
local LOAD_RADIUS_M <const> = 50.0

-- How long a vehicle and its draft horses settle on the ground before the driver
-- is checked and the screen fades in
local SETTLE_MS <const> = 1000

-- What the commands switch
local cash = Config.cash
local bounty = false
local refuse = false
local manual = false
local printing = false

--- Shows a short notice.
---@param key string The example's text key.
---@param values table? The text's placeholders.
local function notify(key, values)
    Feed.PostHelp(Text.Translate(key, values), 3000)
end

--- Gets the fare to a station from where the player stands.
---@param meters number The distance in meters.
---@return number fare In dollars.
local function getFare(meters)
    return math.max(Config.minimumFare, math.floor(meters / 1000 * Config.farePerKm * 100 + 0.5) / 100)
end

--- Gets every station as a destination, with its fare from where the player stands.
---@return table[] destinations
local function getDestinations()
    local here = GetEntityCoords(PlayerPedId())
    local destinations = {}
    for _, station in ipairs(STATIONS) do
        local key = station.id:upper()
        local distance = #(here - station.position)
        local fare = getFare(distance)
        local disabled = nil
        if distance < Config.hereDistanceM then
            disabled = Text.Translate("here")
        elseif fare > cash then
            disabled = NativeFastTravel.GetGameText("NFT_CANT_AFFORD_SHORT")
        end

        destinations[#destinations + 1] = {
            id = station.id,
            label = NativeFastTravel.GetGameText("STATION_" .. key),
            description = NativeFastTravel.GetGameText("NFT_" .. key .. "_DESC"),
            price = fare,
            region = station.region,
            position = station.position,
            disabled = disabled,
            data = { fare = fare },
        }
    end

    return destinations
end

-- Whether a trip is under way: the menu doesn't open during one
local traveling = false

--- Opens the menu, from a thread.
local function open()
    if traveling then return end

    local ok, reason = NativeFastTravel.Open({
        destinations = getDestinations(),
        bounty = bounty and Text.Translate("bounty", { amount = Format.Money(25) }) or nil,
    })

    if not ok then
        notify("failed", { reason = reason })
    end
end

--- Gets what moves: the player, or the horse or vehicle they are on when
--- Config.withMount is on.
---@param ped integer The player's ped.
---@return integer entity
local function getMover(ped)
    if not Config.withMount then return ped end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle ~= 0 and DoesEntityExist(vehicle) then return vehicle end

    local mount = GetMount(ped)
    if mount ~= 0 and DoesEntityExist(mount) then return mount end
    return ped
end

--- Gets the horses in a vehicle's draft harness.
---@param vehicle integer
---@return integer[] horses
local function getDraftHorses(vehicle)
    local horses = {}
    for slot = 0, DRAFT_SLOTS - 1 do
        local horse = GetPedInDraftHarness(vehicle, slot)
        if horse ~= 0 and DoesEntityExist(horse) then
            horses[#horses + 1] = horse
        end
    end

    return horses
end

--- Waits frozen above a position until the ground there loads; fading in sooner
--- shows the player falling through it.
---@param entity integer
---@param position vector3
local function holdAbove(entity, position)
    RequestCollisionAtCoord(position.x, position.y, position.z)
    SetEntityCoords(entity, position.x, position.y, position.z + HOLD_HEIGHT_M, false, false, false, false)
    Util.WaitFor(function()
        return Util.IsTrue(HasCollisionLoadedAroundEntity(entity))
    end, Config.groundWaitMs)
end

--- Gets where a horse or vehicle arrives near a station: the closest road node and
--- its heading, as a station's position is on its platform or under its roof.
---@param position vector3 The station's position.
---@return vector3? node Nil when no road is within Config.roadDistanceM.
---@return number heading
local function findRoad(position)
    local node, heading
    Util.WaitFor(function()
        local found, nodePosition, nodeHeading = GetClosestVehicleNodeWithHeading(position.x, position.y, position.z, 1, 3.0, 0)
        if Util.IsTrue(found) then
            node = nodePosition
            heading = nodeHeading
        end
        return node ~= nil
    end, Config.roadWaitMs)

    if not node or #(node - position) > Config.roadDistanceM then return nil, 0.0 end
    return node, heading
end

--- Gets the ground within Config.groundRangeM of a position's height, probed from
--- just above it first so a roof over it isn't taken for the ground.
---@param position vector3
---@return vector3? ground Nil when there is none in range.
local function findGround(position)
    for _, above in ipairs({ 1.0, Config.groundRangeM }) do
        local found, groundZ = GetGroundZFor_3dCoord(position.x, position.y, position.z + above, false)
        if Util.IsTrue(found) and math.abs(groundZ - position.z) <= Config.groundRangeM then
            return vector3(position.x, position.y, groundZ)
        end
    end

    return nil
end

--- Moves the player, on foot or on a horse, to a station: frozen above it while the
--- ground loads, then onto the ground at the closest road for a horse, else at the
--- station.
---@param ped integer The player's ped.
---@param entity integer The player's ped, or the horse they ride.
---@param position vector3 The station's position.
---@return boolean arrived False when no ground was found: the player is back where
--- they were.
local function travelOnPed(ped, entity, position)
    local mounted = entity ~= ped
    local origin = GetEntityCoords(entity)
    local originHeading = GetEntityHeading(entity)
    FreezeEntityPosition(entity, true)
    holdAbove(entity, position)

    local candidates = {}
    if mounted then
        local node, nodeHeading = findRoad(position)
        if node then
            candidates[1] = { position = node, heading = nodeHeading }
        end
    end
    candidates[#candidates + 1] = { position = position }

    local arrival, heading
    for index, candidate in ipairs(candidates) do
        if index > 1 then
            holdAbove(entity, candidate.position)
        end

        arrival = findGround(candidate.position)
        if arrival then
            heading = candidate.heading
            break
        end
    end

    -- Without ground in range the player goes back rather than falling
    if arrival then
        SetEntityCoords(entity, arrival.x, arrival.y, arrival.z, false, false, false, false)
        if heading then
            SetEntityHeading(entity, heading)
        end
        PlaceEntityOnGroundProperly(entity, true)
    else
        RequestCollisionAtCoord(origin.x, origin.y, origin.z)
        SetEntityCoords(entity, origin.x, origin.y, origin.z, false, false, false, false)
        SetEntityHeading(entity, originHeading)
        Util.WaitFor(function()
            return Util.IsTrue(HasCollisionLoadedAroundEntity(entity))
        end, Config.groundWaitMs)
    end
    FreezeEntityPosition(entity, false)

    if mounted and not Util.IsTrue(IsPedOnMount(ped)) then
        SetPedOntoMount(ped, entity, -1, true)
    end

    return arrival ~= nil
end

--- Moves the player's vehicle to the road closest to a station, else to the
--- station, as the game moves the player's wagon: one move of the vehicle, its
--- draft horses following in their harness, made only once the ground there has
--- loaded.
---@param ped integer The player's ped.
---@param vehicle integer
---@param position vector3 The station's position.
---@return boolean arrived False when no ground was found: nothing moved.
local function travelOnVehicle(ped, vehicle, position)
    SetFocusPosAndVel(position.x, position.y, position.z, 0.0, 0.0, 0.0)
    LoadSceneStartSphere(position.x, position.y, position.z, LOAD_RADIUS_M, 0)
    RequestCollisionAtCoord(position.x, position.y, position.z)
    Util.WaitFor(function()
        return Util.IsTrue(IsLoadSceneLoaded())
    end, Config.groundWaitMs)

    local arrival, heading
    local node, nodeHeading = findRoad(position)
    if node then
        arrival = findGround(node)
        heading = nodeHeading
    end
    if not arrival then
        arrival = findGround(position)
        heading = GetEntityHeading(vehicle)
    end

    if arrival then
        -- The harness holds through the move and the landing
        local horses = getDraftHorses(vehicle)
        SetDraftVehicleYokeCanBreak(vehicle, false)
        SetDraftVehicleAnimalsCanDetach(vehicle, false)
        SetEntityInvincible(vehicle, true)
        for _, horse in ipairs(horses) do
            SetEntityInvincible(horse, true)
        end

        SetEntityCoordsAndHeading(vehicle, arrival.x, arrival.y, arrival.z, heading, true, false, true)
        SetVehicleOnGroundProperly(vehicle, false)
        for _, horse in ipairs(horses) do
            PlaceEntityOnGroundProperly(horse, false)
        end

        Wait(SETTLE_MS)
        SetEntityInvincible(vehicle, false)
        for _, horse in ipairs(horses) do
            SetEntityInvincible(horse, false)
        end
        if not Util.IsTrue(IsPedInVehicle(ped, vehicle, false)) then
            SetPedIntoVehicle(ped, vehicle, -1)
        end
    end

    LoadSceneStop()
    ClearFocus()
    return arrival ~= nil
end

--- Moves the player to a station behind a screen fade, as the game's fast travel
--- does. One trip runs at a time; call it from a thread.
---@param position vector3 The station's position.
---@return boolean arrived False when no ground was found: the player is where they
--- were.
local function travelTo(position)
    if traveling then return false end

    traveling = true
    DoScreenFadeOut(Config.fadeMs)
    Util.WaitFor(function()
        return Util.IsTrue(IsScreenFadedOut())
    end, Config.fadeMs + 1000)

    local ped = PlayerPedId()
    local entity = getMover(ped)
    local arrived
    if entity ~= ped and GetMount(ped) ~= entity then
        arrived = travelOnVehicle(ped, entity, position)
    else
        arrived = travelOnPed(ped, entity, position)
    end

    DoScreenFadeIn(Config.fadeMs)
    traveling = false
    return arrived
end

-- Saint Denis is refused while "refuse" is on, with the reason in the menu's
-- footer
NativeFastTravel.AddEventHandler("select", function(event)
    if refuse and event.destination == "saint_denis" then
        event:Cancel(Text.Translate("closed"))
    end
end, { phase = "before" })

-- Picking a destination closes the menu; the example takes the fare and moves the
-- player, after a stand-in for the server with "manual" on
NativeFastTravel.AddEventHandler("select", function(event)
    cash = cash - event.price
    if manual then
        Wait(Config.serverDelayMs)
    end

    for _, station in ipairs(STATIONS) do
        if station.id == event.destination and not travelTo(station.position) then
            cash = cash + event.price
            notify("noGround")
            return
        end
    end

    notify("paid", { fare = Format.Money(event.price) })
end)

-- Every event, printed while "events" is on, with every resource's menus
for _, name in ipairs(EVENTS) do
    NativeFastTravel.AddEventHandler(name, function(event)
        if printing then
            print(("[ExampleFasttravel] %s %s"):format(name, json.encode(event)))
        end
    end, { allResources = true })
end

-- What each command does
local COMMANDS <const> = {
    cash = function(value)
        cash = tonumber(value) or Config.cash
        notify("cash", { amount = Format.Money(cash) })
    end,
    bounty = function()
        bounty = not bounty
        notify(bounty and "bountyOn" or "bountyOff")
    end,
    refuse = function()
        refuse = not refuse
        notify(refuse and "refuseOn" or "refuseOff")
    end,
    manual = function()
        manual = not manual
        notify(manual and "manualOn" or "manualOff")
    end,
    events = function()
        printing = not printing
        notify(printing and "events" or "eventsOff")
    end,
}

RegisterCommand(Config.command, function(_, arguments)
    if not arguments[1] then
        CreateThread(open)
        return
    end

    local command = COMMANDS[arguments[1]]
    if command then
        command(arguments[2])
    else
        notify("help")
    end
end, false)
