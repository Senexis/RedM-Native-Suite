-- The example's settings: its commands, and the pass this server runs with its
-- dates, XP, rewards and prices. The native-rewards resource knows none of this:
-- it shows what the example sets

local Config = {
    -- Opens the rewards page; "/rewards vip", "/rewards buy" or "/rewards info" opens
    -- a VIP page, and a number opens the page on that rank
    command = "rewards",

    -- Changes a player's XP, rank, VIP track, money and claims, to try every rule.
    -- Restricted: allow it with
    --   add_ace group.admin command.rewards_admin allow
    adminCommand = "rewards_admin",

    -- What a player's wallet holds the first time. The wallet and the inventory are
    -- kept in memory and forgotten when the resource stops: a real server charges
    -- its own money and gives its own items instead
    startCash = 100,
    startGold = 50,

    -- How long the pass has run when the resource starts, and how long it still runs,
    -- in days
    startedDaysAgo = 1,
    endsInDays = 30,

    -- How many days before the pass ends the tile says when it expires
    expiringSoonDays = 2,

    -- How often the tile's countdown is written again, in ms
    tileIntervalMs = 30000,
}
ExampleRewards.Config = Config

-- The pass. name and vipName are what native-rewards shows; xp is what each rank
-- costs (base, plus step for each rank after the first); vipPrice buys the VIP
-- track and skipPrice one rank; ranks has each rank's rewards: free, and vip with
-- up to two. A reward's give is what the example hands out, cash or an item and a
-- count; claim = false hands it out by itself when the rank is reached
Config.pass = {
    name = "Example Pass",
    vipName = "Example VIP Pass",
    vipPrice = { gold = 25 },
    skipPrice = { cash = 5 },
    xp = { base = 500, step = 100 },
    rankCount = 20,
    ranks = {},
}

-- The sample pass's rewards: cash every fifth rank on the free track, arrows on
-- the odd ranks, fire arrows for the VIP track on every rank and a moonshine
-- bundle every fourth
for rank = 1, Config.pass.rankCount do
    local entry = { vip = {} }
    if rank % 5 == 0 then
        entry.free = {
            label = ("$%d"):format(rank),
            icon = { "toasts_mp_generic", "toast_mp_season_reward" },
            claim = false,
            give = { cash = rank },
        }
    elseif rank % 2 == 1 then
        entry.free = {
            label = "Arrows",
            icon = { "inventory_items", "ammo_arrow" },
            image = { "award_bundle_ammo_elephant", "award_bundle_ammo_elephant" },
            retail = 2,
            give = { item = "ammo_arrow", count = 10 },
        }
    end

    entry.vip[1] = {
        label = "Fire Arrows",
        icon = { "inventory_items", "ammo_arrow_fire" },
        image = { "ammo_season_box_22_tranquilizer", "ammo_season_box_22_tranquilizer" },
        retail = 5,
        give = { item = "ammo_arrow_fire", count = 5 },
    }

    if rank % 4 == 0 then
        entry.vip[2] = {
            label = "Moonshine Bundle",
            icon = { "inventory_items", "ammo_arrow_confusion" },
            image = {
                "award_bundle_crafting_moonshine_tier_2",
                "award_bundle_crafting_moonshine_tier_2",
            },
            claim = false,
            give = { item = "moonshine", count = 1 },
        }
    end

    Config.pass.ranks[rank] = entry
end
