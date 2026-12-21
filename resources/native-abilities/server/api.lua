-- Native Abilities server API, loaded in any resource's server side with:
--     server_script "@native-abilities/server/api.lua"
-- It defines the global NativeAbilities on the server. The cards and slots are set
-- on the client side: a server sends what a player has to its own client script,
-- which sets the handles

if NativeAbilities and NativeAbilities.__serverApi then return end

NativeAbilities = { __serverApi = true }

--- Opens the abilities app on a player's screen, on the cards and slots their
--- client has set.
---@param player integer The player's server id.
---@param options table? As the client's NativeAbilities.Open takes.
function NativeAbilities.OpenFor(player, options)
    TriggerClientEvent("native-abilities:open", player, type(options) == "table" and options or {})
end

--- Closes the abilities app on a player's screen.
---@param player integer The player's server id.
function NativeAbilities.CloseFor(player)
    TriggerClientEvent("native-abilities:close", player)
end
