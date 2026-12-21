-- The playstyle example's server side: every player's mode in their state bag
-- (Player(source).state.playstyle, replicated to every client), written only here
-- from what the player's client reports. /playstyles lists every player's
-- playstyle, and /playstyle_server switches the player who runs it from the server

-- The modes a client can report
local MODES <const> = {
    offensive = true,
    enabling = true,
    defensive = true,
    disabling = true,
    revoked = true,
}

-- The state bag key
local KEY <const> = "playstyle"

--- Gets a player's mode.
---@param playerId integer|string The player's server id.
---@return string? mode Nil before the player's client reported one.
local function getMode(playerId)
    local player = Player(playerId)
    return player and player.state[KEY] or nil
end

RegisterNetEvent(ExamplePlaystyle.NAME .. ":mode", function(mode)
    local playerId = source
    if not MODES[mode] or getMode(playerId) == mode then return end

    Player(playerId).state:set(KEY, mode, true)
end)

RegisterCommand("playstyles", function()
    for _, playerId in ipairs(GetPlayers()) do
        print(("[ExamplePlaystyle] %s (%s): %s"):format(GetPlayerName(playerId), playerId, getMode(playerId) or "not reported"))
    end
end, false)

RegisterCommand("playstyle_server", function(source, arguments)
    if source == 0 then return end

    local action = arguments[1]
    if action == "defensive" or action == "offensive" then
        TriggerClientEvent(ExamplePlaystyle.NAME .. ":setDefensive", source, action == "defensive", {
            force = arguments[2] == "force",
        })
    elseif action == "revoke" then
        TriggerClientEvent(ExamplePlaystyle.NAME .. ":revoke", source)
    else
        print("[ExamplePlaystyle] /playstyle_server defensive [force] | offensive [force] | revoke")
    end
end, false)
