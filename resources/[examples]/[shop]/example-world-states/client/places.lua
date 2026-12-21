-- Sorts the world states into places: the town or district the game's map zones
-- put each one's location in, in the order of Config.places. Hidden entries
-- are left out. The Map Pieces lists group their pieces the same way

local Config <const> = ExampleWorldStates.Config
local WorldStates <const> = ExampleWorldStates.WorldStates

---@class Places
---@field list table[] The places that have world states, in menu order: { label,
--- entries }.
local Places = {
    list = {},
}
ExampleWorldStates.Places = Places

-- The place of world states with no location, a key; Places.GetLabel names it
local EVERYWHERE <const> = "Everywhere"

-- The game's zone types the places come from: towns first, then districts
local ZONE_TYPES <const> = { 1, 10 }

-- Each place's label, by zone hash
local zoneLabels = {}
for _, place in ipairs(Config.places) do
    for _, zone in ipairs(place.zones) do
        zoneLabels[zone & 0xFFFFFFFF] = place.label
    end
end

-- Each entry's place label, by entry id
local placeOf = {}

-- Whether the places are sorted yet
local sorted = false

--- Gets the label of the place a location is in, by the game's map zones.
---@param location table The location, a vector3.
---@return string? label Nil when no place in Config.places has it.
local function getZoneLabel(location)
    local position = vector3(location.x, location.y, location.z)
    for _, zoneType in ipairs(ZONE_TYPES) do
        local zone = GetMapZoneAtCoords(position, zoneType)
        local label = zone and zone ~= 0 and zoneLabels[zone & 0xFFFFFFFF]
        if label then return label end
    end

    return nil
end

--- Groups things by place, listing the places in the config's order, any
--- others after by name, then Everywhere.
---@param items table[] The things, in the order each place lists them.
---@param getLabel fun(item: table): string Gets the place a thing is in.
---@return table[] places { label, items } each.
function Places.Group(items, getLabel)
    local itemsOf = {}
    for _, item in ipairs(items) do
        local label = getLabel(item)
        local list = itemsOf[label] or {}
        list[#list + 1] = item
        itemsOf[label] = list
    end

    local places = {}
    local listed = {}
    for _, place in ipairs(Config.places) do
        if itemsOf[place.label] and not listed[place.label] then
            listed[place.label] = true
            places[#places + 1] = { label = place.label, items = itemsOf[place.label] }
        end
    end

    local others = {}
    for label in pairs(itemsOf) do
        if not listed[label] and label ~= EVERYWHERE then
            others[#others + 1] = label
        end
    end

    table.sort(others)
    if itemsOf[EVERYWHERE] then
        others[#others + 1] = EVERYWHERE
    end

    for _, label in ipairs(others) do
        places[#places + 1] = { label = label, items = itemsOf[label] }
    end

    return places
end

--- Gets the place a position is in, by the game's map zones.
---@param coords table? The position; nil is Everywhere.
---@return string label
function Places.GetLabelAt(coords)
    return coords and getZoneLabel(coords) or EVERYWHERE
end

--- Sorts every entry into its place, the first time the places are needed.
local function sortEntries()
    if sorted then return end
    sorted = true

    local shown = {}
    for _, entry in ipairs(WorldStates) do
        placeOf[entry.id] = entry.place or Places.GetLabelAt(entry.location)
        if not entry.hidden then
            shown[#shown + 1] = entry
        end
    end

    for _, place in
        ipairs(Places.Group(shown, function(entry)
            return placeOf[entry.id]
        end))
    do
        Places.list[#Places.list + 1] = { label = place.label, entries = place.items }
    end
end

--- Gets the places that have world states, in menu order.
---@return table[] places { label, entries } each.
function Places.GetAll()
    sortEntries()
    return Places.list
end

--- Gets the place a world state is in.
---@param entry table The entry.
---@return string label
function Places.GetPlace(entry)
    sortEntries()
    return placeOf[entry.id]
end

--- Gets the world states of one place, in table order.
---@param label string The place's label.
---@return table[] entries Empty when it has none.
function Places.GetEntries(label)
    for _, place in ipairs(Places.GetAll()) do
        if place.label == label then return place.entries end
    end

    return {}
end

--- Gets the name of a place to show: its label, or the translated name of
--- Everywhere.
---@param place string The place's label.
---@return string|table label A string or a text.
function Places.GetLabel(place)
    if place == EVERYWHERE then return NativeShop.GetText("places.everywhere") end

    return place
end
