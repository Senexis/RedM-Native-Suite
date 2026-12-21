-- This server's pass rules, which both sides use: what each rank costs in XP, the
-- rank a player's XP reaches, and finding a reward. The server decides with them;
-- the client uses them only to set what native-rewards shows

local Config <const> = ExampleRewards.Config

-- The tracks a rank's rewards are on, with their slots
ExampleRewards.TRACKS = { { "free", 1 }, { "vip", 1 }, { "vip", 2 } }

--- Gets the XP one rank costs.
---@param rank integer The rank, from 1.
---@return integer xp
function ExampleRewards.GetCost(rank)
    local xp = Config.pass.xp
    return xp.base + (xp.step or 0) * (rank - 1)
end

--- Gets the XP that completes every rank up to and including one.
---@param rank integer The rank; 0 for none.
---@return integer xp
function ExampleRewards.GetTotal(rank)
    local total = 0
    for number = 1, rank do
        total = total + ExampleRewards.GetCost(number)
    end

    return total
end

--- Gets the highest rank some XP completes.
---@param xp integer The XP.
---@return integer rank 0 before the first rank is complete.
function ExampleRewards.GetRank(xp)
    local rank = 0
    while rank < Config.pass.rankCount and xp >= ExampleRewards.GetTotal(rank + 1) do
        rank = rank + 1
    end

    return rank
end

--- Gets one of a rank's rewards.
---@param rank integer The rank.
---@param track string "free" or "vip".
---@param slot integer 1, or 2 for the second VIP reward.
---@return table? reward
function ExampleRewards.GetReward(rank, track, slot)
    local entry = Config.pass.ranks[rank]
    if not entry then return nil end
    if track == "free" then return entry.free end
    return entry.vip[slot]
end

--- Gets a reward's id, the key the server keeps its claim under.
---@param rank integer The rank.
---@param track string "free" or "vip".
---@param slot integer 1, or 2 for the second VIP reward.
---@return string id
function ExampleRewards.GetId(rank, track, slot)
    return ("%d_%s_%d"):format(rank, track, slot)
end
