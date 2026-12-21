-- Every piece of the world one at a time: each map piece, door and interior
-- set the known lists have, and every navmesh, vegetation change, scenario
-- group, sound and light the world states change, so any of them can be
-- found, looked at and set over what the world states want

local EntitySets <const> = ExampleWorldStates.EntitySets
local States <const> = ExampleWorldStates.States
local MapElements <const> = ExampleWorldStates.MapElements
local Places <const> = ExampleWorldStates.Places
local Config <const> = ExampleWorldStates.Config
local Effects <const> = ExampleWorldStates.Effects

---@class Pieces
local Pieces = {}
ExampleWorldStates.Pieces = Pieces

-- The kinds the Map Pieces lists show, in menu order: the effect kinds each
-- takes its pieces from, and what its two values are called
Pieces.KINDS = {
    {
        id = "ipls",
        label = NativeShop.GetText("pieces.ipls.label"),
        description = NativeShop.GetText("pieces.ipls.description"),
        kinds = { "ipls" },
        on = NativeShop.GetText("pieces.values.loaded"),
        off = NativeShop.GetText("pieces.values.removed"),
    },
    {
        id = "doors",
        label = NativeShop.GetText("pieces.doors.label"),
        description = NativeShop.GetText("pieces.doors.description"),
        kinds = { "doors" },
        on = NativeShop.GetText("pieces.values.unlocked"),
        off = NativeShop.GetText("pieces.values.locked"),
    },
    {
        id = "entitySets",
        label = NativeShop.GetText("pieces.entitySets.label"),
        description = NativeShop.GetText("pieces.entitySets.description"),
        kinds = { "entitySets", "interiorSets" },
        on = NativeShop.GetText("pieces.values.on"),
        off = NativeShop.GetText("pieces.values.off"),
    },
    {
        id = "navmeshes",
        label = NativeShop.GetText("pieces.navmeshes.label"),
        description = NativeShop.GetText("pieces.navmeshes.description"),
        kinds = { "navmeshes" },
        on = NativeShop.GetText("pieces.values.on"),
        off = NativeShop.GetText("pieces.values.off"),
    },
    {
        id = "vegModifiers",
        label = NativeShop.GetText("pieces.vegModifiers.label"),
        description = NativeShop.GetText("pieces.vegModifiers.description"),
        kinds = { "vegModifiers" },
        on = NativeShop.GetText("pieces.values.on"),
        off = NativeShop.GetText("pieces.values.off"),
    },
    {
        id = "scenarioGroups",
        label = NativeShop.GetText("pieces.scenarioGroups.label"),
        description = NativeShop.GetText("pieces.scenarioGroups.description"),
        kinds = { "scenarioGroups" },
        on = NativeShop.GetText("pieces.values.on"),
        off = NativeShop.GetText("pieces.values.off"),
    },
    {
        id = "proxyLights",
        label = NativeShop.GetText("pieces.proxyLights.label"),
        description = NativeShop.GetText("pieces.proxyLights.description"),
        kinds = { "proxyLights" },
        on = NativeShop.GetText("pieces.values.on"),
        off = NativeShop.GetText("pieces.values.off"),
    },
    {
        id = "sounds",
        label = NativeShop.GetText("pieces.sounds.label"),
        description = NativeShop.GetText("pieces.sounds.description"),
        kinds = { "ambientZones", "ambientZoneLists", "staticEmitters" },
        on = NativeShop.GetText("pieces.values.on"),
        off = NativeShop.GetText("pieces.values.off"),
    },
    {
        id = "cullboxes",
        label = NativeShop.GetText("pieces.cullboxes.label"),
        description = NativeShop.GetText("pieces.cullboxes.description"),
        kinds = { "cullboxes" },
        on = NativeShop.GetText("pieces.values.on"),
        off = NativeShop.GetText("pieces.values.off"),
    },
}

-- The kind of each effect kind's pieces, by effect kind
local kindOf = {}
for _, kind in ipairs(Pieces.KINDS) do
    for _, effectKind in ipairs(kind.kinds) do
        kindOf[effectKind] = kind
    end
end

-- How many world states a piece's details name before they count the rest
local USERS_NAMED <const> = 3

-- Each kind's pieces sorted by name, and by place; filled the first time
local piecesOf = {}
local placesOf = {}

--- Gets where a piece of the world states is: its interior's position for an
--- entity set, else the location of the first world state that changes it.
---@param kind string The effect kind.
---@param key any The piece's key.
---@return table? coords
local function getUserCoords(kind, key)
    if kind == "entitySets" and EntitySets[key] then return EntitySets[key].coords end

    for _, entry in ipairs(States.GetUsers(kind, key)) do
        if entry.location then return entry.location end
    end

    return nil
