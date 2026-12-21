-- The map's marked areas: 28 zones at fixed spots of the drawn map, each reading
-- its own container (DynamicAnimalMap.Zone1 to Zone28). A zone has two keys:
-- visible, whether the area is marked, and animal, the hash of the drawing it
-- shows. The last resource to set a key wins; when it stops, the key goes back to
-- its default

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local OwnedKeys <const> = NativeLib.OwnedKeys

-- The container the map reads, and how many zones it has
local ROOT <const> = "DynamicAnimalMap"
local ZONE_COUNT <const> = 28

-- The drawing each zone shows in the game, by zone: the hash the game's
-- legendary_animal_map script writes to its animalType. The script draws 14
-- animals, each in two zones with a drawing of its own, and marks both once the
-- player has that animal's unlock
local DEFAULT_ANIMALS <const> = {
    0x9EAEA85F, -- zone 1: animal 1, drawing 2
    0xBA8E79C4, -- zone 2: animal 10, drawing 2
    0xD5C437FE, -- zone 3: animal 13, drawing 1
    0x82A3E98D, -- zone 4: animal 11, drawing 1
    0x7C46A19C, -- zone 5: animal 2, drawing 2
    0x035766CD, -- zone 6: animal 3, drawing 2
    0xED15452B, -- zone 7: animal 1, drawing 1
    0xDB334393, -- zone 8: animal 6, drawing 1
    0x74484CD6, -- zone 9: animal 11, drawing 2
    0xF963D2E2, -- zone 10: animal 3, drawing 1
    0xB5C833CA, -- zone 11: animal 14, drawing 2
    0xC40AD04F, -- zone 12: animal 14, drawing 1
    0x977790FB, -- zone 13: animal 9, drawing 2
    0x2CCB1D87, -- zone 14: animal 4, drawing 2
    0x0987E8B9, -- zone 15: animal 8, drawing 1
    0x595B1A3D, -- zone 16: animal 7, drawing 2
    0xBFC50C00, -- zone 17: animal 13, drawing 2
    0xFFBED527, -- zone 18: animal 8, drawing 2
    0xA0C04628, -- zone 19: animal 10, drawing 1
    0xCB117DA8, -- zone 20: animal 7, drawing 1
    0x18E913DC, -- zone 21: animal 9, drawing 1
    0x18A1BE73, -- zone 22: animal 6, drawing 2
    0x79F89D00, -- zone 23: animal 2, drawing 1
    0x5A9FF930, -- zone 24: animal 4, drawing 1
    0x7B979B7F, -- zone 25: animal 12, drawing 2
    0xD236A896, -- zone 26: animal 5, drawing 2
    0x8A093862, -- zone 27: animal 12, drawing 1
    0xC18D8744, -- zone 28: animal 5, drawing 1
}

--- Checks a drawing: a hash, or a name we hash.
---@param value any The value a resource set.
---@return boolean ok
---@return string want What the value should be, for the warning.
local function checkAnimal(value)
    return math.type(value) == "integer" or (type(value) == "string" and value ~= ""), "a hash or a name"
end

-- Each zone key: its field in the zone's container, its kind and how it's checked
local KEYS <const> = {
    visible = { field = "isVisible", kind = "bool", check = OwnedKeys.CheckBoolean },
    animal = { field = "animalType", kind = "hash", check = checkAnimal },
}

---@class Zones
---@field keys table<integer, NativeLibOwnedKeysInstance> The keys resources set,
--- by zone.
---@field live boolean Whether the map's container is up, so a set writes at once.
local Zones = {
    keys = {},
    live = false,
}
NativeHuntMap.Zones = Zones

Zones.COUNT = ZONE_COUNT
Zones.ROOT = ROOT

-- Each zone's keys default to hidden, with the game's drawing for the zone
for index = 1, ZONE_COUNT do
    local definitions = {}
    for key, definition in pairs(KEYS) do
        definitions[key] = { check = definition.check, default = false }
    end

    definitions.animal.default = DEFAULT_ANIMALS[index]
    Zones.keys[index] = OwnedKeys.New(definitions, "a zone", "visible and animal")
end

--- Checks whether a zone number is one of the map's.
---@param zone any The value to check.
---@return boolean
function Zones.IsZone(zone)
    return math.type(zone) == "integer" and zone >= 1 and zone <= ZONE_COUNT
end

--- Gets a key as it shows: the one a resource set, or its default (hidden, with
--- the game's drawing).
---@param zone integer The zone, 1 to 28.
---@param key string The key.
---@return any value
function Zones.Get(zone, key)
    if not Zones.IsZone(zone) then return nil end
    return Zones.keys[zone]:Get(key)
end

--- Writes one key of a zone to its field, as it shows.
---@param zone integer The zone.
---@param key string The key.
local function write(zone, key)
    local definition = KEYS[key]
    Bind.Set(("%s.Zone%d.%s"):format(ROOT, zone, definition.field), definition.kind, Zones.Get(zone, key))
end

--- Writes every zone's keys, as they show: the map's container comes up with them.
function Zones.WriteAll()
    for zone = 1, ZONE_COUNT do
        for key in pairs(KEYS) do
            write(zone, key)
        end
    end
end

--- Sets one of a zone's keys, checking it, and writes it at once while the map is
--- open.
---@param zone integer The zone, 1 to 28.
---@param key string The key: visible or animal.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Zones.Set(zone, key, value, resource)
    if not Zones.IsZone(zone) then
        return false, ("%s isn't a zone of the map: 1 to 28"):format(tostring(zone))
    end

    local ok, problem = Zones.keys[zone]:Set(key, value, resource)
    if not ok then return false, problem end

    if Zones.live then
        write(zone, key)
    end

    Util.Trace("A hunt map zone key was set:", {
        { "Zone", zone },
        { "Key", key },
        { "Value", value == nil and "default" or tostring(value) },
        { "Resource", resource },
    })
    return true
end

--- Gives back every key a resource set.
---@param resource string The resource.
function Zones.Forget(resource)
    for zone, keys in ipairs(Zones.keys) do
        for _, key in ipairs(keys:Forget(resource)) do
            if Zones.live then
                write(zone, key)
            end
        end
    end
end
