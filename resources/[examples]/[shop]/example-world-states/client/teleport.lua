-- Teleports the player, with their horse or vehicle, to a world state's
-- location: behind a screen fade, onto the ground there, facing the changes

local Effects <const> = ExampleWorldStates.Effects
local Config <const> = ExampleWorldStates.Config

---@class Teleport
local Teleport = {}
ExampleWorldStates.Teleport = Teleport

-- How far above the location the first ground search starts, in meters: a
-- location on a floor (a door, an interior set) lands on that floor, not on
-- the roof above it
local GROUND_SEARCH_NEAR_M <const> = 1.5

-- How far above the location the next ground search starts, in meters, for a
-- location under the ground; ground found this way counts only when it is no
-- higher above the location than GROUND_ABOVE_MAX_M, so it isn't a roof
local GROUND_SEARCH_ABOVE_M <const> = 25.0
local GROUND_ABOVE_MAX_M <const> = 4.0

-- Where the last ground search starts, in meters, when no other finds ground
local GROUND_SEARCH_TOP_M <const> = 1000.0

-- How far outside a guard zone's volumes a teleport to it lands, in meters, so
-- the player walks in
local GUARD_ZONE_MARGIN_M <const> = 10.0

--- Gets what moves when the player teleports: their vehicle or horse, or the
--- player.
---@return integer entity
local function getCarrier()
    local ped = PlayerPedId()
    if Effects.IsTrue(IsPedOnMount(ped)) then return GetMount(ped) end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle ~= 0 then return vehicle end

    return ped
end

--- Finds the ground under a point, searching down from a height.
---@param x number The point's x.
---@param y number The point's y.
---@param top number The height the search starts at.
---@return number? groundZ Nil when it finds none.
local function findGround(x, y, top)
    local found, height = GetGroundZAndNormalFor_3dCoord(x, y, top)
    if Effects.IsTrue(found) then return height end
end

--- Gets the height of the ground at a point, once the area's collision has
--- loaded around the entity held there. Tries the floor at the point, then
--- ground a little above it, then anything such as a roof once the wait ends.
---@param entity integer The entity held at the point.
---@param x number The point's x.
---@param y number The point's y.
---@param z number The point's height.
---@param anyHeight boolean? Whether the point's height isn't known.
---@return number? groundZ Nil when it finds none in time.
local function getGroundZ(entity, x, y, z, anyHeight)
    local interior = not anyHeight and tonumber(GetInteriorAtCoords(x, y, z)) or 0
    if interior ~= 0 then
        PinInteriorInMemory(interior)
    end

    local groundZ = nil
    -- A search before the collision loads finds nothing or ground under the
    -- surface. In an interior only its floor counts, as the roof above loads
    -- first and is near enough to pass for ground a little above
    local fallback = interior ~= 0 and z or nil
    NativeShop.WaitFor(function()
        RequestCollisionAtCoord(x, y, z)
        if interior ~= 0 and not Effects.IsTrue(IsInteriorReady(interior)) then return false end
        if not Effects.IsTrue(HasCollisionLoadedAroundEntity(entity)) then return false end

        if anyHeight then
            groundZ = findGround(x, y, GROUND_SEARCH_TOP_M)
            return groundZ ~= nil
        end

        groundZ = findGround(x, y, z + GROUND_SEARCH_NEAR_M)
        if groundZ or interior ~= 0 then return groundZ ~= nil end

        local above = findGround(x, y, z + GROUND_SEARCH_ABOVE_M)
        if above and above <= z + GROUND_ABOVE_MAX_M then
            groundZ = above
            return true
        end

        fallback = above or findGround(x, y, GROUND_SEARCH_TOP_M) or fallback
        return false
    end, Config.teleportWaitMs)

    -- The collision never said it loaded: take whatever ground there is now
    if not groundZ and not fallback then
        fallback = findGround(x, y, GROUND_SEARCH_TOP_M)
    end

    if interior ~= 0 then
        UnpinInterior(interior)
    end
    return groundZ or fallback
end

--- Gets the heading that faces from one point to another.
---@param from table The point to face from.
---@param to table The point to face.
---@return number heading In degrees.
local function getHeadingTo(from, to)
    return math.deg(math.atan(-(to.x - from.x), to.y - from.y)) % 360.0
