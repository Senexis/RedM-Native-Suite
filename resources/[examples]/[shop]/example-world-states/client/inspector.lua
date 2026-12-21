-- Shows what this resource did to the world near the player, one layer at a
-- time, so changes that show nothing can be found: the volumes as outlines,
-- a list of what the player stands in, and the road speed zones, path
-- blockers, model hides, guard zones and changed world states, outlined or
-- marked with a label. Its element states label the map pieces, doors,
-- entity sets and other elements near the player with how the game has them

local WorldStates <const> = ExampleWorldStates.WorldStates
local States <const> = ExampleWorldStates.States
local Config <const> = ExampleWorldStates.Config
local Effects <const> = ExampleWorldStates.Effects
local EntitySets <const> = ExampleWorldStates.EntitySets
local MapElements <const> = ExampleWorldStates.MapElements

---@class Inspector
---@field settings table The store the menu binds to: layers (shown, by id) and
--- elementMode (see ELEMENT_MODES).
---@field inside string[] The lines listing what the player was last in.
---@field labels table[] The labels last found, see addLabel.
---@field listRight boolean? Whether the list draws at the top right.
local Inspector = {
    settings = NativeShop.CreateStore({ layers = {}, elementMode = "none" }),
    inside = {},
    labels = {},
}
ExampleWorldStates.Inspector = Inspector

-- The layers, in the order the menu lists them
Inspector.LAYERS = {
    {
        id = "volumes",
        label = NativeShop.GetText("inspector.volumes.label"),
        description = NativeShop.GetText("inspector.volumes.description"),
    },
    {
        id = "volumeList",
        label = NativeShop.GetText("inspector.volumeList.label"),
        description = NativeShop.GetText("inspector.volumeList.description"),
    },
    {
        id = "speedZones",
        label = NativeShop.GetText("inspector.speedZones.label"),
        description = NativeShop.GetText("inspector.speedZones.description"),
    },
    {
        id = "blockers",
        label = NativeShop.GetText("inspector.blockers.label"),
        description = NativeShop.GetText("inspector.blockers.description"),
    },
    {
        id = "modelHides",
        label = NativeShop.GetText("inspector.modelHides.label"),
        description = NativeShop.GetText("inspector.modelHides.description"),
    },
    {
        id = "guardZones",
        label = NativeShop.GetText("inspector.guardZones.label"),
        description = NativeShop.GetText("inspector.guardZones.description"),
    },
    {
        id = "changed",
        label = NativeShop.GetText("inspector.changed.label"),
        description = NativeShop.GetText("inspector.changed.description"),
    },
}

-- Which element states show, in the order the menu cycles them
-- Every layer starts hidden
for _, layer in ipairs(Inspector.LAYERS) do
    Inspector.settings.layers[layer.id] = false
end

Inspector.ELEMENT_MODES = {
    {
        id = "none",
        label = NativeShop.GetText("inspector.none.label"),
        description = NativeShop.GetText("inspector.none.description"),
    },
    {
        id = "changes",
        label = NativeShop.GetText("inspector.changes.label"),
        description = NativeShop.GetText("inspector.changes.description"),
    },
    {
        id = "disabled",
        label = NativeShop.GetText("inspector.disabled.label"),
        description = NativeShop.GetText("inspector.disabled.description"),
    },
    {
        id = "enabled",
        label = NativeShop.GetText("inspector.enabled.label"),
        description = NativeShop.GetText("inspector.enabled.description"),
    },
    {
        id = "all",
        label = NativeShop.GetText("inspector.all.label"),
        description = NativeShop.GetText("inspector.all.description"),
    },
}

-- How often the hidden inspector checks whether it shows
local HIDDEN_INTERVAL_MS <const> = 250

-- How many lines draw each circle of a cylinder or sphere
local CIRCLE_SEGMENTS <const> = 16

-- How many outline lines draw each frame at most, nearest volumes first: the
-- game's line buffer is not endless
local MAX_LINES <const> = 1000

-- How long a line of the list's text can be, and how many lines it shows: long
-- text is split at its commas and semicolons
local MAX_TEXT_CHARS <const> = 90
local MAX_TEXT_LINES <const> = 30

-- How often what the layers show is worked out again
local CHECK_MS <const> = 250

-- How many labels draw at most, nearest first
local MAX_LABELS <const> = 40

-- The labels' scale
local LABEL_SCALE <const> = 0.24

-- How long a line of a label can be: a longer one is split at its commas
local LABEL_MAX_CHARS <const> = 60

-- How many element state labels draw at most, nearest first
local MAX_ELEMENT_LABELS <const> = 40

-- How much higher each label at the same spot sits than the one before
local STACK_HEIGHT <const> = 0.35

-- How far the text's shadow sits from it, and the backdrop behind the text:
-- its color, how wide each character is about, and the space around it
local SHADOW_OFFSET <const> = 0.0012
local BACKDROP <const> = { 0, 0, 0, 150 }
local TEXT_CHAR_WIDTH <const> = 0.0052
local LABEL_CHAR_WIDTH <const> = 0.0045
local BACKDROP_PADDING <const> = 0.004

-- How high above the ground a mark's line reaches, and its label sits
local MARK_HEIGHT <const> = 4.0

-- How many volumes the list names before it counts the rest
local INSIDE_NAMED <const> = 8

-- The list's text: where it starts, the space between lines and its scale
local TEXT_X <const> = 0.01
local TEXT_Y <const> = 0.01
local TEXT_LINE <const> = 0.022
local TEXT_SCALE <const> = 0.28

-- The arguments of the restriction natives after the flags, as the location
-- scripts mostly pass them
local USUAL_ARGUMENTS <const> = "0 -1 -1"

-- The game's population flags the restrictions include and exclude, by bit
-- from bit 0, without their PFF_ prefix
local POPULATION_FLAGS <const> = {
    "Beha_Unalerted",
    "Beha_Fleeing",
    "Beha_Attacking",
    "Beha_BaitAttracted",
    "Beha_FollowingOrders",
    "WildSmallAnimals",
    "WildMediumAnimals",
    "WildLargeAnimals",
    "DomesticatedAnimals",
    "AquaticAnimals",
    "Birds",
    "Horses",
    "DangerousAnimals",
    "Humans",
    "Law",
    "Town",
    "ScenarioPeds",
    "Beha_Whistled",
    "PlayerHorse",
    "PersChars",
    "Guards",
    "Beha_Scavenger",
    "Alligators",
    "0xE85D9A3A",
}

-- The game's combined population flags, largest first: when every bit of one is
-- set, its name stands for them
local POPULATION_GROUPS <const> = {
    { name = "AllPeds", flags = 0x27E0 },
    { name = "AllAnimals", flags = 0x7E0 },
    { name = "GroundAnimals", flags = 0x1E0 },
    { name = "WildAnimals", flags = 0xE0 },
    { name = "WildMediumAndLargeAnimals", flags = 0xC0 },
    { name = "AllBehaviours", flags = 0x22001F },
}

