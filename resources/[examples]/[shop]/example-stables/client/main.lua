-- A stables: a front desk that leads to horses for sale and to horse provisions.
-- Horses show their stats or their info, switched with the game's own Info prompt;
-- one is sold for gold. Provisions come from the game's item database. Nothing is
-- spawned, as buying only marks the horse as owned. /stables opens it (the command
-- is in config.lua)

local Config <const> = ExampleStables.Config

local HORSES <const> = {
    {
        id = "morgan",
        label = "Morgan",
        price = { cash = 55 },
        tooltip = "A calm horse for everyday riding",
        stats = { speed = 4, acceleration = 4, handling = "Standard" },
        info = { type = "Riding", breed = "Morgan", coat = "Bay", gender = "Male" },
    },
    {
        id = "paint",
        label = "American Paint",
        price = { cash = 140 },
        tooltip = "Quick to turn, with room to grow",
        stats = {
            speed = { 5, capacity = 7 },
            acceleration = { 6, capacity = 8 },
            handling = "Elite",
        },
        info = { type = "Riding", breed = "American Paint", coat = "Overo", gender = "Female" },
    },
    {
        id = "arabian",
        label = "Arabian",
        price = { gold = 12 },
        tooltip = "The fastest horse in the stables, sold for gold",
        stats = {
            speed = { 8, capacity = 10 },
            acceleration = { 8, capacity = 9 },
            handling = "Elite",
        },
        info = { type = "Riding", breed = "Arabian", coat = "White", gender = "Male" },
    },
}

local PROVISIONS <const> = {
    { item = "CONSUMABLE_APPLE", tab = "provisions", price = 0.40 },
    { item = "CONSUMABLE_BEETS", tab = "provisions", price = 0.30 },
    { item = "CONSUMABLE_CARROT", tab = "provisions", price = 0.30 },
    { item = "CONSUMABLE_HAYCUBE", tab = "provisions", price = 0.25 },
    { item = "CONSUMABLE_PEPPERMINT", tab = "provisions", price = 0.50 },
    { item = "CONSUMABLE_CELERY", tab = "provisions", price = 0.30 },
    { item = "CONSUMABLE_SUGARCUBE", tab = "provisions", price = 0.25 },
    { item = "CONSUMABLE_HORSE_STIMULANT", tab = "tonics", price = 1.50 },
    { item = "CONSUMABLE_POTENT_HORSE_STIMULANT", tab = "tonics", price = 3.00 },
    { item = "CONSUMABLE_HORSE_REVIVER", tab = "tonics", price = 5.00 },
    { item = "CONSUMABLE_HORSE_MEDICINE", tab = "tonics", price = 2.00 },
    { item = "CONSUMABLE_POTENT_HORSE_MEDICINE", tab = "tonics", price = 4.00 },
}

local horses = {}
for index, horse in ipairs(HORSES) do
    horses[index] = {
        id = horse.id,
        label = horse.label,
        price = horse.price,
        horseStats = horse.stats,
        horseInfo = horse.info,
        tooltip = horse.tooltip,
        -- The core holds Buy on the gold horse and on cash prices over its limit
        prompts = { select = "Buy" },
        onSelect = function(event)
            event.item:Update({ owned = true, equipped = true, tooltip = "This horse is yours" })
            print(("[ExampleStables] Bought the %s."):format(horse.label))
            return true, "Bought"
        end,
    }
end

-- How many of each provision were bought, by item name
local state = NativeShop.CreateStore({ bought = {} })

local provisions = {}
for index, provision in ipairs(PROVISIONS) do
    state.bought[provision.item] = 0
    provisions[index] = {
        id = provision.item,
        -- Take the name, description, image and effects from the game
        itemDatabase = provision.item,
        tabs = { provision.tab },
        price = { cash = provision.price },
        -- Count provisions rather than marking them as owned, as they are used up
        tooltip = function()
            return NativeShop.GetText("stables.bought", { count = state.bought[provision.item] })
        end,
        prompts = { select = "Buy" },
        onSelect = function()
            state.bought[provision.item] = state.bought[provision.item] + 1
            return true, "Bought"
        end,
    }
end

local store = NativeShop.CreateMenu({
    id = "store",
    title = "STABLES",
    subtitle = "Valentine",
    scene = "menu",
    items = {
        {
            id = "horses",
            label = "Buy Horses",
            description = "Horses in stock today",
            tooltip = "Three horses for sale",
            menu = {
                id = "horses",
                title = "STABLES",
                subtitle = "Horses for Sale",
                scene = "horse",
                items = horses,
            },
        },
        {
            id = "provisions",
            label = "Horse Provisions",
            description = "Food and tonics for your horse",
            tooltip = "Treats and tonics",
            menu = {
                id = "provisions",
                title = "STABLES",
                scene = "effects",
                store = state,
                tabs = {
                    { id = "all", label = "All", all = true },
                    { id = "provisions", label = "Provisions" },
                    { id = "tonics", label = "Tonics" },
                },
                items = provisions,
            },
        },
    },
})

NativeShop.RegisterCommand(Config.command, {
    help = "Opens the stables",
    run = function()
        store:Open({ allowWalking = true, orbitCamera = true })
    end,
})
