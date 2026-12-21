-- Native Satchel server API, loaded in any resource's server side with:
--     server_script "@native-satchel/server/api.lua"
-- It defines the global NativeSatchel on the server. The items stay on the client
-- side: a server sends its items to its own client script, which gives them to the
-- satchel

if NativeSatchel and NativeSatchel.__serverApi then return end

NativeSatchel = { __serverApi = true }

--- Opens the satchel for a player, as NativeSatchel.Open does on their client.
--- It gives no result: a failed open only prints a warning in debug mode.
---@param player integer The player's server id.
---@param options table? The client's Open options.
function NativeSatchel.OpenFor(player, options)
    TriggerClientEvent("native-satchel:open", player, options)
end

--- Closes a player's satchel.
---@param player integer The player's server id.
function NativeSatchel.CloseFor(player)
    TriggerClientEvent("native-satchel:close", player)
end