-- The outline and label colors, as { r, g, b, a }
local COLORS <const> = {
    restricted = { 230, 60, 50, 255 },
    blocking = { 240, 200, 40, 255 },
    zone = { 70, 150, 240, 255 },
    speedZone = { 170, 90, 230, 255 },
    blocker = { 240, 130, 30, 255 },
    modelHide = { 240, 240, 240, 255 },
    guardZone = { 70, 210, 90, 255 },
    changed = { 60, 220, 220, 255 },
    enabled = { 90, 220, 90, 255 },
    disabled = { 235, 75, 65, 255 },
    unknown = { 180, 180, 180, 255 },
}

--- Gets the color of a volume by what it does.
---@param value table The volume, see world_states.lua.
---@return table color
local function getColor(value)
    if value.antiGrief or value.pathBlocking then return COLORS.blocking end
    if value.spawnRestriction or value.avoidance or value.populationRestriction then
        return COLORS.restricted
    end

    return COLORS.zone
end

--- Turns a point around the z axis, then moves it to a center.
---@param center vector3 The center.
---@param heading number The turn, in radians.
---@param x number The point's x from the center.
---@param y number The point's y from the center.
---@param z number The point's z from the center.
---@return table point { x, y, z }
local function place(center, heading, x, y, z)
    local cos = math.cos(heading)
    local sin = math.sin(heading)
    return { x = center.x + x * cos - y * sin, y = center.y + x * sin + y * cos, z = center.z + z }
end

-- How many more outline lines this frame can draw
local linesLeft = MAX_LINES

--- Draws a line between two points.
---@param from table { x, y, z }
---@param to table { x, y, z }
---@param color table
local function line(from, to, color)
    if linesLeft <= 0 then return end

    linesLeft = linesLeft - 1
    DrawLine(from.x, from.y, from.z, to.x, to.y, to.z, color[1], color[2], color[3], color[4])
end

--- Draws a box: its scale is its full size, turned by its z rotation.
---@param shape table { coords, rotation, scale }
---@param color table
local function drawBox(shape, color)
    local heading = math.rad(shape.rotation.z)
    local half = { x = shape.scale.x / 2, y = shape.scale.y / 2, z = shape.scale.z / 2 }
    local corners = {}
    for index, corner in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
        corners[index] = {
            place(shape.coords, heading, corner[1] * half.x, corner[2] * half.y, -half.z),
            place(shape.coords, heading, corner[1] * half.x, corner[2] * half.y, half.z),
        }
    end

    for index = 1, 4 do
        local nextCorner = corners[index % 4 + 1]
        line(corners[index][1], nextCorner[1], color)
        line(corners[index][2], nextCorner[2], color)
        line(corners[index][1], corners[index][2], color)
    end
end

--- Draws a circle around a center, flat or upright.
---@param center table { x, y, z }
---@param heading number The turn, in radians.
---@param radiusX number
---@param radiusY number
---@param upright boolean Whether it stands up along the x axis.
---@param color table
local function drawCircle(center, heading, radiusX, radiusY, upright, color)
    local last = nil
    for step = 0, CIRCLE_SEGMENTS do
        local angle = step / CIRCLE_SEGMENTS * math.pi * 2
        local x = math.cos(angle) * radiusX
        local y = math.sin(angle) * radiusY
        local point = upright and place(center, heading, x, 0.0, y) or place(center, heading, x, y, 0.0)
        if last then
            line(last, point, color)
        end

        last = point
    end
end

--- Draws a cylinder or a sphere: its scale is its full size.
---@param shape table { shape, coords, rotation, scale }
---@param color table
local function drawRound(shape, color)
    local heading = math.rad(shape.rotation.z)
    local half = { x = shape.scale.x / 2, y = shape.scale.y / 2, z = shape.scale.z / 2 }
    if shape.shape == "sphere" then
        drawCircle(shape.coords, heading, half.x, half.y, false, color)
        drawCircle(shape.coords, heading, half.x, half.z, true, color)
        drawCircle(shape.coords, heading + math.pi / 2, half.y, half.z, true, color)
        return
    end

    local coords = shape.coords
    local bottom = { x = coords.x, y = coords.y, z = coords.z - half.z }
    local top = { x = coords.x, y = coords.y, z = coords.z + half.z }
    drawCircle(bottom, heading, half.x, half.y, false, color)
    drawCircle(top, heading, half.x, half.y, false, color)
    for _, corner in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        line(place(bottom, heading, corner[1] * half.x, corner[2] * half.y, 0.0), place(top, heading, corner[1] * half.x, corner[2] * half.y, 0.0), color)
    end
end

--- Draws one shape.
---@param shape table { shape, coords, rotation, scale }
---@param color table
local function drawShape(shape, color)
    if shape.shape == "box" then
        drawBox(shape, color)
    else
        drawRound(shape, color)
    end
end

-- Whether a point is inside a shape, see Effects.IsInsideShape
local isInside <const> = Effects.IsInsideShape

