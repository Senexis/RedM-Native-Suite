-- The crafting example: a campfire with a recipe of every kind (cooking with a
-- batch, a recipe with two variants, brewing up to a max, tonics with the core
-- preview, one for the horse, a locked recipe, ammo that makes several, one that
-- needs a fire) and crafts that take a moment with the player kneeling. The menu
-- shows only the keys set here: the example keeps the player's items, works out
-- from them what each recipe shows (craftable, how many crafts, each ingredient's
-- count and whether it is enough, at its max), and sets it again after every
-- craft. Only the public API is used: NativeCrafting from
-- @native-crafting/client/api.lua and the library's Text for the example's texts

local Text <const> = NativeLib.Text
local Config <const> = ExampleCrafting.Config
local GameText <const> = NativeCrafting.GetGameText

-- What the player starts with, by item id
local START_INVENTORY <const> = {
    prime_beef = 4,
    game_meat = 1,
    bird_meat = 3,
    coffee_grounds = 3,
    coffee = 4,
    ginseng = 2,
    yarrow = 1,
    tonic = 1,
    burdock = 2,
    feather = 6,
    arrow = 3,
    animal_fat = 1,
    sage = 1,
}

-- The game items the ids stand for
local ITEMS <const> = {
    prime_beef = "PROVISION_PRIME_BEEF",
    game_meat = "PROVISION_GAME_MEAT",
    bird_meat = "PROVISION_GAMEY_BIRD_MEAT",
    coffee_grounds = "CONSUMABLE_COFFEE_GNDS_REG",
    ginseng = "CONSUMABLE_HERB_GINSENG",
    yarrow = "CONSUMABLE_HERB_YARROW",
    tonic = "CONSUMABLE_TONIC",
    burdock = "CONSUMABLE_HERB_BURDOCK_ROOT",
    feather = "PROVISION_BIRD_FEATHER_FLIGHT",
    arrow = "AMMO_ARROW",
    animal_fat = "PROVISION_ANIMAL_FAT",
    sage = "CONSUMABLE_HERB_DESERT_SAGE",
}

-- The most crafts the tip ever counts, for recipes with no ingredients and no max
local MAX_CRAFTS <const> = 999

-- The player's items now, and whether the next craft fails
local inventory = {}
local failNext = false

--- Gives every item back.
local function reset()
    inventory = {}
    for item, count in pairs(START_INVENTORY) do
        inventory[item] = count
    end
end

reset()

--- Makes an ingredient of one of the example's items.
---@param item string The item's id.
---@param count integer How many one craft takes.
---@return table ingredient
local function ingredient(item, count)
    return { item = item, count = count, itemDatabase = ITEMS[item] }
end

--- Gets the campfire's recipes.
---@param fire boolean Whether a fire burns: without one, fire arrows can't be
--- made.
---@return table[] recipes
local function getRecipes(fire)
    return {
        -- Provisions: cooking with a batch of up to 3, and a recipe with two variants
        {
            id = "prime_beef_cooked",
            itemDatabase = "CONSUMABLE_PRIME_BEEF_COOKED",
            category = "provisions",
            verb = "cook",
            batch = 3,
            ingredients = { ingredient("prime_beef", 1) },
        },
        {
            id = "game_meat_cooked",
            itemDatabase = "CONSUMABLE_GAME_MEAT_COOKED",
            category = "provisions",
            verb = "cook",
            variants = {
                { ingredient("game_meat", 1) },
                { ingredient("bird_meat", 2) },
            },
        },
        {
            id = "coffee",
            itemDatabase = "CONSUMABLE_COFFEE",
            category = "provisions",
            verb = "brew",
            max = 5,
            ingredients = { ingredient("coffee_grounds", 1) },
        },

        -- Tonics: the core preview, one for the horse, and a recipe not known yet
        {
            id = "special_tonic",
            itemDatabase = "CONSUMABLE_SPECIAL_TONIC_CRAFTED",
            category = "tonics",
            overpower = true,
            ingredients = {
                ingredient("tonic", 1),
                ingredient("ginseng", 1),
                ingredient("yarrow", 1),
            },
        },
        {
            id = "horse_stimulant",
            itemDatabase = "CONSUMABLE_SPECIAL_HORSE_STIMULANT_CRAFTED",
            category = "tonics",
            preview = "horse",
            ingredients = { ingredient("burdock", 2) },
        },
        {
            id = "snake_oil",
            itemDatabase = "CONSUMABLE_SPECIAL_SNAKE_OIL_CRAFTED",
            category = "tonics",
            locked = true,
            ingredients = { ingredient("sage", 1), ingredient("tonic", 1) },
        },

        -- Ammo: arrows by the five, and fire arrows that need a fire
        {
            id = "arrow",
            itemDatabase = "AMMO_ARROW",
            category = "ammo",
            amount = 5,
            ingredients = { ingredient("feather", 2) },
        },
        {
            id = "fire_arrow",
            itemDatabase = "AMMO_ARROW_FIRE",
            category = "ammo",
            disabled = not fire and GameText("CRFT_ING_FIRE") or nil,
            ingredients = { ingredient("arrow", 1), ingredient("animal_fat", 1) },
        },

        -- Hunting
        {
            id = "herbivore_bait",
            itemDatabase = "CONSUMABLE_HERBIVORE_BAIT",
            category = "hunting",
            ingredients = { ingredient("sage", 1), ingredient("burdock", 1) },
        },
    }
end

--- Gets how many of an item the player has.
---@param item string
---@return integer
local function getCount(item)
    return inventory[item] or 0
