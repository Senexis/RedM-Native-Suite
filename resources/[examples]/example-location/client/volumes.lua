-- The region volumes, built as the game's scripts build them from its region
-- files: each region's area, and the built-up part of towns and settlements. A
-- volume is one cylinder or box, or an aggregate of several. They are made when
-- the example starts and deleted when it stops

local Util <const> = NativeLib.Util

---@class Volumes
---@field areas table<string, integer> Each region's area volume, by region id.
---@field towns table<string, integer> Each town's built-up volume, by region id.
local Volumes = {
    areas = {},
    towns = {},
}
ExampleLocation.Volumes = Volumes

-- The volumes have no names: the game's own scripts make volumes with the region
-- names, and a second volume of the same name may crash the game. The natives
-- go by hash, with their results read as integers

--- Checks whether a volume we made still exists.
---@param volume integer
---@return boolean
local function doesExist(volume)
    return Util.IsTrue(Citizen.InvokeNative(0x92A78D0BEDB332A3, volume, Citizen.ResultAsInteger())) -- DOES_VOLUME_EXIST
end

--- Makes one shape as a volume of its own.
---@param shape table { shape, position, rotation, scale }.
---@return integer volume
local function createShape(shape)
    local position = shape.position
    local rotation = shape.rotation
    local scale = shape.scale
    if shape.shape == "box" then
        return Citizen.InvokeNative(0xDF85637F22706891, position.x, position.y, position.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, Citizen.ResultAsInteger()) -- CREATE_VOLUME_BOX
    end

    return Citizen.InvokeNative(0x0522D4774B82E3E6, position.x, position.y, position.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, Citizen.ResultAsInteger()) -- CREATE_VOLUME_CYLINDER
end

--- Adds one shape to an aggregate volume.
---@param aggregate integer
---@param shape table { shape, position, rotation, scale }.
local function addShape(aggregate, shape)
    local position = shape.position
    local rotation = shape.rotation
    local scale = shape.scale
    if shape.shape == "box" then
        AddBoxVolumeToVolumeAggregate(aggregate, position.x, position.y, position.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z)
        return
    end

    AddCylinderVolumeToVolumeAggregate(aggregate, position.x, position.y, position.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z)
end

--- Makes a region's volume from its shapes.
---@param definition table { aggregate, shapes }.
---@return integer volume
local function createVolume(definition)
    if not definition.aggregate then return createShape(definition.shapes[1]) end

    local aggregate = Citizen.InvokeNative(0x59F6F5C1D129F106, Citizen.ResultAsInteger()) -- CREATE_VOLUME_AGGREGATE
    for _, shape in ipairs(definition.shapes) do
        addShape(aggregate, shape)
    end

    return aggregate
end

--- Makes every region's volumes.
function Volumes.Create()
    for id, region in pairs(ExampleLocation.Regions) do
        if region.area then
            Volumes.areas[id] = createVolume(region.area)
        end

        if region.town then
            Volumes.towns[id] = createVolume(region.town)
        end
    end
end

--- Deletes every volume we made.
function Volumes.Delete()
    for _, volumes in ipairs({ Volumes.areas, Volumes.towns }) do
        for id, volume in pairs(volumes) do
            if doesExist(volume) then
                DeleteVolume(volume)
            end

            volumes[id] = nil
        end
    end
end

--- Checks whether a point lies in one of a region's volumes.
---@param id string The region's id.
---@param part string "area" or "town".
---@param coords vector3 The point.
---@return boolean
function Volumes.IsIn(id, part, coords)
    local volume = (part == "town" and Volumes.towns or Volumes.areas)[id]
    if not volume or not doesExist(volume) then return false end
    return Util.IsTrue(Citizen.InvokeNative(0xF256A75210C5C0EB, volume, coords.x, coords.y, coords.z, Citizen.ResultAsInteger())) -- IS_POINT_IN_VOLUME
end

--- Checks whether a region has a volume for a part.
---@param id string The region's id.
---@param part string "area" or "town".
---@return boolean
function Volumes.Has(id, part)
    return (part == "town" and Volumes.towns or Volumes.areas)[id] ~= nil
end
