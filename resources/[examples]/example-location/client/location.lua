-- The location bar, as Red Dead Online's scripts run it. The name is the first
-- of: a forced name, a landmark, the region (a town only in its built-up part),
-- the fishing water, the district and the state. The line under it is the kind
-- of water while fishing, a law warning (shown once, then the time) or the time
-- and temperature. The bar shows on HUD reveal, on arriving in a town, and on
-- entering another state while wanted or a restricted district. native-location
-- only shows the bar; this file sets its keys. The server sets the law with the
-- setters below

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Config <const> = ExampleLocation.Config
local Places <const> = ExampleLocation.Places
local Volumes <const> = ExampleLocation.Volumes

---@class ExampleLocation
---@field region string? The region the player was last found in.
---@field district table? The district the player was last found in.
---@field arrived table<string, boolean> Towns that showed the bar on arrival.
---@field warned boolean Whether the bar showed a law warning last.
---@field nameOverride string? The name a script forced over the place's.
---@field law table bountyDollars, and the dead-or-alive and restricted places.
ExampleLocation.region = nil
ExampleLocation.district = nil
ExampleLocation.arrived = {}
ExampleLocation.warned = false
ExampleLocation.nameOverride = nil
ExampleLocation.law = {
    bountyDollars = 0,
    deadOrAlive = {},
    restricted = {},
}

-- The HUD's visibility slot of the location bar (HUD_VISIBILITY_SLOT_FEED_
-- LOCATION), and its states: revealed by the player, and hidden again
local LOCATION_SLOT <const> = 6
local SLOT_REVEALED <const> = 1
local SLOT_HIDDEN <const> = 2

-- The wanted level whose bounty threshold makes a state warn on the way in
local WANTED_LEVEL <const> = 1

--- Gets the player's position.
---@return vector3
local function getPlayerCoords()
    return GetEntityCoords(PlayerPedId())
end

--- Checks whether the bar may show: the screen isn't faded, the pause menu
--- isn't open and the player is alive.
---@return boolean
local function canShow()
    if Util.IsTrue(IsScreenFadedOut()) or Util.IsTrue(IsPauseMenuActive()) then return false end
    return not Util.IsTrue(IsPedDeadOrDying(PlayerPedId(), true))
end

--- Checks whether the screen is faded out or fades in or out, as after a
--- teleport. The town scripts don't show the bar then, and don't count it shown.
---@return boolean
local function isFading()
    return Util.IsTrue(IsScreenFadedOut()) or Util.IsTrue(IsScreenFadingIn()) or Util.IsTrue(IsScreenFadingOut())
end

--- Checks whether the player fishes: they hold a fishing rod.
---@return boolean
local function isFishing()
    local _, weapon = GetCurrentPedWeapon(PlayerPedId(), true, 0, false)
    return weapon == `WEAPON_FISHINGROD`
end

-- ===================================================================
-- Places
-- ===================================================================

--- Finds the region the player is in: the one they were last found in while they
--- stay in it, otherwise the last region in the game's order that holds them.
---@param coords vector3
---@return string? id
function ExampleLocation.FindRegion(coords)
    local current = ExampleLocation.region
    if current and Volumes.IsIn(current, "area", coords) then return current end

    ExampleLocation.region = nil
    for index = #Places.REGION_ORDER, 1, -1 do
        local id = Places.REGION_ORDER[index]
        if Volumes.IsIn(id, "area", coords) then
            ExampleLocation.region = id
            return id
        end
    end

    return nil
end

--- Finds the district a point lies in.
---@param coords vector3
---@return table? district { id, location, state }.
function ExampleLocation.FindDistrict(coords)
    return Places.DISTRICTS[GetMapZoneAtCoords(coords.x, coords.y, coords.z, 10)]
end

--- Finds the stretch of water a point lies in.
---@param coords vector3
---@return table? water { location, byDistrict?, kind? }.
function ExampleLocation.FindWater(coords)
    local zone = Citizen.InvokeNative(0x5BA7A68A346A5A91, coords.x, coords.y, coords.z, Citizen.ResultAsInteger()) -- _GET_WATER_MAP_ZONE_AT_COORDS
    return Places.WATERS[zone]
end

--- Gets the state of the location bar's HUD visibility slot: 1 while the player
--- reveals the HUD, 2 once it hides again.
---@return integer state
function ExampleLocation.GetSlotState()
    return Citizen.InvokeNative(0x7EC0D68233E391AC, LOCATION_SLOT, Citizen.ResultAsInteger()) -- _GET_HUD_VISIBILITY_SLOT_STATE
end

