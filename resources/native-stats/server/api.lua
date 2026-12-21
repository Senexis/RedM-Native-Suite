-- Native Stats server API, loaded in any resource's server side with:
--     server_script "@native-stats/server/api.lua"
-- It defines the global NativeStats on the server. Each call opens or closes the
-- stats app on the player's client, as the client API does

if NativeStats and NativeStats.__serverApi then return end

NativeStats = { __serverApi = true }

--- Opens the stats app for a player, as NativeStats.Open does on their client.
---@param player integer The player's server id.
---@param options table? page and interrupts, as NativeStats.Open takes them. A
--- refusal shows only in the client's debug mode.
function NativeStats.OpenFor(player, options)
    TriggerClientEvent("native-stats:open", player, options)
end

--- Closes the stats app for a player.
---@param player integer The player's server id, or -1 for every player.
function NativeStats.CloseFor(player)
    TriggerClientEvent("native-stats:close", player)
end
