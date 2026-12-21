-- native-rewards' own texts in English, for the texts a resource leaves unset. The
-- season page's texts come from the game's season data, which RedM doesn't load,
-- so they are written here. {name} is the pass's name, {vipName} its VIP track's
-- and {date} the pass's ends text

return {
    -- The season page: the info link and a page's tab
    page = {
        moreInfo = "{name} Info",
        tab = "Ranks {first}-{last}",
    },

    -- The rewards' prompts, and the purchase page's
    prompts = {
        claim = "Claim",
        skip = "Unlock Rank",
        buyVip = "Buy ~COLOR_VIP~{vipName}~s~",
        buy = "Buy ~COLOR_VIP~{vipName}~s~",
    },

    -- The VIP pages: buying the VIP track, the welcome after buying it, and the pass's
    -- info
    pages = {
        purchase = {
            title = "Purchase {vipName}",
            body = "Purchase the {vipName} to unlock exclusive rewards.",
            text = "All rewards up to your current rank unlock at once. Everything you unlock from now until {date} stays yours after the pass ends.",
        },
        welcome = {
            title = "Welcome",
            body = "Welcome to the {vipName}!",
            text = "Everything you unlock from now until {date} stays yours after the pass ends.",
        },
        info = {
            title = "{name} Info",
            body = "The {name} offers unique rewards for every rank.",
            text = "The {name} is available until {date}. Every reward earned during this time stays yours after the pass ends.",
        },
        noEnd = "the pass ends",
    },

    -- The pause menu's Progress tile while no resource sets it
    tile = {
        none = "There are no active passes.",
    },

    -- The toasts
    toasts = {
        newPass = "The {name} is now available.",
        rankUp = "You reached Rank {rank}.",
    },
}
