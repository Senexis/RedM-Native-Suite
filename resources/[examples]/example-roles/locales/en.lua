-- The roles example's own texts: the lines it sets on the cards and pages, and
-- why the server refused something, shown as the app's tooltip

return {
    -- A role's card once every rank is complete, and the total line of its page
    complete = "Rank {rank} Complete",
    total = "{name} Progress - {xp}/{max}XP",
    totalComplete = "{name} Completed",

    reasons = {
        unknownRole = "This Role isn't available.",
        unknownItem = "This item isn't available.",
        owned = "You already own this item.",
        roleLocked = "Unlock this Role first.",
        rank = "Reach Rank {rank} to unlock this item.",
        noTokens = "This item can't be unlocked with Tokens.",
        tokensOnly = "This item can only be unlocked with Tokens.",
        unlocked = "You already have this Role.",
        noUnlock = "This Role can't be unlocked here.",
        money = "You can't afford this.",
        tokens = "You don't have enough Tokens.",
    },
}
