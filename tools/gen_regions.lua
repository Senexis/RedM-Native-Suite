-- Writes resources/[examples]/example-location/client/regions.lua, the game's
-- region volumes, from the game's region files (ParsedData, unhashed to XML): the
-- region list (regions.ymt, each region's type), the region volumes (0x889EACC5)
-- and the town volumes (0xCCD33A8F). The files themselves are game data and stay
-- out of the repo; only the shapes the example builds its volumes from are
-- written. Run from the repo root, with the three files in that order:
--   lua5.4 tools/gen_regions.lua regions_ymt_unhashed.xml
--       0x889EACC5_ymt_unhashed.xml 0xCCD33A8F_ymt_unhashed.xml

local OUTPUT = "resources/[examples]/example-location/client/regions.lua"

if not arg[3] then
    io.stderr:write("usage: lua5.4 tools/gen_regions.lua regions_ymt_unhashed.xml 0x889EACC5_ymt_unhashed.xml 0xCCD33A8F_ymt_unhashed.xml\n")
    os.exit(1)
end

--- Reads a whole file.
---@param path string
---@return string
local function read(path)
    local file = assert(io.open(path, "r"))
    local text = file:read("a")
    file:close()
    return text
end

--- Writes a number without trailing zeros.
---@param value number
---@return string
local function short(value)
    if value == math.floor(value) then return ("%d.0"):format(value) end
    return (("%.4f"):format(value):gsub("0+$", ""))
end

--- Reads an <ITEM>'s vector: the VEC3 attribute holds all three numbers, as the
--- converter fills its X and Y with 0.
---@param item string
---@param tag string
---@return string vector
local function vector(item, tag)
    local values = item:match("<" .. tag .. ' [^>]*VEC3="%[([^%]]*)%]"')
    local x, y, z = assert(values, tag):match("([^,]+),%s*([^,]+),%s*([^,]+)")
    return ("vector3(%s, %s, %s)"):format(short(tonumber(x)), short(tonumber(y)), short(tonumber(z)))
end

-- Each region's type, by id, and the region ids in the file's order
local types = {}
local regionIds = {}
for tag in read(arg[1]):gmatch("<REGION [^>]*/>") do
    local id = tag:match(' ID="([%w_]+)"')
    local regionType = tag:match(' TYPE="([%w_]+)"')
    if tag:match(' MPTYPEOVERRIDE="1"') then
        regionType = tag:match(' MPTYPE="([%w_]+)"') or regionType
    end

    types[id] = regionType
    regionIds[#regionIds + 1] = id
end

--- Reads a volume file as the game's scripts do: an item named after a region is
--- that region's volume; any other item is added to its parent region's aggregate
--- volume.
---@param path string
---@return table<string, table> volumes Region id -> { aggregate, shapes }.
local function readVolumes(path)
    local volumes = {}
    for item in read(path):gmatch("<ITEM>(.-)</ITEM>") do
        local name = item:match('<NAME TEXT="([^"]*)"')
        local parent = item:match('<PARENT TEXT="([^"]*)"')
        local shape = item:match('<TYPE TEXT="vol(%a+)"'):lower()
        local shapeLine = ('{ shape = "%s", position = %s, rotation = %s, scale = %s }'):format(shape, vector(item, "POSITION"), vector(item, "ORIENTATION"), vector(item, "SCALE"))

        if types[name] then
            volumes[name] = { aggregate = false, shapes = { shapeLine } }
        elseif types[parent] then
            local volume = volumes[parent]
            if not volume or not volume.aggregate then
                volume = { aggregate = true, shapes = {} }
                volumes[parent] = volume
            end

            volume.shapes[#volume.shapes + 1] = shapeLine
        end
    end

    return volumes
end

local areas = readVolumes(arg[2])
local towns = readVolumes(arg[3])

--- Writes one region's volume.
---@param lines string[]
---@param label string
---@param volume table?
local function writeVolume(lines, label, volume)
    if not volume then return end

    lines[#lines + 1] = ("        %s = {"):format(label)
    lines[#lines + 1] = ("            aggregate = %s,"):format(tostring(volume.aggregate))
    lines[#lines + 1] = "            shapes = {"
    for _, shape in ipairs(volume.shapes) do
        lines[#lines + 1] = ("                %s,"):format(shape)
    end

    lines[#lines + 1] = "            },"
    lines[#lines + 1] = "        },"
end

local lines = {
    "-- The game's regions: each region's type and volumes, as the game's region files",
    "-- have them. area is the region's volume, which names the place; town is the",
    "-- built-up part of a town or settlement, which shows the bar on the way in. A",
    "-- volume is one shape, or an aggregate of several. Written by",
    "-- tools/gen_regions.lua from the game's files; don't edit it by hand",
    "",
    "ExampleLocation.Regions = {",
}

for _, id in ipairs(regionIds) do
    lines[#lines + 1] = ("    %s = {"):format(id)
    lines[#lines + 1] = ('        type = "%s",'):format(types[id])
    writeVolume(lines, "area", areas[id])
    writeVolume(lines, "town", towns[id])
    lines[#lines + 1] = "    },"
end

lines[#lines + 1] = "}"
lines[#lines + 1] = ""

local file = assert(io.open(OUTPUT, "w"))
file:write(table.concat(lines, "\n"))
file:close()
print(("Wrote %d regions to %s"):format(#regionIds, OUTPUT))
