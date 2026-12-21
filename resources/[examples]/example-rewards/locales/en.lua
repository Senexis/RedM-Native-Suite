-- The rewards example's own texts: the lines it sets on the page and the tile,
-- and why the server refused something, shown on the page

return {
    -- The season page: its title, its tooltip with nothing focused, and the total
    -- line
    title = "{name} - Rank {rank}",
    tooltip = "Earn XP to reach your next reward.",
    total = "{name} Progress - {xp}/{max} XP",
    totalComplete = "{name} Completed",

    -- A rank's line while one of its rewards is focused
    rankComplete = "Rank {rank} Completed",
    rankProgress = "Rank {rank} Progress - {xp}/{max} XP",
    rankLocked = "Rank {rank} Locked",

    -- A reward's tooltip and price line, by what the player has of it
    reward = {
        locked = "Unlocks at Rank {rank}.",
        vip = "Unlocks with the ~COLOR_VIP~{vipName}~s~.",
        claimable = "This reward is ready to claim.",
        claimed = "You claimed this reward.",
        given = "You earned this reward.",
        vipPrice = "{vipName} Reward",
        rankPrice = "Rank {rank}",
    },
    retail = "Retail Price {price}",

    -- The rewards' prompts and the purchase page's
    prompts = {
        buyVip = "Buy ~COLOR_VIP~{vipName}~s~",
        skip = "Unlock Rank ({price})",
    },
    buy = "Buy ~COLOR_VIP~{vipName}~s~ ({price})",

    -- A price in gold bars: ℅ is the game's gold bar icon, as its own gold prices
    -- write it (SHOP_BUY_WITH_GOLD)
    gold = "~COLOR_CASH_GOLD~℅{amount}~s~",

    -- The pause menu's Progress tile
    tile = {
        rank = "Rank {rank}",
        closed = "Closed",
        soon = "Coming Soon",
        vipActive = "The ~COLOR_VIP~{vipName}~s~ is active.",
        vipUpsell = "Purchase the ~COLOR_VIP~{vipName}~s~ to earn even more rewards.",
        expiring = "The {name} ~COLOR_RED~expires in {time}~s~.",
        opensIn = "The {name} opens in {time}.",
        ended = "The {name} has closed.",
    },

    -- Why the server refused something
    reasons = {
        noPass = "No pass is running right now.",
        unknownReward = "This reward isn't available.",
        unknownRank = "That rank doesn't exist.",
        automatic = "This reward is handed out when you reach its rank.",
        claimed = "You already claimed this reward.",
        vip = "This reward needs the VIP track.",
        rank = "Reach Rank {rank} to claim this reward.",
        vipOwned = "You already have the VIP track.",
        rankReached = "You already reached this rank.",
        money = "You can't afford this.",
    },
}
