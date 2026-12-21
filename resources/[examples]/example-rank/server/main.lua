-- The rank example's server side: /rankdemo server sets the player's rank from
-- here with NativeRank.SetFor, and adds XP each time it is asked again. The XP is
-- kept only in memory

-- The XP each rank starts at, as on the client: every rank takes 1,000 XP more
-- than the one before
local TOP_RANK <const> = 20

-- Each player's XP by server id
local xpByPlayer = {}

--- Gets the XP a rank starts at.
---@param rank integer
---@return integer xp
local function getRankXp(rank)
    return 500 * rank * (rank - 1)
end

--- Gets the bar's keys for a total of XP. At the top rank the meter shows full and
--- the header faded, as the client's demos show it.
---@param xp integer The player's total XP.
---@return table keys
local function getKeys(xp)
    local rank = 1
    while rank < TOP_RANK and xp >= getRankXp(rank + 1) do
        rank = rank + 1
    end

    if rank == TOP_RANK then
        return { rank = rank, value = 1, min = 0, max = 1, text = false, dimmed = true }
    end

    return {
        rank = rank,
        value = xp,
        min = getRankXp(rank),
        max = getRankXp(rank + 1),
        text = false,
        dimmed = false,
    }
end

RegisterNetEvent(ExampleRank.NAME .. ":serverDemo", function()
    local player = source
    local xp = xpByPlayer[player]
    xp = xp and xp + 750 or getRankXp(2) + 600
    xpByPlayer[player] = xp

    local ok, problem = NativeRank.SetFor(player, getKeys(xp))
    if not ok then
        print(("[ExampleRank] The server's rank wasn't shown: %s"):format(tostring(problem)))
    end
end)

AddEventHandler("playerDropped", function()
    xpByPlayer[source] = nil
end)
