-- The rank bar's keys, one for each field the game's weapon wheel reads: the rank,
-- the meter's value, minimum and maximum, the header's text and whether it shows
-- faded (or its exact alpha). Both sides check them the same way, so the server
-- refuses what a client would. Nothing is worked out from another key: a key left
-- out shows its default

local Text <const> = NativeLib.Text

---@class Values
local Values = {}
NativeRank.Values = Values

-- The keys the bar takes, and what kind of value each is
local KEYS <const> = {
    rank = "rank",
    value = "number",
    min = "number",
    max = "number",
    text = "header",
    dimmed = "boolean",
    alpha = "alpha",
}

-- What each kind of value is, for the problem texts
local KIND_TEXTS <const> = {
    rank = "an integer or a text",
    number = "a number",
    header = "a text or false",
    boolean = "true or false",
    alpha = "a whole number from 0 to 100",
}

-- What a key the resource didn't set shows. The header has none here: without a
-- text it shows the player's name, and false shows the game's "~1~ / ~2~ XP" with
-- the meter's numbers
Values.DEFAULTS = {
    rank = 1,
    value = 0,
    min = 0,
    max = 1,
    dimmed = false,
}

-- What Check gives for a cleared key
Values.CLEARED = { __nativeRankCleared = true }

--- Checks whether a value is the API's marker that clears a key.
---@param value any
---@return boolean
local function isUnset(value)
    return type(value) == "table" and value.__nativeRankUnset == true
end

--- Checks that a value is of a kind a key takes.
---@param kind string The kind: "rank", "number", "header", "boolean" or "alpha".
---@param value any The value.
---@return boolean
local function isKind(kind, value)
    if kind == "number" then return type(value) == "number" and value == value end
    if kind == "rank" then return Text.IsText(value) end
    if kind == "header" then return value == false or Text.IsText(value) end
    if kind == "alpha" then return math.type(value) == "integer" and value >= 0 and value <= 100 end
    return type(value) == "boolean"
end

--- Checks the keys a resource gave.
---@param patch any Key -> new value; the API's unset marker clears a key.
---@return table? checked The checked keys, with false standing for a cleared one,
--- or nil when something is wrong.
---@return string? problem What is wrong.
function Values.Check(patch)
    if type(patch) ~= "table" then return nil, "The rank keys must be a table." end

    local checked = {}
    for key, value in pairs(patch) do
        local kind = KEYS[key]
        if not kind then
            return nil, ("The rank bar has no key %s: it takes rank, value, min, max, text, dimmed and alpha."):format(tostring(key))
        end

        if isUnset(value) then
            checked[key] = Values.CLEARED
        elseif isKind(kind, value) then
            checked[key] = value
        else
            return nil, ("The rank bar's %s must be %s."):format(key, KIND_TEXTS[kind])
        end
    end

    return checked
end

--- Merges checked keys into the keys set before, and checks that the meter's range
--- still holds.
---@param current table? The keys set before, or nil for none.
---@param patch table Checked keys.
---@return table? merged The new keys, or nil when the range doesn't hold.
---@return string? problem What is wrong.
function Values.Merge(current, patch)
    local merged = {}
    for key, value in pairs(current or {}) do
        merged[key] = value
    end

    for key, value in pairs(patch) do
        if value == Values.CLEARED then
            merged[key] = nil
        else
            merged[key] = value
        end
    end

    local min = Values.Read(merged, "min")
    local max = Values.Read(merged, "max")
    if max < min then
        return nil, ("The rank bar's max (%s) is below its min (%s)."):format(max, min)
    end

    return merged
end

--- Reads one key as the bar shows it: its value, or its default.
---@param values table The keys set.
---@param key string The key.
---@return any value
function Values.Read(values, key)
    local value = values[key]
    if value == nil then return Values.DEFAULTS[key] end
    return value
end

--- Checks whether a key is one the bar takes.
---@param key any
---@return boolean
function Values.IsKey(key)
    return KEYS[key] ~= nil
end
