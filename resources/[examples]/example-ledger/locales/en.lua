-- The ledger example's own texts: the camp's name, the members who give to it, and
-- the upgrades it can buy, as the story camps' ledger lists them. {amount} is
-- money

return {
    camp = "Horseshoe Overlook",
    carried = "Balance carried over",
    member = {
        you = "You",
        dutch = "Dutch",
        hosea = "Hosea",
        pearson = "Pearson",
        strauss = "Strauss",
    },
    given = {
        cash = "Cash",
        jewelry = "Jewelry",
        pelts = "Pelts",
    },
    upgrade = {
        provisions = {
            title = "Provisions",
            subtitle = "Pearson's Wagon",
            levels = {
                "Basic provisions",
                "Better provisions",
                "Fine provisions",
                "Luxury provisions",
            },
            notes = {
                "Flour, beans & coffee",
                "Some salted meat & tins",
                "Fresh vegetables & spices",
                "Fine wine & tobacco",
            },
        },
        lodging = {
            title = "Lodging",
            levels = {
                "Tents for the girls",
                "A tent for Dutch",
                "A tent for Arthur",
                "Tents for everyone",
            },
            notes = {
                "Dry beds before the rain",
                "Room for a desk & a phonograph",
                "Somewhere to sleep apart",
                "No one sleeps in the open",
            },
        },
        boat = {
            title = "Camp Boat",
            notes = "A rowboat for fishing out on the lake",
        },
        chickens = {
            title = "Chicken Coop",
            notes = "Eggs every morning, & a stew now & then",
        },
        horse = {
            title = "Horse Station",
            notes = "Feed, brushes & a place to tie the horses",
        },
        tools = {
            title = "Leather Working Tools",
            notes = "So we can make our own saddles & satchels",
        },
    },
    notice = {
        bought = "The camp bought {name} for {amount}.",
        broke = "The camp's funds can't cover {amount}.",
        donated = "You gave {amount} to the camp.",
        owned = "The camp already has that.",
    },
}