end

--- Creates a piece from an entry of the known lists (MapElements).
---@param effectKind string The effect kind, such as "interiorSets".
---@param key any The piece's key.
---@param info table The list's entry: name, coords, note, and for an interior set
--- its interior and place.
---@return table piece
local function createListedPiece(effectKind, key, info)
    local piece = {
        kind = effectKind,
        key = key,
        name = info[1],
        coords = info[2] or nil,
        note = info[3],
    }
    if effectKind == "interiorSets" then
        piece.name = ("%s (%s)"):format(info[1], info[5])
        piece.note = ("Interior %s"):format(info[4])
    end

    return piece
end

--- Lists every piece of one kind: from the known lists first, then any the
--- world states change that they don't have.
---@param kind table The kind, see Pieces.KINDS.
---@return table[] pieces { kind, key, name, coords, note } each, by name.
local function collect(kind)
    local list = {}
    for _, effectKind in ipairs(kind.kinds) do
        local seen = {}
        for key, info in pairs(MapElements[effectKind] or {}) do
            seen[key] = true
            list[#list + 1] = createListedPiece(effectKind, key, info)
        end

        for key, target in pairs(States.GetTargets(effectKind)) do
            if not seen[key] then
                seen[key] = true
                list[#list + 1] = {
                    kind = effectKind,
                    key = key,
                    name = States.FormatKey(target),
                    coords = getUserCoords(effectKind, key),
                }
            end
        end
    end

    for _, piece in ipairs(list) do
        piece.sortName = piece.name:lower()
    end

    table.sort(list, function(first, second)
        if first.sortName ~= second.sortName then return first.sortName < second.sortName end

        return tostring(first.key) < tostring(second.key)
    end)

    return list
end

--- Gets a kind by its id.
---@param id string The kind's id.
---@return table? kind See Pieces.KINDS.
function Pieces.GetKind(id)
    for _, kind in ipairs(Pieces.KINDS) do
        if kind.id == id then return kind end
    end

    return nil
end

--- Gets every piece of a kind, by name.
---@param id string The kind's id.
---@return table[] pieces
function Pieces.GetAll(id)
    if not piecesOf[id] then
        local kind = Pieces.GetKind(id)
        piecesOf[id] = kind and collect(kind) or {}
    end

    return piecesOf[id]
end

--- Gets a kind's pieces by place, the first time looking up each one's place.
---@param id string The kind's id.
---@return table[] places { label, items } each, see Places.Group.
function Pieces.GetPlaces(id)
    if not placesOf[id] then
        placesOf[id] = Places.Group(Pieces.GetAll(id), function(piece)
            return Places.GetLabelAt(piece.coords)
        end)
    end

    return placesOf[id]
end

--- Gets a kind's pieces in one place.
---@param id string The kind's id.
---@param label string The place's label.
---@return table[] pieces Empty when it has none.
function Pieces.GetInPlace(id, label)
    for _, place in ipairs(Pieces.GetPlaces(id)) do
        if place.label == label then return place.items end
    end

    return {}
end

--- Gets the pieces of every kind near a position, nearest first.
---@param position table { x, y, z }
---@param limit integer The most to list.
---@return table[] pieces
function Pieces.GetNearby(position, limit)
    local reach = Config.inspectorDistance * Config.inspectorDistance
    local near = {}
    for _, kind in ipairs(Pieces.KINDS) do
        for _, piece in ipairs(Pieces.GetAll(kind.id)) do
            local coords = piece.coords
            if coords then
                local dx = coords.x - position.x
                local dy = coords.y - position.y
                local dz = coords.z - position.z
                local distance = dx * dx + dy * dy + dz * dz
                if distance <= reach then
                    near[#near + 1] = { piece = piece, distance = distance }
                end
            end
        end
    end

    table.sort(near, function(first, second)
        return first.distance < second.distance
    end)

    local pieces = {}
    for index = 1, math.min(limit, #near) do
        pieces[index] = near[index].piece
    end

    return pieces
end

--- Checks whether every word of a search is in one of some texts.
---@param words string[] The search's words, lowercase.
---@param texts string[] The texts, lowercase.
---@return boolean
function Pieces.HasWords(words, texts)
    for _, word in ipairs(words) do
        local found = false
        for _, text in ipairs(texts) do
            found = found or text:find(word, 1, true) ~= nil
        end

        if not found then return false end
    end

    return true
end

--- Finds the pieces of every kind whose name, hash or note has every word of a
--- search.
---@param words string[] The search's words, lowercase.
---@param limit integer The most to list.
---@return table[] pieces
---@return integer found How many match in all.
function Pieces.Find(words, limit)
    local pieces = {}
    local found = 0
    for _, kind in ipairs(Pieces.KINDS) do
        for _, piece in ipairs(Pieces.GetAll(kind.id)) do
            local hash = math.type(piece.key) == "integer" and States.FormatKey(piece.key):lower() or ""
            if Pieces.HasWords(words, {
                piece.sortName,
                hash,
                piece.note and piece.note:lower() or "",
            }) then
                found = found + 1
                if found <= limit then
                    pieces[#pieces + 1] = piece
                end
            end
        end
    end

    return pieces, found
end

--- Gets the name a piece's row shows: its name, or for a piece no list names,
--- what it is and its hash, such as "Unnamed Map Piece 0x62379DA4".
---@param piece table The piece.
---@return string label
function Pieces.GetLabel(piece)
    if math.type(piece.key) ~= "integer" or piece.name ~= States.FormatKey(piece.key) then
        return piece.name
    end

    return NativeShop.Translate("pieces.unnamed." .. piece.kind, { hash = piece.name })
end

--- Gets the values a piece goes through when changed: left to the world
--- states (nil), on, then off.
---@param piece table The piece.
---@return table values
function Pieces.GetValues(piece)
    return States.pieceValues[piece.kind]
end

--- Gets what a value is called for a piece, such as "Loaded" or "Locked".
---@param piece table The piece.
---@param value any The value; nil is left to the world states.
---@return string label
function Pieces.GetValueLabel(piece, value)
    if value == nil then return NativeShop.GetText("pieces.leftAlone") end

    local kind = kindOf[piece.kind]
    local values = Pieces.GetValues(piece)
    return value == values[1] and kind.on or kind.off
end

--- Reads how the game has a piece now, such as "Loaded" or "Locked".
---@param piece table The piece.
---@return string? label Nil when the game can't tell, or it isn't loaded.
function Pieces.GetStateLabel(piece)
    local state = Effects.GetState(piece.kind, piece.key)
    if piece.kind == "doors" then
        if type(state) ~= "table" then return nil end
        if not state.registered then return NativeShop.GetText("pieces.free") end

        if state.state == 1 then return NativeShop.GetText("pieces.locked") end
        if state.state == 2 then return NativeShop.GetText("pieces.lockedBreakable") end

        return NativeShop.GetText("pieces.unlocked")
    end

    if state == nil then return nil end

    local kind = kindOf[piece.kind]
    return state and kind.on or kind.off
end

--- Describes a piece: what and where it is, its note, how the game has it
--- and the world states that change it.
---@param piece table The piece.
---@return string text
function Pieces.Describe(piece)
    local parts = {}
    local hash = math.type(piece.key) == "integer" and States.FormatKey(piece.key)
    local what = NativeShop.Translate("pieces.nouns." .. piece.kind)
    if hash and hash ~= piece.name then
        what = NativeShop.Translate("pieces.nounHash", { noun = what, hash = hash })
    end

    parts[#parts + 1] = piece.note and NativeShop.Translate("pieces.note", {
        what = what,
        note = piece.note,
    }) or what
    if piece.coords then
        parts[#parts + 1] = NativeShop.Translate("pieces.at", {
            x = ("%.0f"):format(piece.coords.x),
            y = ("%.0f"):format(piece.coords.y),
            z = ("%.0f"):format(piece.coords.z),
        })
    end

    local state = Pieces.GetStateLabel(piece)
    if state then
        parts[#parts + 1] = NativeShop.Translate("pieces.now", { state = state })
    else
        parts[#parts + 1] = NativeShop.Translate("pieces.notLoadedHere")
    end

    local users = States.GetUsers(piece.kind, piece.key)
    if #users > 0 then
        local names = {}
        for index = 1, math.min(#users, USERS_NAMED) do
            names[index] = users[index].label
        end

        local text = table.concat(names, NativeShop.Translate("pieces.separator"))
        if #users > USERS_NAMED then
            text = NativeShop.Translate("pieces.andMore", {
                entries = text,
                count = #users - USERS_NAMED,
            })
        end

        parts[#parts + 1] = NativeShop.Translate("pieces.changedBy", { entries = text })
    end

    return table.concat(parts, NativeShop.Translate("pieces.sentenceSeparator"))
end
