-- The one board on screen: who showed it, its business and its parts.
-- Definitions and updates from consumers are checked and merged here; render.lua
-- writes the parts as the fields the game's panel reads

local Util <const> = NativeLib.Util
local Businesses <const> = NativeBusiness.Businesses
local StewQualities <const> = NativeBusiness.StewQualities
local Flavors <const> = NativeBusiness.Flavors

---@class State
---@field current table? The board on screen: { id, owner, business, parts }.
---@field serial integer The last board id handed out.
local State = {
    current = nil,
    serial = 0,
}
NativeBusiness.State = State

--- Checks that a value is of a kind a key takes.
---@param kind string The kind: "number", "boolean", "threshold", "quality",
--- "flavor", "color" ("low" or "normal") or "visibility" ("shown" or "hidden").
---@param value any The value.
---@return boolean
local function isKind(kind, value)
    if kind == "number" then return type(value) == "number" and value == value end
    if kind == "threshold" then return Businesses.THRESHOLDS[value] == true end
    if kind == "quality" then return type(value) == "string" and StewQualities:HasName(value) end
    if kind == "flavor" then return type(value) == "string" and Flavors:HasName(value) end
    if kind == "color" then return value == "low" or value == "normal" end
    if kind == "visibility" then return value == "shown" or value == "hidden" end
    return type(value) == kind
end

-- The bar keys only some bars take
local ONLY_SOME <const> = { preview = true, threshold = true, track = true }

--- Checks one bar's keys, warning in debug mode about the ones it doesn't take or
--- that hold the wrong kind of value, and dropping them.
---@param owner string The resource that gave the bar.
---@param name string The bar's name, for the warning.
---@param bar table The bar's keys.
---@param extra table<string, true> The bar keys only this bar takes (preview,
--- threshold, track).
---@return table bar The bar without the keys it doesn't take.
local function checkBar(owner, name, bar, extra)
    local checked = {}
    for key, value in pairs(bar) do
        local kind = Businesses.BAR_KEYS[key]
        if not kind or (ONLY_SOME[key] and not extra[key]) then
            Util.DebugWarn(owner, "A bar has a key it doesn't take, so it is left out:", {
                { "Bar", name },
                { "Key", key },
            })
        elseif value ~= false and not isKind(kind, value) then
            Util.DebugWarn(owner, "A bar has a value it can't show, so it is left out:", {
                { "Bar", name },
                { "Key", key },
                { "Value", tostring(value) },
            })
        else
            checked[key] = value
        end
    end

    return checked
end

--- Merges a bar's keys into a board's parts, false setting a key back to empty.
---@param board table The board: { owner, business, parts }.
---@param name string The bar's name.
---@param value any The bar's keys; anything but a table is left out.
local function mergeBar(board, name, value)
    local owner = board.owner
    if type(value) ~= "table" then
        Util.DebugWarn(owner, "A bar must be a table, so it is left out:", {
            { "Bar", name },
        })
        return
    end

    -- Check the keys, then merge them into the bar already on the board
    local bar = board.parts[name] or {}
    local only = Businesses.Get(board.business).bars[name] or {}
    for barKey, barValue in pairs(checkBar(owner, name, value, only)) do
        if barValue == false then
            bar[barKey] = nil
        else
            bar[barKey] = barValue
        end
    end

    board.parts[name] = bar
end

--- Merges one key of a patch into a board's parts: a bar merges its keys (false
--- sets it back to empty), anything else replaces the key (false clears it).
---@param board table The board: { owner, business, parts }.
---@param key string The key's name.
---@param value any The key's new value.
local function mergeKey(board, key, value)
    local kind = Businesses.Get(board.business).keys[key]
    if not kind then
        if key == "business" then return end

        Util.DebugWarn(board.owner, "A board has a key its business doesn't take, so it is left out:", {
            { "Business", board.business },
            { "Key", key },
        })
        return
    end

    if value == false then
        board.parts[key] = nil
    elseif kind == "bar" then
        mergeBar(board, key, value)
    elseif isKind(kind, value) then
        board.parts[key] = value
    else
        Util.DebugWarn(board.owner, "A board has a value it can't show, so it is left out:", {
            { "Business", board.business },
            { "Key", key },
            { "Value", tostring(value) },
        })
    end
end

--- Merges a patch into a board's parts, key by key.
---@param board table The board: { owner, business, parts }.
---@param patch table The keys to change.
function State.MergeParts(board, patch)
    for key, value in pairs(patch) do
        mergeKey(board, key, value)
    end
end

--- Shows a new board, replacing the one on screen.
---@param owner string The resource showing it.
---@param definition table The board's definition.
---@return integer? id The board's id, or nil when the definition has no known
--- business.
function State.Show(owner, definition)
    local name = definition.business
    if not Businesses.Get(name) then
        Util.Warn("A board has no known business, so it doesn't show:", {
            { "Resource", owner },
            { "Business", tostring(name) },
            { "Businesses", table.concat(Businesses.GetNames(), ", ") },
        })
        return nil
    end

    local previous = State.current
    State.serial = State.serial + 1
    local board = {
        id = State.serial,
        owner = owner,
        business = name,
        parts = {},
    }

    State.MergeParts(board, definition)
    State.current = board

    if previous and previous.owner ~= owner then
        TriggerEvent(NativeBusiness.NAME .. ":replaced", previous.owner, owner)
    end

    NativeBusiness.Render.Show(board)
    TriggerEvent(NativeBusiness.NAME .. ":shown", owner, name)
    return board.id
end

--- Gets the board on screen when it has an id.
---@param id integer The board's id.
---@return table? board Nil when that board was hidden or replaced.
function State.Get(id)
    local board = State.current
    if board and board.id == id then return board end
    return nil
end

--- Merges parts into the board on screen and writes what changed.
---@param id integer The board's id.
---@param patch table The keys to change.
---@return boolean ok False when that board was hidden or replaced.
function State.Update(id, patch)
    local board = State.Get(id)
    if not board then return false end

    State.MergeParts(board, patch)
    NativeBusiness.Render.Apply(board)
    return true
end

--- Hides the board on screen.
---@param id integer? The board's id; nil hides whatever board is on screen.
---@return boolean ok False when that board was already hidden or replaced.
function State.Hide(id)
    local board = State.current
    if not board or (id ~= nil and board.id ~= id) then return false end

    State.current = nil
    NativeBusiness.Render.Hide(board)
    TriggerEvent(NativeBusiness.NAME .. ":hidden", board.owner)
    return true
end

--- Hides the board on screen when a resource owns it.
---@param owner string The resource's name.
---@return boolean ok False when that resource has no board on screen.
function State.HideOwnedBy(owner)
    local board = State.current
    if not board or board.owner ~= owner then return false end
    return State.Hide(board.id)
end
