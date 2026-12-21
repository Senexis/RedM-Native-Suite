-- The server's side: each player's rank, as resources set it with
-- server/api.lua, sent to that player's client and sent again when native-rank
-- starts there. The owner of a rank is the resource that set a key last: its
-- keys from before stay, another resource's go. ClearFor only acts on the
-- caller's own rank

local Util <const> = NativeLib.Util
local Values <const> = NativeRank.Values

-- Each player's rank by server id: { owner, values }
local ranks = {}

--- Gets the resource that invoked the current export.
---@return string resource
local function getCaller()
    local resource = GetInvokingResource()
    if resource == nil or resource == "" then return GetCurrentResourceName() end
    return resource
end

--- Checks that a player is on the server.
---@param player any The server id a resource gave.
---@return integer? player The id as an integer, or nil when nobody has it.
local function getPlayer(player)
    player = tonumber(player)
    if not player or not GetPlayerName(player) then return nil end
    return math.floor(player)
end

--- Checks keys and keeps them as a player's rank, then sends them to their client.
--- The owner's own keys from before stay; another resource's go.
---@param owner string The resource setting them.
---@param player any The player's server id.
---@param patch any The keys it gave.
---@return boolean ok
---@return string? problem
local function apply(owner, player, patch)
    local id = getPlayer(player)
    if not id then return false, "unknownPlayer" end

    local current = ranks[id]
    local checked, problem = Values.Check(patch)
    local merged
    if checked then
        local base = nil
        if current and current.owner == owner then
            base = current.values
        end

        merged, problem = Values.Merge(base, checked)
    end

    if not merged then
        Util.DebugWarn(owner, "A rank's keys are wrong, so the player's bar doesn't change:", {
            { "Player", id },
            { "Problem", problem },
        })
        return false, problem
    end

    ranks[id] = { owner = owner, values = merged }
    TriggerClientEvent(NativeRank.NAME .. ":set", id, owner, merged)
    return true
end

exports("SetFor", function(player, patch)
    return apply(getCaller(), player, patch)
end)

exports("ClearFor", function(player)
    local id = getPlayer(player)
    local owner = getCaller()
    local current = id and ranks[id]
    if not current or current.owner ~= owner then return false end

    ranks[id] = nil
    TriggerClientEvent(NativeRank.NAME .. ":clear", id, owner)
    return true
end)

exports("GetFor", function(player, key)
    local id = getPlayer(player)
    local current = id and ranks[id]
    if not current then return nil end
    if key ~= nil then
        if not Values.IsKey(key) then return nil end
        return Util.Copy(Values.Read(current.values, key))
    end

    local copy = Util.Copy(current.values)
    copy.owner = current.owner
    return copy
end)

-- A client that started native-rank gets its name for the header's default (the
-- client's own GetPlayerName gives a placeholder until the join has synced) and
-- its rank again
RegisterNetEvent(NativeRank.NAME .. ":ready", function()
    local id = source
    TriggerClientEvent(NativeRank.NAME .. ":name", id, GetPlayerName(id))

    local current = ranks[id]
    if current then
        TriggerClientEvent(NativeRank.NAME .. ":set", id, current.owner, current.values)
    end
end)

AddEventHandler("playerDropped", function()
    ranks[source] = nil
end)

-- A resource's ranks go when the resource does
AddEventHandler("onResourceStop", function(resource)
    for id, current in pairs(ranks) do
        if current.owner == resource then
            ranks[id] = nil
            TriggerClientEvent(NativeRank.NAME .. ":clear", id, resource)
        end
    end
end)