--- Finds the first landmark a point lies at: its ellipse on the map holds it.
---@param coords vector3
---@return table? landmark { location?, center, radii, headingDeg }.
function ExampleLocation.FindLandmark(coords)
    for _, landmark in ipairs(Places.LANDMARKS) do
        local offset = coords - landmark.center
        local heading = math.rad(landmark.headingDeg)
        local along = offset.x * math.cos(heading) + offset.y * math.sin(heading)
        local across = offset.x * math.sin(heading) - offset.y * math.cos(heading)
        if (along * along) / (landmark.radii.x * landmark.radii.x) + (across * across) / (landmark.radii.y * landmark.radii.y) <= 1.0 then
            return landmark
        end
    end
end

--- Gets the name of a region, unless it has none yet.
---@param id string?
---@return string? location
local function getRegionName(id)
    if not id then return nil end
    if Places.EPILOGUE_REGIONS[id] and not Config.showEpilogueNames then return nil end
    return Places.REGION_NAMES[id]
end

--- Picks the place's name, as the game does: a forced name, a landmark, the
--- region, the water (first while fishing), the district, then the state.
---@param where table { coords?, landmarks?, region?, district?, water?, fishing?,
--- state? }.
---@return string? location
---@return boolean named Whether the water named the place.
local function getName(where)
    local location = ExampleLocation.nameOverride
    if not location and where.landmarks then
        local landmark = ExampleLocation.FindLandmark(where.coords)
        location = landmark and landmark.location
    end

    location = location or getRegionName(where.region)

    local named = false
    local water = where.water
    if water and (not location or where.fishing) then
        local district = where.district
        location = district and water.byDistrict and water.byDistrict[district.id] or water.location
        named = true
    end

    location = location or (where.district and where.district.location)
    return location or where.state, named
end

-- ===================================================================
-- The Line Under the Name
-- ===================================================================

--- Checks whether the player is wanted dead or alive in a district or its state.
---@param district table?
---@param state string?
---@return boolean
local function isDeadOrAlive(district, state)
    local places = ExampleLocation.law.deadOrAlive
    if district and places[district.id] then return true end
    return state ~= nil and places[state] == true
end

--- Gets the time and temperature line, in the player's clock and units.
---@param coords vector3
---@return string text
local function getTimeLine(coords)
    return Text.Translate("time", {
        time = Format.Time(GetClockHours(), GetClockMinutes()),
        temperature = Format.Temperature(GetTemperatureAtCoords(coords.x, coords.y, coords.z)),
    })
end

--- Gets the line under the name, as the game does: the kind of water while the
--- water names the place for fishing, a law warning when the last bar showed none,
--- or the time and temperature. Remembers whether it warned.
---@param where table The place, as getName takes it.
---@param named boolean Whether the water named the place.
---@return string text
local function getLine(where, named)
    if named and where.fishing then
        local kind = where.water.kind
        return kind and Text.Translate("water." .. kind) or ""
    end

    local law = ExampleLocation.law
    local state = where.state or (where.district and where.district.state)
    if not ExampleLocation.warned then
        local warning
        if isDeadOrAlive(where.district, state) then
            warning = Text.Translate("law.deadOrAlive")
        elseif where.region and law.restricted[where.region] then
            warning = Text.Translate("law.restricted")
        elseif state and law.bountyDollars > 0 then
            warning = Text.Translate("law.bounty", { amount = Format.Money(law.bountyDollars) })
        end

        if warning then
            ExampleLocation.warned = true
            return warning
        end
    end

    ExampleLocation.warned = false
    return getTimeLine(where.coords or getPlayerCoords())
end

-- ===================================================================
-- Showing the Bar
-- ===================================================================

--- Shows the bar for a place, as the game does. Nothing shows while the screen
--- is faded, the pause menu is open or the player is dead, nor when nothing but
--- the fishing water could name it.
---@param where table { coords?, landmarks?, region?, district?, water?, fishing?,
--- state? }.
---@return boolean shown
function ExampleLocation.Show(where)
    if not canShow() then return false end

    local location, named = getName(where)
    if not location then
        if where.fishing then return false end
        location = Places.FALLBACK_LOCATION
    end

    local bar = NativeLocation.GetBar()
    bar:Update({
        location = location,
        text = getLine(where, named),
        durationMs = Config.durationMs,
    })
    return bar:Show()
end

