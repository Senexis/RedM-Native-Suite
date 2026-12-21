-- The server half of /locker server: the server keeps each player's weapons,
-- opens the locker with them, and answers every move, moving the weapons it
-- allows. It refuses to store the Varmint Rifle, which stays with the player's
-- horse, and keeps every other move. It plays without the game's sidearm rule
-- and holster, which the client half (/locker) shows

-- Each player's weapons, by player
local weaponsByPlayer = {}

-- Every weapon's footer: the server doesn't follow the filter tab, so each one
-- says what the server does with it
local ANSWERS <const> = "The server answers each move."
local STAYS <const> = "The Varmint Rifle stays with your horse."

--- Gets a player's weapons, making the sample set the first time.
---@param player integer
---@return table[] weapons
local function getWeapons(player)
    if not weaponsByPlayer[player] then
        weaponsByPlayer[player] = {
            {
                id = 1,
                weapon = "WEAPON_REVOLVER_CATTLEMAN",
                place = "equipped",
                slot = "sidearm",
                footer = ANSWERS,
            },
            {
                id = 2,
                weapon = "WEAPON_REVOLVER_DOUBLEACTION",
                place = "equipped",
                slot = "offhand",
                footer = ANSWERS,
            },
            { id = 3, weapon = "WEAPON_RIFLE_VARMINT", place = "horse", footer = STAYS },
            { id = 4, weapon = "WEAPON_SHOTGUN_DOUBLEBARREL", place = "locker", footer = ANSWERS },
            { id = 5, weapon = "WEAPON_BOW_IMPROVED", place = "locker", footer = ANSWERS },
        }
    end

    return weaponsByPlayer[player]
end

NativeLocker.SetMoveHandler(function(player, move)
    if move.weapon == 3 and move.action == "store" then return false, STAYS end

    for _, planned in ipairs(move.moves) do
        for _, weapon in ipairs(getWeapons(player)) do
            if weapon.id == planned.id then
                weapon.place = planned.place
                weapon.slot = planned.slot
            end
        end
    end

    -- The locker moves nothing on its own: move the weapons on the player's screen
    NativeLocker.ApplyMovesFor(player, move.moves)
    return true
end)

RegisterNetEvent(ExampleLocker.NAME .. ":open", function()
    local player = source
    NativeLocker.OpenFor(player, {
        title = "Server Locker",
        weapons = getWeapons(player),
    })
end)

AddEventHandler("playerDropped", function()
    weaponsByPlayer[source] = nil
end)
