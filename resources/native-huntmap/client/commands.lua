-- /native_huntmap: the resource's own command, for integrators checking the map
--   /native_huntmap
--       prints whether the map is open, and every zone's keys and who set them
--   /native_huntmap close <tasks|secondary|immediately>
--       picks how Close puts the map away (ClearPedTasks by default)

local Util <const> = NativeLib.Util
local Zones <const> = NativeHuntMap.Zones
local Map <const> = NativeHuntMap.Map

-- The ways Close can put the map away
local CLOSE_MODES <const> = { tasks = true, secondary = true, immediately = true }

--- Gets a key's line: its value and who set it.
---@param zone integer The zone, 1 to 28.
---@param key string The key: visible or animal.
---@return string line
local function describe(zone, key)
    local value = Zones.Get(zone, key)
    if math.type(value) == "integer" then
        value = "0x" .. Util.ToHex(value)
    end

    return ("%s (%s)"):format(tostring(value), Zones.keys[zone]:GetOwner(key) or "default")
end

--- Prints whether the map is open, and every zone's keys and who set them.
local function printState()
    local map = Map.current
    local details = { { "Open", map and ("yes, by %s"):format(map.owner) or "no" } }
    for zone = 1, Zones.COUNT do
        details[#details + 1] = {
            ("Zone %d"):format(zone),
            ("visible %s, animal %s"):format(describe(zone, "visible"), describe(zone, "animal")),
        }
    end

    Util.Log("The hunt map:", details)
end

RegisterCommand("native_huntmap", function(_, arguments)
    if arguments[1] == "close" then
        if not CLOSE_MODES[arguments[2]] then
            Util.Log("Usage: /native_huntmap close <tasks|secondary|immediately>")
            return
        end

        Map.closeMode = arguments[2]
        Util.Log(("The hunt map now closes with '%s'."):format(arguments[2]))
        return
    end

    printState()
end, false)