--- Lists the bits set in a flags value, by name when names are given, such as
--- "Beha_Unalerted, Law" or "bit 0, bit 1".
---@param flags integer
---@param names string[]? The bits' names, from bit 0.
---@param groups table[]? Names for groups of bits, { name, flags } each, largest
--- first.
---@return string text
local function describeFlags(flags, names, groups)
    if flags == 0 then return "none" end

    local bits = {}
    for _, group in ipairs(groups or {}) do
        if flags & group.flags == group.flags then
            bits[#bits + 1] = group.name
            flags = flags & ~group.flags
        end
    end

    for bit = 0, 31 do
        if flags & (1 << bit) ~= 0 then
            bits[#bits + 1] = names and names[bit + 1] or ("bit %d"):format(bit)
        end
    end

    return table.concat(bits, ", ")
end

--- Describes a restriction's arguments: its include and exclude flags, then the
--- rest when they are not the usual ones.
---@param name string What the restriction is called.
---@param arguments table The native's arguments after the volume.
---@return string text
local function describeRestriction(name, arguments)
    local text = ("%s: include %s; exclude %s"):format(name, describeFlags(arguments[1], POPULATION_FLAGS, POPULATION_GROUPS), describeFlags(arguments[2], POPULATION_FLAGS, POPULATION_GROUPS))
    local rest = {}
    for index = 3, #arguments do
        rest[#rest + 1] = tostring(arguments[index])
    end

    local restText = table.concat(rest, " ")
    if restText:sub(1, #USUAL_ARGUMENTS) ~= USUAL_ARGUMENTS or #rest > 4 then
        text = text .. (", then %s"):format(restText)
    elseif rest[4] and rest[4] ~= "0" then
        text = text .. (", mode %s"):format(rest[4])
    end

    return text
end

-- The world state each target comes from, and its first value in them, by
-- kind and target; filled the first time they are needed
local entryOf = nil
local valueOf = nil

--- Records the world state a target comes from and its first value, in entryOf
--- and valueOf.
---@param kind string The effect kind.
---@param name any The target's name or hash in the effects.
---@param target any The target's value in the entry.
---@param entry table The world state.
local function indexTarget(kind, name, target, entry)
    local entries = entryOf[kind]
    local values = valueOf[kind]
    entries[name] = entries[name] or entry
    if values[name] == nil then
        values[name] = target
    end

    -- Hashes also go by their unsigned value, as MapElements has them
    if math.type(name) == "integer" then
        entries[name & 0xFFFFFFFF] = entries[name & 0xFFFFFFFF] or entry
    end
end

--- Fills entryOf and valueOf from the world states.
local function indexTargets()
    entryOf = {}
    valueOf = {}
    for _, entry in ipairs(WorldStates) do
        for _, value in ipairs(States.GetValues(entry)) do
            for kind, targets in pairs(States.GetEffects(entry, value)) do
                entryOf[kind] = entryOf[kind] or {}
                valueOf[kind] = valueOf[kind] or {}
                for name, target in pairs(type(targets) == "table" and targets or {}) do
                    indexTarget(kind, name, target, entry)
                end
            end
        end
    end
end

--- Gets the world state a target comes from.
---@param kind string The effect kind, such as "volumes".
---@param key any The target's name or hash in the effects.
---@return table? entry
local function getEntry(kind, key)
    if not entryOf then
        indexTargets()
    end

    return entryOf[kind] and entryOf[kind][key]
end

--- Gets every target of a kind the world states have, with its first value.
---@param kind string The effect kind.
---@return table<any, any> values By target.
local function getTargets(kind)
    if not valueOf then
        indexTargets()
    end

    return valueOf[kind] or {}
end

--- Describes a volume's shape and size, such as "box 10 x 5 x 3 m, turned 45°".
---@param value table The volume, see world_states.lua.
---@param position table The player's position, { x, y, z }.
---@return string text
local function describeShape(value, position)
    local shapes = value.parts or { value }
    local index = 1
    for shapeIndex, shape in ipairs(shapes) do
        if isInside(shape, position) then
            index = shapeIndex
            break
        end
    end

    local shape = shapes[index]
    local dx = shape.coords.x - position.x
    local dy = shape.coords.y - position.y
    local dz = shape.coords.z - position.z
    local text = ("%s %.1f x %.1f x %.1f m, turned %d°, center %.1f m away"):format(shape.shape, shape.scale.x, shape.scale.y, shape.scale.z, math.floor(shape.rotation.z + 0.5), math.sqrt(dx * dx + dy * dy + dz * dz))
    if #shapes > 1 then
        text = ("in part %d of %d, a %s"):format(index, #shapes, text)
    end

    return text
end

--- Describes one volume the player is in, as lines: its name, the world state
--- it comes from, its shape, and what is done to it.
---@param key string The volume's name in the effects.
---@param value table The volume, see world_states.lua.
---@param position table The player's position, { x, y, z }.
---@return string[] lines
local function describeVolume(key, value, position)
    local entry = getEntry("volumes", key)
    local name = value.name and value.name ~= key and ("%s (%s)"):format(key, value.name) or key
    local lines = {
        ("%s: %s"):format(name, describeShape(value, position)),
    }
    if entry then
        local placeName = ExampleWorldStates.Places.GetPlace(entry)
        lines[#lines + 1] = placeName and placeName ~= entry.label and placeName ~= "Everywhere" and ("    From %s, %s"):format(entry.label, placeName) or ("    From %s"):format(entry.label)
    end

    local parts = {}
    if value.spawnRestriction then
        parts[#parts + 1] = describeRestriction("Spawn", value.spawnRestriction)
    end

    if value.avoidance then
        parts[#parts + 1] = describeRestriction("Avoid", value.avoidance)
    end

    if value.populationRestriction then
        parts[#parts + 1] = describeRestriction("Population", value.populationRestriction)
    end

    if value.pathBlocking then
        parts[#parts + 1] = ("Path blocking: %s"):format(describeFlags(value.pathBlocking))
    end

    if value.relationship then
        parts[#parts + 1] = value.relationship == `REL_NO_RELATIONSHIP` and "No relationship" or ("Relationship 0x%X"):format(value.relationship & 0xFFFFFFFF)
    end

    if value.spawnExclusion then
        parts[#parts + 1] = "No respawns"
    end

    if value.antiGrief then
        parts[#parts + 1] = ("Anti-grief: player %s, horse %s"):format(value.antiGrief.player and "blocked" or "free", value.antiGrief.horse and "blocked" or "free")
    end

    if #parts == 0 then
        parts[1] = "A zone only, nothing done to it"
    end

    for _, part in ipairs(parts) do
        lines[#lines + 1] = "    " .. part
    end

    return lines
end

--- Splits a line that is too long at its commas and semicolons, indenting the
--- rest.
---@param text string
---@param lines string[] The lines to add to.
---@param maxChars integer? How long a line can be, MAX_TEXT_CHARS when left out.
local function addWrapped(text, lines, maxChars)
    local indent = text:match("^%s*")
    local current = ""
    for piece, separator in text:gmatch("([^,;]+)([,;]?)") do
        local joined = current .. piece .. separator
        if #joined > (maxChars or MAX_TEXT_CHARS) and current ~= "" then
            lines[#lines + 1] = current
            current = indent .. "    " .. piece:gsub("^%s+", "") .. separator
        else
            current = joined
        end
    end

    if current ~= "" then
        lines[#lines + 1] = current
    end
end

--- Gets the squared distance between two points.
---@param from table { x, y, z }
---@param to table { x, y, z }
---@return number distance
local function getDistance(from, to)
    local dx = from.x - to.x
    local dy = from.y - to.y
    local dz = from.z - to.z
    return dx * dx + dy * dy + dz * dz
end

--- Checks whether a point is within the inspector's reach of the player.
---@param coords table { x, y, z }
---@param position table The player's position.
---@param size number? How far the thing reaches from its point.
---@return boolean
local function isInReach(coords, position, size)
    local reach = Config.inspectorDistance + (size or 0)
    return getDistance(coords, position) < reach * reach
end

--- Adds a shape to outline.
---@param found table The shapes and labels found, see collect.
---@param shape table { shape, coords, rotation, scale }
---@param color table
---@param position table The player's position.
local function addShape(found, shape, color, position)
    found.shapes[#found.shapes + 1] = {
        shape = shape,
        color = color,
        distance = getDistance(shape.coords, position),
    }
end

--- Adds a label, and a line from the ground up to it.
---@param found table The shapes and labels found, see collect.
---@param coords table Where it stands, { x, y, z }.
---@param text string Its text: each line on its own, a long line split at its
--- commas.
---@param color table
---@param position table The player's position.
local function addLabel(found, coords, text, color, position)
    local lines = {}
    for textLine in text:gmatch("[^\n]+") do
        addWrapped(textLine, lines, LABEL_MAX_CHARS)
    end

    found.labels[#found.labels + 1] = {
        coords = { x = coords.x, y = coords.y, z = coords.z + MARK_HEIGHT },
        base = coords,
        text = text,
        lines = lines,
        color = color,
        distance = getDistance(coords, position),
    }
end

--- Names a target with the world state it comes from, such as "rhodes_speed_zone
--- (Rhodes)".
---@param kind string The effect kind.
---@param key any The target.
---@return string text
local function nameTarget(kind, key)
    local entry = getEntry(kind, key)
    local name = States.FormatKey(key)
    return entry and ("%s (%s)"):format(name, entry.label) or name
end

--- Lists a table's numbers as text, such as "3.0 3.0 0.0".
---@param values table
---@param first integer The index to start at.
---@return string text
local function joinNumbers(values, first)
    local texts = {}
    for index = first, #values do
        texts[#texts + 1] = tostring(values[index])
    end

    return table.concat(texts, " ")
end

-- The fields of a guard zone that name its volumes
local GUARD_ZONE_FIELDS <const> = {
    "registrationStart",
    "restricted",
    "warning",
    "threat",
    "registrationEnd",
}

--- Gets where a guard zone's label stands: its position, or without one, the
--- first of its volumes this resource made.
---@param value table The guard zone's value, see world_states.lua.
---@return table? coords Nil when it has neither.
local function getGuardZoneCoords(value)
    if value.position then return value.position end

    local volumes = Effects.GetVolumes()
    for _, field in ipairs(GUARD_ZONE_FIELDS) do
        local volume = value[field] and volumes[value[field]]
        if volume then
            local shape = volume.value.parts and volume.value.parts[1] or volume.value
            return shape.coords
        end
    end

    return nil
end

-- Which of a guard zone's volumes shows when several are the same box: the
-- warning volume first, the registration ones last
local ROLE_RANKS <const> = {
    warning = 1,
    restricted = 2,
    threat = 3,
    registrationStart = 4,
    registrationEnd = 5,
}

--- Writes a volume's shape, parts and all, to find volumes that are the same.
---@param value table The volume, see world_states.lua.
---@return string text
local function getShapeKey(value)
    local parts = {}
    for index, shape in ipairs(value.parts or { value }) do
        local numbers = { shape.shape }
        for _, field in ipairs({ "coords", "rotation", "scale" }) do
            local vector = shape[field]
            numbers[#numbers + 1] = vector and ("%.3f,%.3f,%.3f"):format(vector.x, vector.y, vector.z) or "-"
        end

        parts[index] = table.concat(numbers, " ")
    end

    return table.concat(parts, ";")
end

--- Gets the volumes this resource made to show, one of each shape, as a guard
--- zone's volumes can be the same box. The one most telling to the zone shows.
---@return table<string, table> volumes { handle, value } by name.
local function getShownVolumes()
    local ranks = {}
    for _, state in pairs(Effects.GetApplied("guardZones")) do
        if type(state.value) == "table" then
            for field, rank in pairs(ROLE_RANKS) do
                local name = state.value[field]
                if name and rank < (ranks[name] or math.huge) then
                    ranks[name] = rank
                end
            end
        end
    end

    local chosen = {}
    for name, volume in pairs(Effects.GetVolumes()) do
        local key = getShapeKey(volume.value)
        local other = chosen[key]
        local rank = ranks[name] or math.huge
        local otherRank = other and (ranks[other] or math.huge)
        if not other or rank < otherRank or (rank == otherRank and name < other) then
            chosen[key] = name
        end
    end

    local volumes = Effects.GetVolumes()
    local shown = {}
    for _, name in pairs(chosen) do
        shown[name] = volumes[name]
    end

    return shown
end

-- The kinds of blockers, with what to call them
local BLOCKER_KINDS <const> = {
    { kind = "navmeshBlockers", label = "Path blocker" },
    { kind = "navmeshVolumes", label = "Path blocking volume" },
    { kind = "scenarioBlockers", label = "Scenario blocker" },
}

--- Gets the shape a blocker covers.
---@param kind string "navmeshBlockers", "navmeshVolumes" or "scenarioBlockers".
---@param value table The blocker, see world_states.lua.
---@return table shape { shape, coords, rotation, scale }
local function getBlockerShape(kind, value)
    if kind == "navmeshBlockers" then
        return {
            shape = "box",
            coords = value.coords,
            rotation = { z = math.deg(value.headingRad) },
            scale = value.size,
        }
    end

    if kind == "navmeshVolumes" then
        return {
            shape = "cylinder",
            coords = value.coords,
            rotation = value.rotation,
            scale = value.scale,
        }
    end

    return {
        shape = "box",
        coords = {
            x = (value.min.x + value.max.x) / 2,
            y = (value.min.y + value.max.y) / 2,
            z = (value.min.z + value.max.z) / 2,
        },
        rotation = { z = 0.0 },
        scale = {
            x = value.max.x - value.min.x,
            y = value.max.y - value.min.y,
            z = value.max.z - value.min.z,
        },
    }
end

--- Gets where an element is: its own position when it has one, else where
--- the world state it comes from teleports to.
---@param kind string The effect kind.
---@param key any The target.
---@param value any Its value in the world states, or as applied.
---@param ownOnly boolean? Whether to leave out the world state's location.
---@return table? coords Nil when it has neither.
local function getElementCoords(kind, key, value, ownOnly)
    if kind == "entitySets" then return EntitySets[key] and EntitySets[key].coords end

    if type(value) == "table" then
        if kind == "volumes" then return (value.parts and value.parts[1] or value).coords end
        if kind == "guardZones" then
            return value.position or getElementCoords("volumes", nil, getTargets("volumes")[value.registrationStart or value.restricted or value.threat])
        end

        if kind == "speedZones" then return { x = value[1], y = value[2], z = value[3] } end
        if kind == "modelHides" then return value.coords end
        if kind == "navmeshBlockers" or kind == "navmeshVolumes" or kind == "scenarioBlockers" then
            return getBlockerShape(kind, value).coords
        end
    end

    local entry = not ownOnly and getEntry(kind, key)
    return entry and entry.location or nil
end

-- How far from a world state's location its changes count for where its label
-- stands, in meters: some change things far away too
local CHANGE_REACH_M <const> = 100.0

-- Where each world state's label stands, by entry, see getChangeCoords
local changeCoords = {}

--- Gets where one of the targets a world state changes is: where MapElements has
--- it, else where the game says.
---@param kind string The effect kind.
---@param key any The target's name or hash in the effects.
---@param target any The target's value in the entry.
---@return table? coords
local function getTargetCoords(kind, key, target)
    local listed = MapElements[kind] and MapElements[kind][States.GetPieceKey(key)]
    return listed and listed[2] or getElementCoords(kind, key, target, true)
end

--- Gets the middle of the places a world state changes, counting only those within
--- reach of its first one.
---@param entry table The entry.
---@return table? coords Nil when it changes nothing with a place.
local function getChangeCenter(entry)
    local anchor = entry.location
    local count = 0
    local sum = { x = 0.0, y = 0.0, z = 0.0 }
    for _, value in ipairs(States.GetValues(entry)) do
        for kind, targets in pairs(States.GetEffects(entry, value)) do
            for key, target in pairs(type(targets) == "table" and targets or {}) do
                local coords = getTargetCoords(kind, key, target)
                anchor = anchor or coords
                if coords and (coords.x - anchor.x) ^ 2 + (coords.y - anchor.y) ^ 2 <= CHANGE_REACH_M * CHANGE_REACH_M then
                    count = count + 1
                    sum.x = sum.x + coords.x
                    sum.y = sum.y + coords.y
                    sum.z = sum.z + coords.z
                end
            end
        end
    end

    if count == 0 then return nil end

    return { x = sum.x / count, y = sum.y / count, z = sum.z / count }
end

--- Gets where a world state's label stands: the middle of its changes near its
--- location, else its location, which is where Teleport puts the player.
---@param entry table The entry.
---@return table? coords Nil when it has neither.
local function getChangeCoords(entry)
    if changeCoords[entry] ~= nil then return changeCoords[entry] or nil end

    local coords = getChangeCenter(entry) or entry.location
    changeCoords[entry] = coords or false
    return coords
end

-- What each layer adds to the shapes and labels, near the player
local COLLECTORS <const> = {
    volumes = function(found, position)
        for _, volume in pairs(getShownVolumes()) do
            local value = volume.value
            local color = getColor(value)
            for _, shape in ipairs(value.parts or { value }) do
                if isInReach(shape.coords, position, math.max(shape.scale.x, shape.scale.y)) then
                    addShape(found, shape, color, position)
                end
            end
        end
    end,
    speedZones = function(found, position)
        for name, state in pairs(Effects.GetApplied("speedZones")) do
            local commandArguments = state.value
            if type(commandArguments) == "table" then
                local coords = {
                    x = commandArguments[1],
                    y = commandArguments[2],
                    z = commandArguments[3],
                }
                if isInReach(coords, position, commandArguments[4]) then
                    local size = commandArguments[4] * 2
                    addShape(found, {
                        shape = "cylinder",
                        coords = coords,
                        rotation = { z = 0.0 },
                        scale = { x = size, y = size, z = 2.0 },
                    }, COLORS.speedZone, position)
                    addLabel(found, coords, ("Speed zone %s, %s m: %s"):format(nameTarget("speedZones", name), commandArguments[4], joinNumbers(commandArguments, 5)), COLORS.speedZone, position)
                end
            end
        end
    end,
    blockers = function(found, position)
        for _, blocker in ipairs(BLOCKER_KINDS) do
            for name, state in pairs(Effects.GetApplied(blocker.kind)) do
                local shape = type(state.value) == "table" and getBlockerShape(blocker.kind, state.value)
                if shape and isInReach(shape.coords, position, math.max(shape.scale.x, shape.scale.y)) then
                    addShape(found, shape, COLORS.blocker, position)
                    addLabel(found, shape.coords, ("%s %s"):format(blocker.label, nameTarget(blocker.kind, name)), COLORS.blocker, position)
                end
            end
        end
    end,
    modelHides = function(found, position)
        for name, state in pairs(Effects.GetApplied("modelHides")) do
            local value = state.value
            if type(value) == "table" and isInReach(value.coords, position, value.radius) then
                local size = value.radius * 2
                addShape(found, {
                    shape = "sphere",
                    coords = value.coords,
                    rotation = { z = 0.0 },
                    scale = { x = size, y = size, z = size },
                }, COLORS.modelHide, position)
                addLabel(found, value.coords, ("Model hide %s: model 0x%08X, %s m"):format(nameTarget("modelHides", name), value.model & 0xFFFFFFFF, value.radius), COLORS.modelHide, position)
            end
        end
    end,
    guardZones = function(found, position)
        for name, state in pairs(Effects.GetApplied("guardZones")) do
            local value = state.value
            local coords = type(value) == "table" and getGuardZoneCoords(value)
            if coords and isInReach(coords, position) then
                local roles = {}
                for _, field in ipairs(GUARD_ZONE_FIELDS) do
                    if value[field] then
                        roles[#roles + 1] = ("%s %s"):format(field, value[field])
                    end
                end

                -- The name, then one role per line
                addLabel(found, coords, ("Guard zone %s:\n%s"):format(nameTarget("guardZones", name), table.concat(roles, "\n")), COLORS.guardZone, position)
            end
        end
    end,
    changed = function(found, position)
        local overrides = Effects.GetOverrides()
        for _, entry in ipairs(WorldStates) do
            local coords = States.IsChanged(overrides, entry) and getChangeCoords(entry)
            if coords and isInReach(coords, position) then
                local value = States.GetValue(overrides, entry)
                local text = entry.options and entry.options[value].label or (value and "On" or "Off")
                addLabel(found, coords, ("%s: %s"):format(entry.label, text), COLORS.changed, position)
            end
        end
    end,
}

--- Adds a section of the list: how many things of a kind the player is in,
--- then each, up to INSIDE_NAMED of them.
---@param lines string[] The lines to add to.
---@param maxChars integer? How long a line can be, MAX_TEXT_CHARS when left out.
---@param singular string What one is called, such as "speed zone".
---@param plural string What more are called.
---@param items string[][] The lines of each thing.
---@param always boolean? Whether it shows when the player is in none.
local function addSection(lines, singular, plural, items, always)
    if #items == 0 and not always then return end

    lines[#lines + 1] = ("In %d %s"):format(#items, #items == 1 and singular or plural)
    for index, itemLines in ipairs(items) do
        if index > INSIDE_NAMED then
            lines[#lines + 1] = ("And %d more"):format(#items - INSIDE_NAMED)
            break
        end

        for _, text in ipairs(itemLines) do
            addWrapped(text, lines)
        end
    end
end

--- Checks whether a point is in any shape of a volume.
---@param value table The volume, see world_states.lua.
---@param position table { x, y, z }
---@return boolean
local function isInVolume(value, position)
    for _, shape in ipairs(value.parts or { value }) do
        if isInside(shape, position) then return true end
    end

    return false
end

--- Sorts the things found by their first line, which names them.
---@param items string[][]
---@return string[][] items
local function sortItems(items)
    table.sort(items, function(first, second)
        return first[1] < second[1]
    end)

    return items
end

--- Lists the volumes the player is in, with what is done to them.
---@param position table { x, y, z }
---@return string[][] items
local function getInsideVolumes(position)
    local items = {}
    for key, volume in pairs(getShownVolumes()) do
        if isInVolume(volume.value, position) then
            items[#items + 1] = describeVolume(key, volume.value, position)
        end
    end

    return sortItems(items)
end

--- Lists the road speed zones the player is in: within their radius, on the
--- ground.
---@param position table { x, y, z }
---@return string[][] items
local function getInsideSpeedZones(position)
    local items = {}
    for name, state in pairs(Effects.GetApplied("speedZones")) do
        local commandArguments = state.value
        if type(commandArguments) == "table" then
            local dx = position.x - commandArguments[1]
            local dy = position.y - commandArguments[2]
            if dx * dx + dy * dy <= commandArguments[4] * commandArguments[4] then
                items[#items + 1] = {
                    ("%s: %s m, %s"):format(nameTarget("speedZones", name), commandArguments[4], joinNumbers(commandArguments, 5)),
                }
            end
        end
    end

    return sortItems(items)
end

--- Lists the guard zones the player is in: in one of their volumes, named by
--- what it is to the zone.
---@param position table { x, y, z }
---@return string[][] items
local function getInsideGuardZones(position)
    local items = {}
    local volumes = Effects.GetVolumes()
    for name, state in pairs(Effects.GetApplied("guardZones")) do
        local value = state.value
        local roles = {}
        for _, field in ipairs(type(value) == "table" and GUARD_ZONE_FIELDS or {}) do
            local volume = value[field] and volumes[value[field]]
            if volume and isInVolume(volume.value, position) then
                roles[#roles + 1] = ("%s (%s)"):format(field, value[field])
            end
        end

        if #roles > 0 then
            items[#items + 1] = {
                ("%s: %s"):format(nameTarget("guardZones", name), table.concat(roles, ", ")),
            }
        end
    end

    return sortItems(items)
end

--- Lists the model hides the player is in: within their radius.
---@param position table { x, y, z }
---@return string[][] items
local function getInsideModelHides(position)
    local items = {}
    for name, state in pairs(Effects.GetApplied("modelHides")) do
        local value = state.value
        if type(value) == "table" and getDistance(value.coords, position) <= value.radius * value.radius then
            items[#items + 1] = {
                ("%s: model 0x%08X, %s m"):format(nameTarget("modelHides", name), value.model & 0xFFFFFFFF, value.radius),
            }
        end
    end

    return sortItems(items)
end

--- Lists the path and scenario blockers the player is in.
---@param position table { x, y, z }
---@return string[][] items
local function getInsideBlockers(position)
    local items = {}
    for _, blocker in ipairs(BLOCKER_KINDS) do
        for name, state in pairs(Effects.GetApplied(blocker.kind)) do
            if type(state.value) == "table" and isInside(getBlockerShape(blocker.kind, state.value), position) then
                items[#items + 1] = {
                    ("%s %s"):format(blocker.label, nameTarget(blocker.kind, name)),
                }
            end
        end
    end

    return sortItems(items)
end

--- Lists what the player is in: the volumes, always first, then the speed
--- zones, guard zones, model hides and blockers there are.
---@param position table { x, y, z }
---@return string[] lines
local function getInsideLines(position)
    local lines = {}
    addSection(lines, "volume", "volumes", getInsideVolumes(position), true)
    addSection(lines, "speed zone", "speed zones", getInsideSpeedZones(position))
    addSection(lines, "guard zone", "guard zones", getInsideGuardZones(position))
    addSection(lines, "model hide", "model hides", getInsideModelHides(position))
    addSection(lines, "blocker", "blockers", getInsideBlockers(position))

    if #lines > MAX_TEXT_LINES then
        local hidden = #lines - MAX_TEXT_LINES + 1
        for index = #lines, MAX_TEXT_LINES, -1 do
            lines[index] = nil
        end

        lines[MAX_TEXT_LINES] = ("And %d more lines"):format(hidden)
    end

    return lines
end

-- ===================================================================
-- Element States
-- ===================================================================

-- What each kind of element is called, in the order they are gathered
local ELEMENT_KINDS <const> = {
    { kind = "ipls", label = "Map piece" },
    { kind = "doors", label = "Door" },
    { kind = "entitySets", label = "Entity set" },
    { kind = "interiorSets", label = "Interior set" },
    { kind = "navmeshes", label = "Navmesh" },
    { kind = "vegModifiers", label = "Vegetation modifier" },
    { kind = "scenarioGroups", label = "Scenario group" },
    { kind = "proxyLights", label = "Proxy lights" },
    { kind = "ambientZones", label = "Ambient zone" },
    { kind = "ambientZoneLists", label = "Ambient zone list" },
    { kind = "staticEmitters", label = "Static emitter" },
    { kind = "cullboxes", label = "Cull box" },
    { kind = "minimapProps", label = "Map icon" },
    { kind = "volumes", label = "Volume" },
    { kind = "guardZones", label = "Guard zone" },
    { kind = "speedZones", label = "Speed zone" },
    { kind = "modelHides", label = "Model hide" },
    { kind = "navmeshBlockers", label = "Path blocker" },
    { kind = "navmeshVolumes", label = "Path blocking volume" },
    { kind = "scenarioBlockers", label = "Scenario blocker" },
}

-- The kinds that only exist while something makes them: off unless this
-- resource made them, as other scripts' can't be read
local MADE_KINDS <const> = {
    volumes = true,
    guardZones = true,
    speedZones = true,
    modelHides = true,
    navmeshBlockers = true,
    navmeshVolumes = true,
    scenarioBlockers = true,
}

-- The kinds the game can tell the state of; the others are as this resource
-- set them, or unknown
local READ_KINDS <const> = {
    ipls = true,
    doors = true,
    entitySets = true,
    interiorSets = true,
    navmeshes = true,
    vegModifiers = true,
    scenarioGroups = true,
    proxyLights = true,
}

-- The game's door states, as text; locked ones count as disabled
local DOOR_STATES <const> = {
    [0] = { text = "Unlocked", on = true },
    [1] = { text = "Locked", on = false },
    [2] = { text = "Locked, Breakable", on = false },
    [3] = { text = "Held Open", on = true },
    [4] = { text = "Held Open", on = true },
}

--- Reads whether an element is on, as the game has it now.
---@param kind string The effect kind.
---@param key any The target.
---@param applied table? What this resource applied to it, { value }.
---@return boolean? on Nil when it can't be told, or isn't loaded.
---@return string? text How it is, such as "On" or "Locked".
local function readElement(kind, key, applied)
    if MADE_KINDS[kind] then
        if applied then return true, "Made" end

        return false, "Not Made"
    end

    local state = Effects.GetState(kind, key)
    if kind == "doors" then
        if type(state) ~= "table" then return nil end
        if not state.registered then return true, "Free" end

        local door = DOOR_STATES[state.state]
        if not door then return nil end

        return door.on, door.text
    end

    if state == nil then
        if READ_KINDS[kind] or not applied then return nil end

        state = applied.value ~= false
    end

    return state == true, state == true and "On" or "Off"
end

--- Gets the applied targets of a kind by hash, so map pieces and doors match
--- whichever way their hashes are written.
---@param kind string The effect kind.
---@return table<any, table> applied { value } by target.
local function getAppliedByKey(kind)
    local byKey = {}
    for target, state in pairs(Effects.GetApplied(kind)) do
        byKey[target] = state
        if math.type(target) == "integer" then
            byKey[target & 0xFFFFFFFF] = state
        end
    end

    return byKey
end

--- Checks whether an element shows in a mode.
---@param mode string The element mode's id.
---@param on boolean? Whether it is on.
---@param applied table? What this resource applied to it.
---@return boolean
local function isElementShown(mode, on, applied)
    if mode == "all" then return true end
    if mode == "changes" then return applied ~= nil end
    if mode == "enabled" then return on == true end

    return on == false
end

--- Adds the elements of one kind that are in reach to a list, once each: the ones
--- MapElements lists, the world states' own and the ones applied now.
---@param near table[] The elements in reach so far.
---@param element table The kind, an entry of ELEMENT_KINDS.
---@param position table The player's position.
local function collectNearOfKind(near, element, position)
    local kind = element.kind
    local applied = getAppliedByKey(kind)
    local listed = MapElements[kind]
    local seen = {}

    --- Adds an element to the near list once, when it is in reach.
    ---@param key any The element's key.
    ---@param name string The element's name.
    ---@param coords table? Where it is.
    local function consider(key, name, coords)
        if seen[key] or not coords or not isInReach(coords, position) then return end

        seen[key] = true
        near[#near + 1] = {
            kind = element,
            key = key,
            name = name,
            coords = coords,
            applied = applied[key],
            distance = getDistance(coords, position),
        }
    end

    --- Adds an element a world state or the game applies, named as MapElements
    --- names it.
    ---@param key any The element's key in the effects.
    ---@param value any Its value.
    local function considerTarget(key, value)
        local normalized = States.GetPieceKey(key)
        local info = listed and listed[normalized]
        consider(normalized, info and info[1] or States.FormatKey(key), getElementCoords(kind, key, value))
    end

    for key, info in pairs(listed or {}) do
        consider(key, info[1], info[2])
    end

    if kind == "entitySets" then
        for key in pairs(EntitySets) do
            consider(key, key, getElementCoords(kind, key))
        end
    end

    for key, value in pairs(getTargets(kind)) do
        considerTarget(key, value)
    end

    for key, state in pairs(Effects.GetApplied(kind)) do
        considerTarget(key, state.value)
    end
end

--- Gets the text of an element's label, with the world state that sets it.
---@param element table The element in reach.
---@param text string What the element is doing.
---@return string label
local function getElementLabel(element, text)
    local label = ("%s %s: %s"):format(element.kind.label, element.name, text)
    local entry = element.applied and getEntry(element.kind.kind, element.key)
    if not entry then return label end

    return ("%s (%s)"):format(label, entry.label)
end

--- Gets the color of an element's label: green on, red off, otherwise unknown.
---@param on boolean? Whether the element is on, nil when that is not known.
---@return table color
local function getElementColor(on)
    if on == true then return COLORS.enabled end
    if on == false then return COLORS.disabled end

    return COLORS.unknown
end

--- Adds the labels of the elements near the player that the element mode
--- shows, nearest first.
---@param found table The shapes and labels found, see collect.
---@param position table The player's position.
local function collectElements(found, position)
    local mode = Inspector.settings.elementMode
    local near = {}
    for _, element in ipairs(ELEMENT_KINDS) do
        collectNearOfKind(near, element, position)
    end

    table.sort(near, function(first, second)
        return first.distance < second.distance
    end)

    local shown = 0
    for _, element in ipairs(near) do
        if shown >= MAX_ELEMENT_LABELS then
            break
        end

        local on, text = readElement(element.kind.kind, element.key, element.applied)
        if text and isElementShown(mode, on, element.applied) then
            shown = shown + 1
            addLabel(found, element.coords, getElementLabel(element, text), getElementColor(on), position)
        end
    end
end

--- Raises the labels that stand at the same spot one above the other, so
--- their text doesn't overlap.
---@param labels table[] The labels, see addLabel.
local function stackLabels(labels)
    local counts = {}
    for _, label in ipairs(labels) do
        local base = label.base
        local spot = ("%d:%d:%d"):format(math.floor(base.x * 2), math.floor(base.y * 2), math.floor(base.z * 2))
        local count = counts[spot] or 0
        counts[spot] = count + 1
        label.coords.z = label.coords.z + count * STACK_HEIGHT
    end
end

--- Works out what the layers and element states that show have near the
--- player, nearest first.
---@param position table The player's position.
---@return table found { shapes, labels }
local function collect(position)
    local found = { shapes = {}, labels = {} }
    for _, layer in ipairs(Inspector.LAYERS) do
        local collector = COLLECTORS[layer.id]
        if Inspector.settings.layers[layer.id] and collector then
            collector(found, position)
        end
    end

    --- Sorts the nearest first.
    ---@param first table A shape.
    ---@param second table Another shape.
    ---@return boolean before Whether first goes before second.
    local function byDistance(first, second)
        return first.distance < second.distance
    end

    table.sort(found.shapes, byDistance)
    table.sort(found.labels, byDistance)
    for index = #found.labels, MAX_LABELS + 1, -1 do
        found.labels[index] = nil
    end

    if Inspector.settings.elementMode ~= "none" then
        collectElements(found, position)
    end

    stackLabels(found.labels)
    return found
end

-- The screen's render id, asked once (see setScreenRenderTarget)
local screenRenderId = nil

--- Points script draws at the screen; call it each frame before drawing. The
--- game shows 2D draws only while the screen's render id is set that frame.
local function setScreenRenderTarget()
    if not screenRenderId then
        local ok, renderId = pcall(Citizen.InvokeNative, 0x52F0982D7FD156B6, Citizen.ResultAsInteger()) -- GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID
        screenRenderId = (ok and math.type(renderId) == "integer" and renderId >= 0) and renderId or 0
    end

    SetTextRenderId(screenRenderId)
end

--- Draws text with a shadow under it, so it reads on any background.
---@param text string
---@param x number Where it starts, or its middle when centered.
---@param y number Its top.
---@param scale number
---@param color table { r, g, b, a }
---@param centered boolean
local function drawText(text, x, y, scale, color, centered)
    -- DisplayText and SetTextColor do nothing on build 1436 and later, so this
    -- draws with their _BG_ versions
    for pass = 1, 2 do
        local shadow = pass == 1
        local offset = shadow and SHADOW_OFFSET or 0.0
        BgSetTextScale(scale, scale)
        if shadow then
            BgSetTextColor(0, 0, 0, color[4])
        else
            BgSetTextColor(color[1], color[2], color[3], color[4])
        end

        SetTextCentre(centered)
        local label = Citizen.InvokeNative(0xFA925AC00EB830B9, 10, "LITERAL_STRING", text, Citizen.ResultAsLong()) -- VAR_STRING
        BgDisplayText(label, x + offset, y + offset)
    end
end

--- Draws the dark backdrop behind some text.
---@param x number Its left.
---@param y number Its top.
---@param width number
---@param height number
local function drawBackdrop(x, y, width, height)
    local padding = BACKDROP_PADDING
    DrawRect(x - padding + (width + padding * 2) / 2, y - padding + (height + padding * 2) / 2, width + padding * 2, height + padding * 2, BACKDROP[1], BACKDROP[2], BACKDROP[3], BACKDROP[4], false, true)
end

--- Gets how wide a label draws: its longest line.
---@param label table The label, see addLabel.
---@return number width
local function getLabelWidth(label)
    local longest = 0
    for _, text in ipairs(label.lines) do
        longest = math.max(longest, #text)
    end

    return longest * LABEL_CHAR_WIDTH
end

--- Moves a label up until it overlaps none of the labels drawn before it. A move
--- only ever goes higher, so this ends even when rounding leaves it touching the
--- label it just passed.
---@param screen table { x, y, width, height } where the label would draw.
---@param drawn table[] Where the earlier labels drew, each { x, y, width, height
--- }.
---@return number y Where the label draws.
local function stackAbove(screen, drawn)
    local gap = BACKDROP_PADDING * 2
    local y = screen.y
    local moved = true
    while moved do
        moved = false
        for _, other in ipairs(drawn) do
            local above = other.y - screen.height - gap
            local besides = math.abs(screen.x - other.x) >= (screen.width + other.width) / 2 + gap
            local apart = y >= other.y + other.height + gap or other.y >= y + screen.height + gap
            if above < y and not besides and not apart then
                y = above
                moved = true
            end
        end
    end

    return y
end

--- Draws a label on a backdrop at a place on screen.
---@param label table The label, see addLabel.
---@param screen table { x, y, width, height } where it draws.
---@param lineHeight number How tall each line is.
local function drawLabel(label, screen, lineHeight)
    drawBackdrop(screen.x - screen.width / 2, screen.y, screen.width, screen.height)
    for index, text in ipairs(label.lines) do
        drawText(text, screen.x, screen.y + (index - 1) * lineHeight, LABEL_SCALE, label.color, true)
    end
end

--- Draws the labels over their points, nearest first, stacking a label above
--- any it overlaps. Each keeps where it drew as screen, nil when off screen.
---@param labels table[] { coords, base, lines, color } each, see addLabel.
local function drawLabels(labels)
    local lineHeight = TEXT_LINE * LABEL_SCALE / TEXT_SCALE
    local drawn = {}
    for _, label in ipairs(labels) do
        local onScreen, x, y = GetScreenCoordFromWorldCoord(label.coords.x, label.coords.y, label.coords.z)
        line(label.base, label.coords, label.color)
        label.screen = nil
        if Effects.IsTrue(onScreen) then
            local width = getLabelWidth(label)
            local half = width / 2 + BACKDROP_PADDING
            local screen = {
                x = math.max(half, math.min(1.0 - half, x)),
                y = y,
                width = width,
                height = #label.lines * lineHeight,
            }
            screen.y = stackAbove(screen, drawn)
            drawn[#drawn + 1] = screen
            label.screen = screen
            drawLabel(label, screen, lineHeight)
        end
    end
end

--- Draws the list of what the player is in, on a backdrop: at the top left,
--- or while a menu shows there, at the top right.
---@param lines string[]
local function drawList(lines)
    if #lines == 0 then return end

    local longest = 0
    for _, text in ipairs(lines) do
        longest = math.max(longest, #text)
    end

    local width = longest * TEXT_CHAR_WIDTH
    local x = Inspector.listRight and 1.0 - TEXT_X - width or TEXT_X
    drawBackdrop(x, TEXT_Y, width, #lines * TEXT_LINE)
    for index, text in ipairs(lines) do
        drawText(text, x, TEXT_Y + (index - 1) * TEXT_LINE, TEXT_SCALE, {
            255,
            255,
            255,
            235,
        }, false)
    end
end

--- Gets the element mode's index in ELEMENT_MODES.
---@return integer index
function Inspector.GetElementModeIndex()
    for index, mode in ipairs(Inspector.ELEMENT_MODES) do
        if mode.id == Inspector.settings.elementMode then return index end
    end

    return 1
end

--- Shows or hides every layer at once; hiding also stops the element states.
---@param shown boolean
function Inspector.SetAll(shown)
    for _, layer in ipairs(Inspector.LAYERS) do
        Inspector.settings.layers[layer.id] = shown
    end

    if not shown then
        Inspector.settings.elementMode = "none"
    end
end

--- Checks whether every layer shows.
---@return boolean
function Inspector.AreAllShown()
    for _, layer in ipairs(Inspector.LAYERS) do
        if not Inspector.settings.layers[layer.id] then return false end
    end

    return true
end

--- Checks whether any layer or the element states show.
---@return boolean
function Inspector.IsShown()
    if Inspector.settings.elementMode ~= "none" then return true end

    for _, shown in pairs(Inspector.settings.layers) do
        if shown then return true end
    end

    return false
end

CreateThread(function()
    local found = { shapes = {}, labels = {} }
    local lines = {}
    local nextCheck = 0
    while true do
        if not Inspector.IsShown() then
            lines = {}
            Inspector.inside = lines
            Inspector.labels = {}
            Wait(HIDDEN_INTERVAL_MS)
        else
            Wait(0)
            if GetGameTimer() >= nextCheck then
                nextCheck = GetGameTimer() + CHECK_MS
                local position = GetEntityCoords(PlayerPedId())
                found = collect(position)
                Inspector.labels = found.labels
                lines = Inspector.settings.layers.volumeList and getInsideLines(position) or {}
                Inspector.inside = lines
                Inspector.listRight = NativeShop.IsOpen()
            end

            -- Point the draws at the screen: the game resets the target every
            -- frame
            setScreenRenderTarget()

            linesLeft = MAX_LINES
            drawLabels(found.labels)

            for _, item in ipairs(found.shapes) do
                if linesLeft <= 0 then
                    break
                end

                drawShape(item.shape, item.color)
            end

            drawList(lines)
        end
    end
end)
