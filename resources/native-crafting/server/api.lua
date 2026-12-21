-- Native Crafting server API, loaded in any resource's server side with:
--     server_script "@native-crafting/server/api.lua"
-- It defines the global NativeCrafting on the server. Crafts are answered on the
-- client side: a menu the server opens has no onCraft, so a server that decides
-- crafts sends the recipes to its own client script, which opens the menu and asks
-- the server in onCraft

if NativeCrafting and NativeCrafting.__serverApi then return end

NativeCrafting = { __serverApi = true }

--- Opens the crafting menu for a player without onCraft, so every craft is
--- refused: a menu to look at, such as a recipe book.
---@param player integer The player's server id.
---@param options table? The client's Open options, without onCraft.
function NativeCrafting.OpenFor(player, options)
    TriggerClientEvent("native-crafting:open", player, options)
end

--- Closes a player's crafting menu.
---@param player integer The player's server id.
function NativeCrafting.CloseFor(player)
    TriggerClientEvent("native-crafting:close", player)
end
