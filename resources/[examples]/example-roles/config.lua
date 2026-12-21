-- The example's settings: its commands, and the roles this server has with their
-- XP, rewards, kit items and prices. The native-roles resource knows none of
-- this: it shows what the example sets

local Config = {
    -- Opens the role cards; "/roles <role id>" opens that role's page
    command = "roles",

    -- Changes a player's XP, ranks, roles, items and money, to try every rule.
    -- Restricted: allow it with
    --   add_ace group.admin command.roles_admin allow
    adminCommand = "roles_admin",

    -- What a player's wallet holds the first time. The wallet and the inventory are
    -- kept in memory and forgotten when the resource stops: a real server charges
    -- its own money and gives its own items instead
    startCash = 100,
    startGold = 20,
    startTokens = 2,
}
ExampleRoles.Config = Config

-- The roles, in the order the cards show. Each has what native-roles shows (style
-- or name, pictures, tiers, rankCount) and what only this example uses: label (its
-- name in the example's texts), xp (what each rank costs: base, plus step for each
-- rank after the first), unlock (the price of a locked role and its card's hint),
-- rewards (by rank: what reaching it gives) and kit (items a rank unlocks: price
-- {} claims it, { cash } or { gold } buys it, tokens takes it with tokens).
-- give is what the example hands out: cash, or an item and a count
Config.roles = {
    -- The game's Trader, with twenty ranks: cash every fifth rank, and a kit item to
    -- claim, buy or take with tokens on the ranks between
    {
        id = "trader",
        style = "trader",
        label = "Trader",
        xp = { base = 1000, step = 250 },
        rankCount = 20,
        rewards = {
            [1] = {
                label = "Arrows",
                icon = { "inventory_items", "ammo_arrow" },
                image = { "award_bundle_ammo_elephant", "award_bundle_ammo_elephant" },
                give = { item = "ammo_arrow", count = 10 },
            },
            [5] = {
                label = "$50",
                icon = { "inventory_items", "folder_kit_keychain" },
                image = { "itemtype_textures", "itemtype_cash" },
                give = { cash = 50 },
            },
            [10] = {
                label = "$100",
                icon = { "inventory_items", "folder_kit_keychain" },
                image = { "itemtype_textures", "itemtype_cash" },
                give = { cash = 100 },
            },
            [15] = {
                label = "$150",
                icon = { "inventory_items", "folder_kit_keychain" },
                image = { "itemtype_textures", "itemtype_cash" },
                give = { cash = 150 },
            },
            [20] = {
                label = "$200",
                icon = { "inventory_items", "folder_kit_keychain" },
                image = { "itemtype_textures", "itemtype_cash" },
                give = { cash = 200 },
            },
        },
        kit = {
            {
                id = "apple",
                rank = 2,
                label = "Apple",
                icon = { "inventory_items", "consumable_apple" },
                image = { "inventory_items", "consumable_apple" },
                price = {},
                give = { item = "consumable_apple", count = 1 },
            },
            {
                id = "bandana",
                rank = 2,
                label = "Bandana",
                icon = { "inventory_items", "kit_bandana" },
                image = { "inventory_items", "kit_bandana" },
                price = { cash = 25 },
                retail = 40,
                give = { item = "kit_bandana", count = 1 },
            },
            {
                id = "lock_breaker",
                rank = 3,
                label = "Lock Breaker",
                icon = { "inventory_items", "consumable_lock_breaker" },
                image = { "inventory_items", "consumable_lock_breaker" },
                tokens = 1,
                give = { item = "consumable_lock_breaker", count = 1 },
            },
            {
                id = "pocket_watch",
                rank = 7,
                label = "Pocket Watch",
                icon = { "inventory_items", "kit_player_pocketwatch" },
                image = { "inventory_items", "kit_player_pocketwatch" },
                price = { gold = 2 },
                tokens = 2,
                give = { item = "kit_player_pocketwatch", count = 1 },
            },
            {
                id = "fire_arrows",
                rank = 12,
                label = "Fire Arrows",
                icon = { "inventory_items", "ammo_arrow_fire" },
                image = { "ammo_season_box_22_tranquilizer", "ammo_season_box_22_tranquilizer" },
                price = { cash = 10 },
                give = { item = "ammo_arrow_fire", count = 5 },
            },
        },
    },

    -- The game's Collector, locked until the player unlocks it with gold from its
    -- card
    {
        id = "collector",
        style = "collector",
        label = "Collector",
        locked = true,
        unlock = {
            price = { gold = 15 },
            hint = "Hold Unlock to become a Collector, or ask an admin.",
        },
        xp = { base = 800, step = 100 },
        rankCount = 10,
        rewards = {
            [3] = {
                label = "Maps",
                icon = { "inventory_items", "folder_maps" },
                image = { "inventory_items", "folder_maps" },
                give = { item = "folder_maps", count = 1 },
            },
        },
        kit = {
            {
                id = "pineapples",
                rank = 1,
                label = "Pineapples",
                icon = { "inventory_items", "consumable_pineapples_can" },
                image = { "inventory_items", "consumable_pineapples_can" },
                price = {},
                give = { item = "consumable_pineapples_can", count = 2 },
            },
            {
                id = "treasure_maps",
                rank = 6,
                label = "Treasure Maps",
                icon = { "inventory_items", "folder_treasure_maps" },
                image = { "inventory_items", "folder_treasure_maps" },
                tokens = 1,
                give = { item = "folder_treasure_maps", count = 1 },
            },
        },
    },

    -- A role of the server's own, with its own name, tiers and a cash unlock
    {
        id = "lawman",
        name = "Lawman",
        label = "Lawman",
        description = "Lawmen keep the peace across the frontier, bringing outlaws to justice for the town's reward.",
        tooltip = "View your Lawman progression",
        image = { "pm_roles_mp_index", "MP_ROLES_OVERVIEW_BOUNTY_HUNTER" },
        badge = { "pm_roles_mp_index", "MP_ROLES_BOUNTY_HUNTER_TIER" },
        tiers = { "Deputy", "Marshal" },
        locked = true,
        unlock = { price = { cash = 50 } },
        xp = { base = 500, step = 0 },
        rankCount = 10,
        rewards = {
            [2] = {
                label = "Notes",
                icon = { "inventory_items", "folder_notes" },
                image = { "inventory_items", "folder_notes" },
                give = { item = "folder_notes", count = 1 },
            },
        },
        kit = {
            {
                id = "handbills",
                rank = 4,
                label = "Handbills",
                icon = { "inventory_items", "folder_handbills" },
                image = { "inventory_items", "folder_handbills" },
                price = { cash = 5 },
                give = { item = "folder_handbills", count = 1 },
            },
        },
    },
}
