-- The world states' server side: it keeps the values changed from the
-- defaults and the Map Pieces lists' values, saves them across restarts and
-- sends them to every player. Anyone may get the values; the callbacks that
-- change them need the ace permission in config.lua, are rate limited and are
-- written to the audit log

local States <const> = ExampleWorldStates.States
local Config <const> = ExampleWorldStates.Config

-- The resource KVP key the overrides are saved under
local SAVE_KEY <const> = "overrides"

-- The resource KVP key the Map Pieces lists' values are saved under
local PIECES_KEY <const> = "pieces"

-- The resource KVP key the world mode is saved under
local MODE_KEY <const> = "mode"

-- The world mode whose defaults apply, which the overrides are relative to
local savedMode = GetResourceKvpString(MODE_KEY)
if savedMode and States.MODES[savedMode] then
    States.mode = savedMode
end

--- Loads the saved overrides, dropping any whose entry is gone or whose value
--- doesn't fit it.
---@return table<string, any> overrides The changed values, by entry id.
local function loadOverrides()
    local saved = GetResourceKvpString(SAVE_KEY)
    local ok, values = pcall(json.decode, saved or "{}")
    if not ok or type(values) ~= "table" then return {} end

    local overrides = {}
    for id, value in pairs(values) do
        local entry = States.byId[id]
        if entry and States.IsValid(entry, value) and value ~= States.GetDefault(entry) then
            overrides[id] = value
        end
    end

    return overrides
end

-- The values changed from the defaults, by entry id
local overrides = loadOverrides()

--- Saves the overrides.
local function saveOverrides()
    SetResourceKvp(SAVE_KEY, json.encode(overrides))
end

--- Loads the Map Pieces lists' values, dropping any that don't fit.
---@return table<string, any> pieces The values, by piece id (States.GetPieceId).
local function loadPieces()
    local ok, values = pcall(json.decode, GetResourceKvpString(PIECES_KEY) or "{}")
    if not ok or type(values) ~= "table" then return {} end

    local loaded = {}
    for id, value in pairs(values) do
        local kind = States.ParsePieceId(id)
        if kind and States.IsValidPiece(kind, value) then
            loaded[id] = value
        end
    end

    return loaded
end

-- The Map Pieces lists' values, which win over the world states, by piece id
local pieces = loadPieces()

--- Saves the Map Pieces lists' values.
local function savePieces()
    SetResourceKvp(PIECES_KEY, json.encode(pieces))
end

--- Sends the overrides, the pieces and the world mode to a player or everyone,
--- after a change that touches many of them.
---@param target integer A server id, or -1 for everyone.
local function sendAll(target)
    TriggerClientEvent(ExampleWorldStates.NAME .. ":sync", target, overrides, States.mode, pieces)
end

-- The options of every callback that changes the world: the ace permission,
-- a rate limit per player and the audit log
local CHANGE <const> = {
    ace = Config.permission,
    reason = NativeShop.GetText("main.needsPermission", { permission = Config.permission }),
    rateLimit = Config.rateLimit,
    audit = true,
}

-- Gets the values, for a client that starts
NativeShop.RegisterCallback("sync", function()
    return true, overrides, States.mode, pieces
end)

-- Changes one entry, for everyone
NativeShop.RegisterCallback("set", function(_, id, value)
    local entry = type(id) == "string" and States.byId[id]
    if not entry or not States.IsValid(entry, value) then
        return false, NativeShop.GetText("server.invalid")
    end

    if value == States.GetDefault(entry) then
        value = nil
    end

    overrides[id] = value
    saveOverrides()
    TriggerClientEvent(ExampleWorldStates.NAME .. ":changed", -1, id, value)
    return true
end, CHANGE)

-- Puts every entry back to its default and every piece back to the world
-- states, for everyone
NativeShop.RegisterCallback("reset", function()
    overrides = {}
    pieces = {}
    saveOverrides()
    savePieces()
    sendAll(-1)
    return true
end, CHANGE)

-- Sets one piece over the world states, or leaves it to them again with nil,
-- for everyone
NativeShop.RegisterCallback("piece", function(_, kind, key, value)
    local validKey = math.type(key) == "integer" or type(key) == "string" and #key <= 100
    if type(kind) ~= "string" or not States.pieceValues[kind] or not validKey then
        return false, NativeShop.GetText("server.invalid")
    end
    if value ~= nil and not States.IsValidPiece(kind, value) then
        return false, NativeShop.GetText("server.invalid")
    end

    pieces[States.GetPieceId(kind, key)] = value
    savePieces()
    TriggerClientEvent(ExampleWorldStates.NAME .. ":pieceChanged", -1, kind, key, value)
    return true
end, CHANGE)

-- Opens every building Config.unlockBuildings lists that is closed now, for
-- everyone
NativeShop.RegisterCallback("unlock", function()
    for id, value in pairs(States.GetUnlockChanges(overrides)) do
        local entry = States.byId[id]
        if value == States.GetDefault(entry) then
            value = nil
        end

        overrides[id] = value
    end

    saveOverrides()
    sendAll(-1)
    return true
end, CHANGE)

-- Switches the world mode, which puts every entry back to the new mode's
-- default, for everyone
NativeShop.RegisterCallback("mode", function(_, mode)
    if type(mode) ~= "string" or not States.MODES[mode] then
        return false, NativeShop.GetText("server.invalid")
    end

    States.mode = mode
    SetResourceKvp(MODE_KEY, mode)
    overrides = {}
    pieces = {}
    saveOverrides()
    savePieces()
    sendAll(-1)
    return true
end, CHANGE)
