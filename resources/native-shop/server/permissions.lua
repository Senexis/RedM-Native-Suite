-- The server's side of ace permissions: a client asks whether its player has some
-- aces, through the core's own checkAces callback, and gets back the answer for
-- each. It only learns about its own player, and the answer only decides what the
-- shop shows

-- The most aces one check answers
local MAX_ACES <const> = 64

NativeShop.RegisterCallback("checkAces", function(player, aces)
    if type(aces) ~= "table" then return false end

    local answers = {}
    for index, ace in ipairs(aces) do
        if index > MAX_ACES then
            break
        end

        if type(ace) == "string" then
            local result = IsPlayerAceAllowed(tostring(player), ace)
            answers[ace] = result == true or result == 1
        end
    end

    return true, answers
end)

--- Makes a player's shop check its ace permissions again, as after add_principal.
---@param player integer The player's server id, or -1 for every player.
exports("CheckPermissions", function(player)
    TriggerClientEvent(NativeShop.NAME .. ":checkPermissions", player)
end)
