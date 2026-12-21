-- The world states as data, shared by the client and the server: each entry's
-- default, what a value means, what it changes and which entries clash

local WorldStates <const> = ExampleWorldStates.WorldStates
local Config <const> = ExampleWorldStates.Config

---@class States
---@field byId table<string, table> Every entry in WorldStates, by id.
---@field byCategory table<string, table[]> Each category's entries, in order.
---@field mode string The world mode in use: "online", "story" or "endless".
local States = {
    byId = {},
    byCategory = {},
    mode = "online",
}
ExampleWorldStates.States = States

-- The world modes, each with the entry field that holds its defaults
States.MODES = {
    online = "default",
    story = "storyDefault",
    endless = "endlessDefault",
}

-- The effect kinds an entry changes for good, as opposed to natives, which run
-- once each time an entry switches side
local TARGET_KINDS <const> = {
    "ipls",
    "navmeshes",
    "entitySets",
    "interiorSets",
    "vegModifiers",
    "scenarioGroups",
    "ambientZones",
    "ambientZoneLists",
    "staticEmitters",
    "cullboxes",
    "proxyLights",
    "minimapProps",
    "doors",
    "navmeshBlockers",
    "navmeshVolumes",
    "scenarioBlockers",
    "volumes",
    "guardZones",
    "speedZones",
    "modelHides",
    "world",
}

States.targetKinds = TARGET_KINDS

-- The kinds the Map Pieces lists can set one target of at a time, over what
-- the world states want, with the values each can have
local PIECE_VALUES <const> = {
    ipls = { true, false },
    doors = { "unlocked", "locked" },
    entitySets = { true, false },
    interiorSets = { true, false },
    navmeshes = { true, false },
    vegModifiers = { true, false },
    scenarioGroups = { true, false },
    proxyLights = { true, false },
    ambientZones = { true, false },
    ambientZoneLists = { true, false },
    staticEmitters = { true, false },
    cullboxes = { true, false },
}

States.pieceValues = PIECE_VALUES

