-- Native Rewards server API, loaded in any resource's server side with:
--     server_script "@native-rewards/server/api.lua"
-- It defines the global NativeRewards on the server. The pass is set on the
-- client side: a server sends what a player has to its own client script, which
-- sets the handles

if NativeRewards and NativeRewards.__serverApi then return end

NativeRewards = { __serverApi = true }

--- Opens the rewards app on a player's screen, on the pass their client has set.
---@param player integer The player's server id.
---@param options table? As the client's NativeRewards.Open takes.
function NativeRewards.OpenFor(player, options)
    TriggerClientEvent("native-rewards:open", player, type(options) == "table" and options or {})
end

--- Closes the rewards app on a player's screen.
---@param player integer The player's server id.
function NativeRewards.CloseFor(player)
    TriggerClientEvent("native-rewards:close", player)
end
