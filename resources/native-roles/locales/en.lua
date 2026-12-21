-- native-roles' own texts in English. The game's own texts come first (the five
-- roles' names, descriptions and tooltips, the tiers, the kits, the XP lines and
-- the prompts); these are the ones the game words for one role only, or with a
-- number format a script can't fill. {name} is the role's name

return {
    -- The role's page: the title, a tab past the game's six tiers, the kit's heading
    -- for a tier the role names itself, the retail line, and the focused rank's or
    -- item's tooltip
    page = {
        title = "{name} - Rank {rank}",
        tab = "Ranks {first}-{last}",
        kit = "{tier} Kit",
        retail = "{price} Retail",
        progress = "Earn XP to rank up.",
        locked = "Unlocks when you reach {name} Rank {rank}",
        roleLocked = "Unlock the {name} Role first.",
        given = "You earned this reward.",
        notGiven = "This reward is on its way.",
        claimable = "This item is ready to claim.",
        buyable = "Buy this item for {price}.",
    },

    -- A locked role's card, when it has no lockedTooltip
    card = {
        locked = "Unlock the {name} Role to start earning its rewards.",
    },

    -- The prompts: unlocking a role with cash or for free (gold uses the game's
    -- prompt), and a kit item's accept prompt
    prompts = {
        unlock = "Unlock ({price})",
        unlockFree = "Unlock",
        claim = "Claim",
        buy = "Buy ({price})",
    },

    -- A price in gold bars
    gold = "{amount} Gold Bars",

    -- The rank-up toast's title for a role that isn't one of the game's
    toasts = {
        rankUpTitle = "{name} Rank Up",
    },
}
