-- Native Roles server API, loaded in any resource's server side with:
--     server_script "@native-roles/server/api.lua"
-- It defines the global NativeRoles on the server. The roles are set
-- on the client side: a server sends what a player has to its own client script,
-- which sets the handles

if NativeRoles and NativeRoles.__serverApi then return end

NativeRoles = { __serverApi = true }

--- Opens the role progression app on a player's screen, on the roles their
--- client has set.
---@param player integer The player's server id.
---@param options table? As the client's NativeRoles.Open takes.
function NativeRoles.OpenFor(player, options)
    TriggerClientEvent("native-roles:open", player, type(options) == "table" and options or {})
end

--- Closes the role progression app on a player's screen.
---@param player integer The player's server id.
function NativeRoles.CloseFor(player)
    TriggerClientEvent("native-roles:close", player)
end