--- Shows the bar for where the player stands, as revealing the HUD does: a town
--- or settlement names the place only in its built-up part.
---@return boolean shown
function ExampleLocation.ShowHere()
    local coords = getPlayerCoords()
    local region = ExampleLocation.FindRegion(coords)
    local definition = region and ExampleLocation.Regions[region]
    if definition and Places.TOWN_TYPES[definition.type] and region ~= Places.WHOLE_TOWN_REGION then
        if not Volumes.IsIn(region, "town", coords) then
            region = nil
        end
    end

    return ExampleLocation.Show({
        coords = coords,
        landmarks = true,
        region = region,
        district = ExampleLocation.FindDistrict(coords),
        water = ExampleLocation.FindWater(coords),
        fishing = isFishing(),
    })
end

--- Shows or hides the bar as the player reveals the HUD, and shows it again after
--- a warning, as the game checks each frame.
local function updateReveal()
    local bar = NativeLocation.GetBar()
    if ExampleLocation.warned and not bar:IsShowing() then
        ExampleLocation.ShowHere()
    end

    if not Config.showOnReveal then return end

    local state = ExampleLocation.GetSlotState()
    if state == SLOT_REVEALED and not bar:IsShowing() then
        ExampleLocation.ShowHere()
    elseif state == SLOT_HIDDEN and bar:IsShowing() then
        bar:Hide()
    end
end

--- Shows the bar on the way into a town or settlement, once until the player
--- leaves it, as each town's script does.
---@param coords vector3
local function checkArrival(coords)
    for id in pairs(ExampleLocation.arrived) do
        if not Volumes.IsIn(id, "area", coords) then
            ExampleLocation.arrived[id] = nil
        end
    end

    local region = ExampleLocation.FindRegion(coords)
    if not Config.showOnArrival or not region or ExampleLocation.arrived[region] then return end

    local definition = ExampleLocation.Regions[region]
    if not Places.TOWN_TYPES[definition.type] or Places.NO_ARRIVAL_REGIONS[region] then return end
    if isFading() or not Volumes.IsIn(region, "town", coords) then return end

    ExampleLocation.arrived[region] = true
    ExampleLocation.Show({
        coords = coords,
        region = region,
        district = ExampleLocation.FindDistrict(coords),
    })
end

--- Warns on the way into another state while the bounty makes the player wanted
--- there, or into a restricted district, as the game's district script does.
---@param coords vector3
local function checkDistrict(coords)
    local previous = ExampleLocation.district
    local district = ExampleLocation.FindDistrict(coords)
    if not district or district == previous then return end

    ExampleLocation.district = district
    if not previous or not Config.showOnDistrictChange then return end

    local restricted = ExampleLocation.law.restricted[district.id]
    if district.state == previous.state and not restricted then return end

    if ExampleLocation.law.bountyDollars * 100 >= GetWantedLevelThreshold(WANTED_LEVEL) then
        ExampleLocation.Show({ coords = coords, state = district.state })
    elseif restricted then
        ExampleLocation.Show({ coords = coords, district = district })
    end
end

-- ===================================================================
-- The Law
-- ===================================================================

--- Sets the player's bounty, which the line under the name warns of. 0 clears it.
---@param dollars number
function ExampleLocation.SetBounty(dollars)
    ExampleLocation.law.bountyDollars = math.max(0, tonumber(dollars) or 0)
end

--- Sets whether the player is wanted dead or alive in a place.
---@param place string A district's map zone ("HEARTLANDS") or a state's name
--- ("STATE_NEW_HANOVER").
---@param enabled boolean
function ExampleLocation.SetDeadOrAlive(place, enabled)
    ExampleLocation.law.deadOrAlive[place] = enabled or nil
end

--- Sets whether a place is restricted.
---@param place string A region's id ("REGION_BLU_SISIKA") or a district's map zone
--- ("GUARMAD").
---@param enabled boolean
function ExampleLocation.SetRestricted(place, enabled)
    ExampleLocation.law.restricted[place] = enabled or nil
end

--- Forces a name instead of the place's, as the game's scripts do during some
--- missions. Nil gives the place its own name back.
---@param location string? A texture in feed_location, such as "TOWN_VALENTINE".
function ExampleLocation.SetNameOverride(location)
    ExampleLocation.nameOverride = location
end

-- ===================================================================
-- Start
-- ===================================================================

--- Runs the bar: the reveal each frame, arriving and changing districts a few
--- times a second.
function ExampleLocation.Run()
    Volumes.Create()

    local nextCheckAt = 0
    while true do
        updateReveal()

        local now = GetSystemTime()
        if now >= nextCheckAt then
            nextCheckAt = now + Config.checkIntervalMs
            local coords = getPlayerCoords()
            checkArrival(coords)
            checkDistrict(coords)
        end

        Wait(0)
    end
end