for index, entry in ipairs(WorldStates) do
    entry.index = index
    States.byId[entry.id] = entry

    local list = States.byCategory[entry.category] or {}
    list[#list + 1] = entry
    States.byCategory[entry.category] = list
end

-- Story mode's copy of an online entry, such as a guard zone the story's
-- location script sets up too, says so in its name, so the two rows differ
do
    local onlineLabels = {}
    for _, entry in ipairs(WorldStates) do
        if not entry.story then
            onlineLabels[entry.label] = true
        end
    end

    for _, entry in ipairs(WorldStates) do
        if entry.story and onlineLabels[entry.label] then
            entry.label = entry.label .. " (Story)"
        end
    end
end

--- Gets an entry's default value in the world mode: true or false for a
--- toggle, an option's index for options.
---@param entry table The entry.
---@return boolean|integer value
function States.GetDefault(entry)
    local value = entry[States.MODES[States.mode]]
    if entry.options then return math.type(value) == "integer" and value or 1 end

    return value == true
end

--- Checks whether a value fits an entry: a boolean for a toggle, an option's
--- index for options.
---@param entry table The entry.
---@param value any The value to check.
---@return boolean
function States.IsValid(entry, value)
    if entry.options then
        return math.type(value) == "integer" and value >= 1 and value <= #entry.options
    end

    return type(value) == "boolean"
end

--- Gets an entry's value: its override, or its default without one.
---@param overrides table<string, any> The changed values, by entry id.
---@param entry table The entry.
---@return boolean|integer value
function States.GetValue(overrides, entry)
    local value = overrides[entry.id]
    if value == nil then return States.GetDefault(entry) end

    return value
end

--- Checks whether an entry has a value other than its default.
---@param overrides table<string, any> The changed values, by entry id.
---@param entry table The entry.
---@return boolean
function States.IsChanged(overrides, entry)
    local value = overrides[entry.id]
    return value ~= nil and value ~= States.GetDefault(entry)
end

--- Gets the effects of an entry at a value.
---@param entry table The entry.
---@param value boolean|integer The entry's value.
---@return table effects The effects, by kind; empty when it changes nothing.
function States.GetEffects(entry, value)
    if entry.options then return entry.options[value].effects or {} end
    if value then return entry.on or {} end

    return entry.off or {}
end

--- Gets every value an entry can have.
---@param entry table The entry.
---@return table values The values, in order.
function States.GetValues(entry)
    if not entry.options then return { false, true } end

    local values = {}
    for index = 1, #entry.options do
        values[index] = index
    end

    return values
end

--- Checks whether two effect values do the same, comparing tables field by field.
---@param first any The first value.
---@param second any The second value.
---@return boolean
function States.IsSameValue(first, second)
    if type(first) ~= "table" or type(second) ~= "table" then return first == second end

    for key, value in pairs(first) do
        if second[key] ~= value then return false end
    end

    for key in pairs(second) do
        if first[key] == nil then return false end
    end

    return true
end

--- Calls a function for every target an effects table changes, kind by kind.
---@param effects table The effects of an entry at one value.
---@param callback fun(kind: string, target: any, effect: any) Gets each target's
--- kind, key and effect.
local function forEachTarget(effects, callback)
    for _, kind in ipairs(TARGET_KINDS) do
        for target, effect in pairs(effects[kind] or {}) do
            callback(kind, target, effect)
        end
    end
end

--- Gets the entries of a set in table order.
---@param set table<table, boolean> The entries as keys.
---@return table[] entries
local function getEntriesInOrder(set)
    local list = {}
    for entry in pairs(set) do
        list[#list + 1] = entry
    end

    table.sort(list, function(first, second)
        return first.index < second.index
    end)

    return list
end

-- What every entry can change, as entries and values by kind and target, built
-- the first time a conflict is asked for
local targetIndex = nil

--- Gets the index of what every entry can change, building it the first time.
---@return table index { [kind] = { [target] = { { entry, value } } } }
local function getTargetIndex()
    if targetIndex then return targetIndex end

    targetIndex = {}
    for _, kind in ipairs(TARGET_KINDS) do
        targetIndex[kind] = {}
    end

    for _, entry in ipairs(WorldStates) do
        for _, value in ipairs(States.GetValues(entry)) do
            forEachTarget(States.GetEffects(entry, value), function(kind, target, effect)
                local list = targetIndex[kind][target] or {}
                list[#list + 1] = { entry = entry, value = effect }
                targetIndex[kind][target] = list
            end)
        end
    end

    return targetIndex
end

-- Each entry's conflicts, by entry id, filled the first time each is asked for
local conflicts = {}

--- Gets the entries that can change something an entry changes in another way,
--- in table order. These are the entries it can clash with.
---@param entry table The entry.
---@return table[] entries The other entries.
function States.GetConflicts(entry)
    if conflicts[entry.id] then return conflicts[entry.id] end

    local index = getTargetIndex()
    local found = {}
    for _, value in ipairs(States.GetValues(entry)) do
        forEachTarget(States.GetEffects(entry, value), function(kind, target, effect)
            for _, other in ipairs(index[kind][target]) do
                if other.entry ~= entry and not States.IsSameValue(other.value, effect) then
                    found[other.entry] = true
                end
            end
        end)
    end

    conflicts[entry.id] = getEntriesInOrder(found)
    return conflicts[entry.id]
end

--- Counts a clash between two entries in the list of clashes, adding the pair the
--- first time it is seen.
---@param clashes table[] The clashes found so far, in the order they were found.
---@param clashesByPair table<string, table> The same clashes, by "loser>winner"
--- ids.
---@param winner table The later entry, whose value is kept.
---@param loser table The earlier entry, whose value is overridden.
local function countClash(clashes, clashesByPair, winner, loser)
    local key = loser.id .. ">" .. winner.id
    local clash = clashesByPair[key]
    if not clash then
        clash = { winner = winner, loser = loser, count = 0 }
        clashesByPair[key] = clash
        clashes[#clashes + 1] = clash
    end

    clash.count = clash.count + 1
end

--- Checks whether a later entry's value for a target disagrees with the earlier one
--- that set it. The online script layers its defaults on top of each other on
--- purpose, so it only counts when a changed entry is in the pair.
---@param overrides table<string, any> The changed values, by entry id.
---@param earlier table { value, entry } What an earlier entry set.
---@param entry table The later entry.
---@param value any The later entry's value.
---@return boolean
local function isClash(overrides, earlier, entry, value)
    local changed = States.IsChanged(overrides, entry) or States.IsChanged(overrides, earlier.entry)
    return changed and not States.IsSameValue(earlier.value, value)
end

--- Gets what the entries change at their current values: the value each target
--- ends up with and the entry that sets it, as the later entry wins.
---@param overrides table<string, any> The changed values, by entry id.
---@return table wanted { [kind] = { [target] = { value, entry } } }
---@return table[] clashes { winner, loser, count } for each disagreeing pair.
function States.Resolve(overrides)
    local wanted = {}
    for _, kind in ipairs(TARGET_KINDS) do
        wanted[kind] = {}
    end

    -- Walk the entries in order, so a later one overrides an earlier one
    local clashesByPair = {}
    local clashes = {}
    for _, entry in ipairs(WorldStates) do
        local effects = States.GetEffects(entry, States.GetValue(overrides, entry))
        forEachTarget(effects, function(kind, target, value)
            local earlier = wanted[kind][target]
            if earlier and isClash(overrides, earlier, entry, value) then
                countClash(clashes, clashesByPair, entry, earlier.entry)
            end

            wanted[kind][target] = { value = value, entry = entry }
        end)
    end

    return wanted, clashes
end

--- Gets what Unlock Buildings changes: each Config.unlockBuildings entry at one
--- of its closed values, with the value that opens it.
---@param overrides table<string, any> The changed values, by entry id.
---@return table<string, any> changes The open values, by entry id.
function States.GetUnlockChanges(overrides)
    local changes = {}
    --- Sets an entry to its open value when it holds a closed one.
    ---@param entry table The entry.
    ---@param closed any[] Its closed values.
    ---@param open any Its open value.
    local function consider(entry, closed, open)
        local value = States.GetValue(overrides, entry)
        for _, closedValue in ipairs(closed) do
            if value == closedValue then
                changes[entry.id] = open
                return
            end
        end
    end

    for _, category in ipairs(Config.unlockBuildings.categories) do
        for _, entry in ipairs(States.byCategory[category] or {}) do
            if entry.options then
                local closed = {}
                for index = 2, #entry.options do
                    closed[#closed + 1] = index
                end

                consider(entry, closed, 1)
            else
                consider(entry, { true }, false)
            end
        end
    end

    for _, item in ipairs(Config.unlockBuildings.entries) do
        local entry = States.byId[item.id]
        if entry then
            consider(entry, item.closed, item.open)
        end
    end

    return changes
end

--- Writes a target's name or hash for the menus: hashes always as eight hex
--- digits, such as 0x0A1B2C3D, however the data writes them.
---@param key any The target's name or hash.
---@return string text
function States.FormatKey(key)
    if math.type(key) == "integer" then return ("0x%08X"):format(key & 0xFFFFFFFF) end

    return tostring(key)
end

--- Gets the key a target goes by in the Map Pieces lists: hashes as unsigned
--- numbers, so a hash written either way is the same piece.
---@param key any The target's name or hash.
---@return any key
function States.GetPieceKey(key)
    if math.type(key) == "integer" then return key & 0xFFFFFFFF end

    return key
end

--- Gets the id a piece's value is saved under, such as "ipls:#123" or
--- "scenarioGroups:$name".
---@param kind string The effect kind.
---@param key any The target's name or hash.
---@return string id
function States.GetPieceId(kind, key)
    key = States.GetPieceKey(key)
    if math.type(key) == "integer" then return ("%s:#%d"):format(kind, key) end

    return ("%s:$%s"):format(kind, key)
end

--- Splits a piece's id into its kind and key.
---@param id string The id, see GetPieceId.
---@return string? kind Nil when it isn't a piece's id.
---@return any key
function States.ParsePieceId(id)
    local kind, mark, key = tostring(id):match("^(%w+):([#$])(.+)$")
    if not kind or not PIECE_VALUES[kind] then return nil end
    if mark == "#" then return kind, math.tointeger(tonumber(key)) end

    return kind, key
end

--- Checks whether a value fits a piece: one of its kind's values.
---@param kind string The effect kind.
---@param value any The value.
---@return boolean
function States.IsValidPiece(kind, value)
    for _, allowed in ipairs(PIECE_VALUES[kind] or {}) do
        if value == allowed then return true end
    end

    return false
end

-- The entries that can change each target, by kind and piece key, built the
-- first time they are asked for
local usersIndex = nil

--- Builds the entries that can change each target, by kind and piece key.
---@return table index { [kind] = { [pieceKey] = entries } }
local function buildUsersIndex()
    local index = {}
    for kind, targets in pairs(getTargetIndex()) do
        -- Gather the entries by piece key, so a hash written either way is one piece
        local found = {}
        for target, list in pairs(targets) do
            local pieceKey = States.GetPieceKey(target)
            found[pieceKey] = found[pieceKey] or {}
            for _, use in ipairs(list) do
                found[pieceKey][use.entry] = true
            end
        end

        index[kind] = {}
        for pieceKey, entries in pairs(found) do
            index[kind][pieceKey] = getEntriesInOrder(entries)
        end
    end

    return index
end

--- Gets the world states that can change a target, in table order.
---@param kind string The effect kind.
---@param key any The target's name or hash.
---@return table[] entries Empty when none do.
function States.GetUsers(kind, key)
    usersIndex = usersIndex or buildUsersIndex()
    return usersIndex[kind] and usersIndex[kind][States.GetPieceKey(key)] or {}
end

--- Gets every target of a kind the world states can change, by piece key,
--- with the key the world states write it as.
---@param kind string The effect kind.
---@return table<any, any> targets The world states' key, by piece key.
function States.GetTargets(kind)
    local targets = {}
    for target in pairs(getTargetIndex()[kind] or {}) do
        targets[States.GetPieceKey(target)] = target
    end

    return targets
end