end

--- Gets every shape of the volumes an entry's guard zone has, as its on side
--- makes them.
---@param entry table The entry.
---@return table[] parts Empty when the entry makes no guard zone.
local function getGuardZoneParts(entry)
    local effects = entry.on or {}
    local parts = {}
    if not effects.guardZones or not effects.volumes then return parts end

    for _, volume in pairs(effects.volumes) do
        for _, part in ipairs(volume.parts or { volume }) do
            if part.coords and part.scale and part.rotation then
                parts[#parts + 1] = part
            end
        end
    end

    return parts
end

--- Checks whether a point is in any of a guard zone's shapes.
---@param parts table[] The shapes, see getGuardZoneParts.
---@param point table { x, y, z }
---@return boolean
local function isInParts(parts, point)
    for _, part in ipairs(parts) do
        if Effects.IsInsideShape(part, point) then return true end
    end

    return false
end

--- Gets the spot just outside a guard zone's volumes, on the side of the
--- entry's location, and the heading that faces the zone. Its height is a guess.
---@param entry table The entry.
---@param parts table[] The zone's shapes, see getGuardZoneParts.
---@return table location
---@return number heading
local function getGuardZoneSpot(entry, parts)
    -- The middle of every part of the zone's volumes
    local middleX = 0.0
    local middleY = 0.0
    for _, part in ipairs(parts) do
        middleX = middleX + part.coords.x / #parts
        middleY = middleY + part.coords.y / #parts
    end

    -- Go out from the middle toward the location, past the farthest part
    local location = entry.location
    local directionX = location.x - middleX
    local directionY = location.y - middleY
    local length = math.sqrt(directionX * directionX + directionY * directionY)
    if length < 1.0 then
        directionX = 0.0
        directionY = -1.0
        length = 1.0
    end

    directionX = directionX / length
    directionY = directionY / length
    local reach = 0.0
    for _, part in ipairs(parts) do
        local along = (part.coords.x - middleX) * directionX + (part.coords.y - middleY) * directionY
        reach = math.max(reach, along + math.max(part.scale.x, part.scale.y) / 2)
    end

    local distance = reach + GUARD_ZONE_MARGIN_M
    local spot = vector3(middleX + directionX * distance, middleY + directionY * distance, location.z)
    return spot, getHeadingTo(spot, { x = middleX, y = middleY })
end

--- Moves the player to a location, facing a heading.
---@param location table The location, a vector3.
---@param heading number? The heading in degrees, 0 when left out.
---@param anyHeight boolean? Whether the location's height is only a guess:
--- it lands on the highest ground there.
function Teleport.To(location, heading, anyHeight)
    -- Natives take floats; a whole number would arrive as an integer
    local x = location.x + 0.0
    local y = location.y + 0.0
    local z = location.z + 0.0
    local entity = getCarrier()

    DoScreenFadeOut(Config.teleportFadeMs)
    NativeShop.WaitFor(function()
        return Effects.IsTrue(IsScreenFadedOut())
    end, Config.teleportFadeMs + 1000)

    -- Hold the entity there until its ground has loaded, then put it on it
    FreezeEntityPosition(entity, true)
    SetEntityCoords(entity, x, y, z, false, false, false, false)
    local groundZ = getGroundZ(entity, x, y, z, anyHeight)
    SetEntityCoords(entity, x, y, groundZ or z, false, false, false, false)
    SetEntityHeading(entity, (heading or 0) + 0.0)
    FreezeEntityPosition(entity, false)

    -- Put the camera behind the player, so it faces the heading too
    SetGameplayCamRelativeHeading(0.0, 1.0)
    SetGameplayCamRelativePitch(0.0, 1.0)

    DoScreenFadeIn(Config.teleportFadeMs)
end

--- Moves the player to a world state's location. A guard zone whose location
--- is inside its volumes, such as the Annesburg mine's, lands outside facing it.
---@param entry table The entry.
function Teleport.ToEntry(entry)
    local parts = getGuardZoneParts(entry)
    if #parts > 0 and isInParts(parts, entry.location) then
        local spot, heading = getGuardZoneSpot(entry, parts)
        return Teleport.To(spot, heading, true)
    end

    Teleport.To(entry.location, entry.heading)
end
