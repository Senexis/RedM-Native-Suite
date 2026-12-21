-- Mocks of what the game's crafting menu needs: its texts, the items of the
-- example campfire in the item database, item previews, and the CRAFTING app
-- making its state machine when it launches, as the game's app does

local Crafting = {}

-- The crafting menu's texts, as the game has them
local TEXTS <const> = {
    CRAFTING = "Crafting",
    RECIPES = "Recipes",
    CAMP_REC_MAKE = "Craft",
    CAMP_REC_COOK = "Cook",
    CAMP_REC_COOK_MLT = "Cook x~1~",
    CAMP_REC_BREW = "Brew",
    CAMP_REC_QUIT = "Leave",
    CAMP_REC_BATCH = "Change Quantity",
    CAMP_REC_ALL = "Show All",
    CAMP_REC_AVL = "Show Craftable",
    RECIPE = "Recipe",
    INFO = "Effects",
    INGREDIENTS = "Ingredients",
    CRFT_ING_LIST = "~1~ x ~2~",
    CRFT_ING_HAVE = "You can craft ~1~ of this item",
    COOK_ING_HAVE = "You can cook ~1~ of this item",
    BREW_ING_HAVE = "You can brew ~1~ pots of this item",
    BREW_ING_HAVE1 = "You can brew ~1~ pot of this item",
    CRFT_ING_NEED = "~e~You do not have enough ingredients",
    CRFT_ING_MAX = "Carrying ~e~~1~ of ~2~~s~ ~3~",
    CRFT_ING_LOCK = "Recipe not known",
    CRFT_ING_FIRE = "~e~Requires a camp fire to craft",
    CRFT_NO_REC_TIP = "You have no recipes available",
}

-- The items, as { name, label, texture, effects }; an item with effects heals
local ITEMS <const> = {
    { "PROVISION_PRIME_BEEF", "Prime Beef", "provision_meat_prime_beef" },
    { "PROVISION_GAME_MEAT", "Game", "provision_meat_game" },
    { "PROVISION_GAMEY_BIRD_MEAT", "Gamey Bird", "provision_meat_gamey_bird" },
    { "CONSUMABLE_COFFEE_GNDS_REG", "Coffee Grounds", "consumable_coffee_grounds" },
    { "CONSUMABLE_HERB_GINSENG", "Ginseng", "consumable_herb_ginseng" },
    { "CONSUMABLE_HERB_YARROW", "Yarrow", "consumable_herb_yarrow" },
    { "CONSUMABLE_TONIC", "Tonic", "consumable_tonic" },
    { "CONSUMABLE_HERB_BURDOCK_ROOT", "Burdock Root", "consumable_herb_burdock_root" },
    { "PROVISION_BIRD_FEATHER_FLIGHT", "Flight Feather", "provision_feather" },
    { "AMMO_ARROW", "Arrow", "ammo_arrow" },
    { "PROVISION_ANIMAL_FAT", "Animal Fat", "provision_animal_fat" },
    { "CONSUMABLE_HERB_DESERT_SAGE", "Desert Sage", "consumable_herb_desert_sage" },
    { "CONSUMABLE_PRIME_BEEF_COOKED", "Cooked Prime Beef", "consumable_prime_beef_cooked", true },
    { "CONSUMABLE_GAME_MEAT_COOKED", "Cooked Game", "consumable_game_meat_cooked", true },
    { "CONSUMABLE_COFFEE", "Coffee", "consumable_coffee", true },
    { "CONSUMABLE_SPECIAL_TONIC_CRAFTED", "Special Tonic", "consumable_special_tonic", true },
    {
        "CONSUMABLE_SPECIAL_HORSE_STIMULANT_CRAFTED",
        "Special Horse Stimulant",
        "consumable_horse_stimulant",
        true,
    },
    { "CONSUMABLE_SPECIAL_SNAKE_OIL_CRAFTED", "Special Snake Oil", "consumable_snake_oil", true },
    { "AMMO_ARROW_FIRE", "Fire Arrow", "ammo_arrow_fire" },
    { "CONSUMABLE_HERBIVORE_BAIT", "Herbivore Bait", "consumable_herbivore_bait" },
}

--- Installs the crafting mocks: the texts, the items, Mock.previews (one
--- { item, kind } or { stop = true } per call) and the app's state machine.
---@param Mock table The mock, with tests/mocks/lib.lua installed.
function Crafting.Install(Mock)
    local globals = Mock.globals

    for key, text in pairs(TEXTS) do
        globals.AddTextEntry(key, text)
    end

    for _, item in ipairs(ITEMS) do
        Mock.catalogue[item[1]] = {
            label = item[2],
            description = item[2] .. " description",
            dict = "inventory_items",
            texture = item[3],
            kind = "INVENTORY",
            tags = {},
            listTags = {},
            effects = item[4] and { { type = "EFFECT_HEALTH", value = 2, duration = 2 } } or nil,
        }
    end

    Mock.previews = {}
    globals.StartItemPreview = function(item, kind)
        Mock.previews[#Mock.previews + 1] = { item = Mock.u32(item), kind = kind }
    end

    globals.StopItemPreview = function()
        Mock.previews[#Mock.previews + 1] = { stop = true }
    end

    globals.TaskStartScenarioInPlaceHash = function() end
    globals.ClearPedTasks = function() end

    local launchApp = globals.LaunchUiappByHash
    globals.LaunchUiappByHash = function(app)
        local result = launchApp(app)
        if Mock.u32(app) == Mock.u32(Mock.joaat("CRAFTING")) and result == 0 then
            globals.UiStateMachineCreate("CRAFTING", 0)
        end

        return result
    end
end

return Crafting