end

--- Gets the keys a recipe shows for the player's items now: craftability, craft
--- count, max and each ingredient's count.
---@param recipe table The recipe, as getRecipes gives it.
---@param variant integer? The variant whose ingredients count; 1 by default.
---@return table keys
local function getKeys(recipe, variant)
    local lists = recipe.variants or { recipe.ingredients or {} }
    local crafts = MAX_CRAFTS
    local current = lists[variant or 1] or lists[1]
    for _, entry in ipairs(current) do
        crafts = math.min(crafts, getCount(entry.item) // entry.count)
    end

    -- Every variant's ingredients show the player's counts
    local shown = {}
    for index, list in ipairs(lists) do
        shown[index] = {}
        for position, entry in ipairs(list) do
            local have = getCount(entry.item)
            shown[index][position] = {
                item = entry.item,
                count = entry.count,
                itemDatabase = entry.itemDatabase,
                have = have,
                enough = have >= entry.count,
            }
        end
    end

    local carrying = getCount(recipe.item or recipe.id)
    local full = false
    if recipe.max then
        local room = math.max(recipe.max - carrying, 0) // (recipe.amount or 1)
        full = room == 0
        crafts = math.min(crafts, room)
    end

    local keys = {
        crafts = crafts,
        craftable = crafts > 0 and not recipe.locked and recipe.disabled == nil,
        full = full,
        carrying = carrying,
    }

    if recipe.variants then
        keys.variants = shown
    else
        keys.ingredients = shown[1]
    end

    return keys
end

--- Gets the campfire's recipes with the keys for the player's items now.
---@param fire boolean Whether a fire burns.
---@return table[] recipes
local function getShownRecipes(fire)
    local recipes = getRecipes(fire)
    for _, recipe in ipairs(recipes) do
        for key, value in pairs(getKeys(recipe)) do
            recipe[key] = value
        end
    end

    return recipes
end

-- The game's filter tabs, in its order
local CATEGORIES <const> = { "provisions", "tonics", "ammo", "weapons", "hunting", "horse_care" }

--- Gets the tabs the campfire shows: only those with a recipe, as the game shows
--- all six.
---@param recipes table[]
---@return string[] categories
local function getCategories(recipes)
    local used = {}
    for _, recipe in ipairs(recipes) do
        used[recipe.category or "provisions"] = true
    end

    local categories = {}
    for _, id in ipairs(CATEGORIES) do
        if used[id] then
            categories[#categories + 1] = id
        end
    end

    return categories
end

-- Whether the open campfire has a fire, for its recipes' keys
local burning = true

--- Sets every recipe's keys again for the player's items now, keeping each recipe's
--- variant.
---@param variants table? Recipe id -> the variant the player is on.
local function showInventory(variants)
    for _, definition in ipairs(getRecipes(burning)) do
        local recipe = NativeCrafting.GetRecipe(definition.id)
        if recipe then
            recipe:Update(getKeys(definition, variants and variants[definition.id]))
        end
    end
end

--- Plays the craft: the player kneels for a moment.
local function playCraft()
    local ped = PlayerPedId()
    TaskStartScenarioInPlaceHash(ped, `WORLD_HUMAN_CROUCH_INSPECT`, -1, true, 0, -1.0, false)
    Wait(Config.craftMs)
    ClearPedTasks(ped)
end

--- Crafts: kneels, then takes the ingredients and gives what was made, or fails
--- when asked to.
---@param craft table The craft, as onCraft gets it.
---@return boolean ok
---@return any reason
local function onCraft(craft)
    playCraft()
    if failNext then
        failNext = false
        return false, Text.GetText("fireOut")
    end

    for _, total in ipairs(craft.ingredients) do
        inventory[total.item] = (inventory[total.item] or 0) - total.count
    end

    inventory[craft.item] = (inventory[craft.item] or 0) + craft.amount
    showInventory({ [craft.recipe.id] = craft.variant })
    return true
end

--- Opens the campfire.
---@param fire boolean Whether a fire burns.
local function open(fire)
    -- Already open: our own campfire takes the new recipes in place, as for nofire
    burning = fire
    if NativeCrafting.IsOpen() then
        if NativeCrafting.SetRecipes(getShownRecipes(fire)) then return end

        print("[ExampleCrafting] The campfire didn't open: another resource's crafting menu is open.")
        return
    end

    local recipes = getShownRecipes(fire)
    local ok, reason = NativeCrafting.Open({
        title = Text.GetText("title"),
        recipes = recipes,
        categories = getCategories(recipes),
        onCraft = onCraft,
    })
    if not ok then
        print(("[ExampleCrafting] The campfire didn't open: %s"):format(tostring(reason)))
    end
end

RegisterCommand(Config.command, function(_, arguments)
    local option = arguments[1]
    if option == "reset" then
        reset()
        if NativeCrafting.IsOpen() then
            showInventory()
        end

        return
    end

    if option == "fail" then
        failNext = true
        return
    end

    CreateThread(function()
        open(option ~= "nofire")
    end)
end, false)

-- Another variant shows other ingredients: set what they allow
NativeCrafting.AddEventHandler("variant", function(event)
    local definition = nil
    for _, entry in ipairs(getRecipes(burning)) do
        if entry.id == event.recipe.id then
            definition = entry
        end
    end

    if definition then
        event.recipe:Update(getKeys(definition, event.variant))
    end
end)

-- Tell the player what they made
NativeCrafting.AddEventHandler("crafted", function(event)
    print(("[ExampleCrafting] Made %d of %s."):format(event.amount, event.item))
end)
