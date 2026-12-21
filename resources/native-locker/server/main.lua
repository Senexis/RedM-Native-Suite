-- The server's side of lockers it opens: who opened each player's locker, and the
-- "move" callback their client sends when the player asks for a move, which runs
-- that resource's move handler. Nothing moves until the handler moves it
-- (ApplyMovesFor or UpdateWeaponFor), so a modified client can't move weapons the
-- server doesn't allow

local Util <const> = NativeLib.Util
local Server <const> = NativeLib.Server

-- The resource that opened each player's locker, by player
local openers = {}

-- The move handler each resource set, by resource
local handlers = {}

-- What a move may ask for
local ACTIONS <const> = { equip = true, store = true, stow = true }
local SLOTS <const> = { sidearm = true, offhand = true, shoulder = true, back = true }
local PLACES <const> = { locker = true, horse = true, equipped = true }

--- Checks that a move from a client has the shape the locker sends.
---@param move any
---@return boolean
local function isMove(move)
    if type(move) ~= "table" or not ACTIONS[move.action] or move.weapon == nil then return false end
    if move.action == "equip" and not SLOTS[move.slot] then return false end
    if type(move.moves) ~= "table" or #move.moves < 1 or #move.moves > 2 then return false end

    for _, planned in ipairs(move.moves) do
        if type(planned) ~= "table" or planned.id == nil or not PLACES[planned.place] then
            return false
        end
        if planned.place == "equipped" and not SLOTS[planned.slot] then return false end
    end

    return true
end

exports("OpenFor", function(player, definition)
    local caller = GetInvokingResource() or GetCurrentResourceName()
    if type(definition) ~= "table" then
        Util.Warn("OpenFor needs a definition table, so the locker doesn't open:", {
            { "Resource", caller },
        })
        return false
    end

    openers[tonumber(player)] = caller
    TriggerClientEvent(NativeLocker.NAME .. ":open", player, definition)
    return true
end)

exports("CloseFor", function(player)
    TriggerClientEvent(NativeLocker.NAME .. ":close", player)
end)

exports("ApplyMovesFor", function(player, moves)
    TriggerClientEvent(NativeLocker.NAME .. ":applyMoves", player, moves)
end)

exports("UpdateWeaponFor", function(player, id, patch)
    TriggerClientEvent(NativeLocker.NAME .. ":updateWeapon", player, id, patch)
end)

exports("SetMoveHandler", function(handler)
    local caller = GetInvokingResource() or GetCurrentResourceName()
    handlers[caller] = handler or nil
end)

Server.RegisterCallback("move", function(player, move)
    local opener = openers[player]
    if not opener then return false end

    local handler = handlers[opener]
    if not handler then return true end

    local ok, allowed, reason = pcall(handler, player, move)
    if not ok then
        Util.Warn("A weapon locker move handler failed, so the move is refused:", {
            { "Resource", opener },
            { "Error", tostring(allowed) },
        })
        return false
    end

    if allowed == false then return false, reason end
    return true
end, {
    check = function(_, move)
        return isMove(move)
    end,
    rateLimit = { count = 10, perMs = 1000 },
    queue = true,
})

-- Tell the opener when its locker opened or closed, as server events in that
-- resource
RegisterNetEvent(NativeLocker.NAME .. ":opened", function(ok, reason)
    local player = source
    if openers[player] then
        TriggerEvent(NativeLocker.NAME .. ":server:opened", player, ok == true, reason)
        if ok ~= true then
            openers[player] = nil
        end
    end
end)

RegisterNetEvent(NativeLocker.NAME .. ":closed", function(reason)
    local player = source
    if openers[player] then
        openers[player] = nil
        TriggerEvent(NativeLocker.NAME .. ":server:closed", player, reason)
    end
end)

AddEventHandler("playerDropped", function()
    openers[source] = nil
end)

AddEventHandler("onResourceStop", function(resource)
    handlers[resource] = nil
    for player, opener in pairs(openers) do
        if opener == resource then
            openers[player] = nil
            TriggerClientEvent(NativeLocker.NAME .. ":close", player)
        end
    end
end)
