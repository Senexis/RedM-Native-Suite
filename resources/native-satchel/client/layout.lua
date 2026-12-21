-- The game's own satchel layout: its tabs and its folders, which native-satchel
-- shows unless a resource changes them. These are the game's, not settings

local GameText <const> = NativeLib.Text.GetGameText

---@class SatchelLayout
---@field CATEGORIES table[] The game's tabs, as NativeSatchel.AddCategory takes
--- them.
---@field FOLDERS table[] The game's folders, as NativeSatchel.AddFolder takes
--- them.
local Layout = {}
NativeSatchel.Layout = Layout

-- The tabs, in order (the game shows at most 11 of those an open's inventories
-- have). Each belongs to one inventory and shows its Recent items (show =
-- "recent"), all its items (show = "all"), or the items and folders of its own
-- category. The icons are satchel_textures textures; the texts are the game's,
-- known by hash only, the description showing while no item or folder is focused;
-- tags are item database tags that put an item in the category; slots is the
-- satchel's capacity, with the rest of the last row locked. Resources add their
-- own with NativeSatchel.AddCategory
Layout.CATEGORIES = {
    -- The player's satchel
    {
        id = "recent",
        inventory = "player",
        show = "recent",
        icon = "satchel_nav_all",
        title = GameText(0x504364F1),
        description = GameText(0x4E6F9F15),
    },
    {
        id = "provisions",
        inventory = "player",
        icon = "satchel_nav_provisions",
        title = GameText(0x3B1DCCD8),
        description = GameText(0x058002A1),
        tags = { "CI_TAG_CATEGORY_PROVISION" },
    },
    {
        id = "remedies",
        inventory = "player",
        icon = "satchel_nav_remedies",
        title = GameText(0x855B3FAE),
        description = GameText(0x176ABFC5),
        tags = { "CI_TAG_CATEGORY_REMEDY" },
    },
    {
        id = "ingredients",
        inventory = "player",
        icon = "satchel_nav_ingredients",
        title = GameText(0x3268E974),
        description = GameText(0x5A0CC2DE),
        tags = { "CI_TAG_CATEGORY_INGREDIENT" },
    },
    {
        id = "materials",
        inventory = "player",
        icon = "satchel_nav_materials",
        title = GameText(0xEB0408D2),
        description = GameText(0x9AF912F2),
        tags = { "CI_TAG_CATEGORY_MATERIAL", "CI_TAG_CATEGORY_HORSE_CARGO" },
    },
    {
        id = "kit",
        inventory = "player",
        icon = "satchel_nav_kit",
        title = GameText(0x7A0D8994),
        description = GameText(0xA1DF90FC),
        tags = { "CI_TAG_CATEGORY_KIT" },
    },
    {
        id = "valuables",
        inventory = "player",
        icon = "satchel_nav_valuables",
        title = GameText(0xFA827B50),
        description = GameText(0x3A9E6C4A),
        tags = { "CI_TAG_CATEGORY_VALUABLE" },
    },
    {
        id = "documents",
        inventory = "player",
        icon = "satchel_nav_documents",
        title = GameText(0xFDD0A576),
        description = GameText(0xE7055490),
        tags = { "CI_TAG_CATEGORY_DOCUMENT" },
    },

    -- Other inventories, each one tab with everything in it
    {
        id = "horse",
        inventory = "horse",
        show = "all",
        icon = "satchel_nav_horse",
        title = GameText(0x0FA40D69),
        description = GameText(0xB8507365),
    },
    {
        id = "wagon",
        inventory = "wagon",
        show = "all",
        icon = "satchel_nav_horse",
        title = GameText(0x27D39FA4),
        description = GameText(0x90388FC6),
    },
    {
        id = "donations",
        inventory = "donations",
        show = "all",
        icon = "satchel_nav_donate",
        title = GameText(0x61FAAEA1),
        description = GameText(0x0552C91D),
    },
    {
        id = "send",
        inventory = "send",
        show = "all",
        icon = "satchel_nav_send",
        title = GameText(0xBFC37FEE),
        description = GameText(0x3BB66DA9),
    },
    {
        id = "sell",
        inventory = "sell",
        show = "all",
        icon = "satchel_nav_sell",
        title = GameText(0xF6614C1F),
        description = GameText(0x11352E60),
    },
}

--- Makes one of the game's folders: its texts are its tag's, and the tag puts items
--- in it.
---@param id string The folder's id.
---@param category string The category it shows in.
---@param tag string Its item database tag, which is also its text key.
---@param dict string Its image's texture dictionary.
---@param texture string Its image.
---@return table folder
local function folder(id, category, tag, dict, texture)
    return {
        id = id,
        category = category,
        label = GameText(tag),
        description = GameText(tag .. "_DESC"),
        image = { dict, texture },
        tags = { tag },
    }
end

-- The folders: tiles that open into a list, for items of one category. A folder
-- shows once it holds its minItems items. Resources add their own with
-- NativeSatchel.AddFolder
Layout.FOLDERS = {
    folder("books", "documents", "CI_TAG_FOLDER_BOOKS", "inventory_items", "folder_books"),
    folder("bounty_posters", "documents", "CI_TAG_FOLDER_BOUNTY_POSTERS", "inventory_items", "folder_bounty_posters"),
    folder("business_cards", "documents", "CI_TAG_FOLDER_BUSINESS_CARDS", "inventory_items", "folder_business_cards"),
    folder("collector_maps", "documents", "CI_TAG_FOLDER_COLLECTOR_MAPS", "inventory_items", "folder_maps"),
    folder("dinosaur_notes", "documents", "CI_TAG_FOLDER_DINOSAUR_NOTES", "inventory_items", "folder_dinosaur_notes"),
    folder("drawings", "documents", "CI_TAG_FOLDER_DRAWINGS", "inventory_items", "folder_drawings"),
    folder("handbills", "documents", "CI_TAG_FOLDER_HANDBILLS", "inventory_items", "folder_handbills"),
    folder("invitations", "documents", "CI_TAG_FOLDER_INVITATIONS", "inventory_items", "folder_invitations"),
    folder("kit_keepsakes", "documents", "CI_TAG_FOLDER_KIT_KEEPSAKES", "inventory_items", "folder_kit_keepsakes"),
    folder("kit_keychain", "documents", "CI_TAG_FOLDER_KIT_KEYCHAIN", "inventory_items", "folder_kit_keychain"),
    folder("kit_watches", "documents", "CI_TAG_FOLDER_KIT_WATCHES", "inventory_items", "provision_folder_watches"),
    folder("letters", "documents", "CI_TAG_FOLDER_LETTERS", "inventory_items", "folder_letters"),
    folder("maps", "documents", "CI_TAG_FOLDER_MAPS", "inventory_items", "folder_maps"),
    folder("masks", "documents", "CI_TAG_FOLDER_MASKS", "inventory_items", "kit_bandana"),
    folder("newspaper_scraps", "documents", "CI_TAG_FOLDER_NEWSPAPER_SCRAPS", "inventory_items", "folder_newspaper_scraps"),
    folder("newspapers", "documents", "CI_TAG_FOLDER_NEWSPAPERS", "inventory_items", "folder_newspapers"),
    folder("notes", "documents", "CI_TAG_FOLDER_NOTES", "inventory_items", "folder_notes"),
    folder("photographs", "documents", "CI_TAG_FOLDER_PHOTOGRAPHS", "inventory_items", "folder_photographs"),
    folder("rock_carving_notes", "documents", "CI_TAG_FOLDER_ROCK_CARVING_NOTES", "inventory_items", "folder_maps"),
    folder("taxidermist_orders", "documents", "CI_TAG_FOLDER_TAXIDERMIST_ORDERS", "inventory_items", "folder_taxidermist_orders"),
    folder("telegrams", "documents", "CI_TAG_MISSION_DROP_ENABLED", "inventory_items_mp", "folder_letters_cloud"),
    folder("treasure_maps", "documents", "CI_TAG_FOLDER_TREASURE_MAPS", "inventory_items", "folder_treasure_maps"),
    folder("watch", "documents", "CI_TAG_FOLDER_WATCH", "inventory_items", "kit_player_pocketwatch"),
    folder("big_game", "provisions", "CI_TAG_FOLDER_BIG_GAME", "inventory_items", "consumable_meat_big_game_cooked"),
    folder("crustacean", "provisions", "CI_TAG_FOLDER_CRUSTACEAN", "inventory_items", "consumable_meat_crustacean_cooked"),
    folder("exotic_bird", "provisions", "CI_TAG_FOLDER_EXOTIC_BIRD", "inventory_items", "consumable_meat_exotic_bird_cooked"),
    folder("flakey_fish", "provisions", "CI_TAG_FOLDER_FLAKEY_FISH", "inventory_items", "consumable_meat_flakey_fish_cooked"),
    folder("game", "provisions", "CI_TAG_FOLDER_GAME", "inventory_items", "consumable_meat_game_cooked"),
    folder("gamey_bird", "provisions", "CI_TAG_FOLDER_GAMEY_BIRD", "inventory_items", "consumable_meat_gamey_bird_cooked"),
    folder("gristly_mutton", "provisions", "CI_TAG_FOLDER_GRISTLY_MUTTON", "inventory_items", "consumable_meat_gristly_mutton_cooked"),
    folder("gritty_fish", "provisions", "CI_TAG_FOLDER_GRITTY_FISH", "inventory_items", "consumable_meat_gritty_fish_cooked"),
    folder("herptile_meat", "provisions", "CI_TAG_FOLDER_HERPTILE_MEAT", "inventory_items", "consumable_meat_herptile_cooked"),
    folder("mature_venison", "provisions", "CI_TAG_FOLDER_MATURE_VENISON", "inventory_items", "consumable_meat_mature_venison_cooked"),
    folder("plump_bird", "provisions", "CI_TAG_FOLDER_PLUMP_BIRD", "inventory_items", "consumable_meat_plump_bird_cooked"),
    folder("prime_beef", "provisions", "CI_TAG_FOLDER_PRIME_BEEF", "inventory_items", "consumable_meat_prime_beef_cooked"),
    folder("stringy_meat", "provisions", "CI_TAG_FOLDER_STRINGY_MEAT", "inventory_items", "consumable_meat_stringy_cooked"),
    folder("succulent_fish", "provisions", "CI_TAG_FOLDER_SUCCULENT_FISH", "inventory_items", "consumable_meat_succulent_fish_cooked"),
    folder("tender_pork", "provisions", "CI_TAG_FOLDER_TENDER_PORK", "inventory_items", "consumable_meat_tender_pork_cooked"),
    folder("animal_pamphlets", "documents", "CI_TAG_FOLDER_ANIMAL_PAMPHLETS", "inventory_items_mp", "folder_animal_pamphlet"),
    folder("moonshine_recipes", "documents", "CI_TAG_FOLDER_MOONSHINE_RECIPES", "inventory_items_mp", "folder_moonshine_recipes"),
    folder("recipe_pamphlets", "documents", "CI_TAG_FOLDER_RECIPE_PAMPHLETS", "inventory_items", "folder_recipe_pamphlets"),
    folder("satchel_pamphlets", "documents", "CI_TAG_FOLDER_SATCHEL_PAMPHLETS", "inventory_items_mp", "folder_satchel_upgrades"),
    folder("skill_pamphlets", "documents", "CI_TAG_FOLDER_SKILL_PAMPHLETS", "inventory_items_mp", "folder_skill_pages"),
    folder("collector_coins", "valuables", "CI_TAG_FOLDER_COLLECTOR_COINS", "inventory_items_mp", "provision_coin_set"),
    folder("collector_eggs", "ingredients", "CI_TAG_FOLDER_COLLECTOR_EGGS", "inventory_items_mp", "provision_egg_set"),
    folder("collector_bottles", "remedies", "CI_TAG_FOLDER_COLLECTOR_BOTTLES", "inventory_items_mp", "consumable_whiskey_set"),
    folder("collector_arrowheads", "valuables", "CI_TAG_FOLDER_COLLECTOR_ARROWHEADS", "inventory_items_mp", "provision_arrowhead_set"),
    folder("collector_heirlooms", "valuables", "CI_TAG_FOLDER_COLLECTOR_HEIRLOOMS", "inventory_items_mp", "provision_hrlm_set"),
    folder("collector_wildflowers", "ingredients", "CI_TAG_FOLDER_COLLECTOR_WILDFLOWERS", "inventory_items_mp", "provision_wldflwr_set"),
    folder("collector_bracelets", "valuables", "CI_TAG_FOLDER_COLLECTOR_BRACELETS", "inventory_items_mp", "provision_jewelry_bracelet_set"),
    folder("collector_earrings", "valuables", "CI_TAG_FOLDER_COLLECTOR_EARRINGS", "inventory_items_mp", "provision_jewelry_earring_set"),
    folder("collector_necklaces", "valuables", "CI_TAG_FOLDER_COLLECTOR_NECKLACES", "inventory_items_mp", "provision_jewelry_necklace_set"),
    folder("collector_rings", "valuables", "CI_TAG_FOLDER_COLLECTOR_RINGS", "inventory_items_mp", "provision_jewelry_ring_set"),
    folder("collector_card_cups", "documents", "CI_TAG_FOLDER_COLLECTOR_CARD_CUPS", "inventory_items_mp", "document_card_cups_set"),
    folder("collector_card_pentacles", "documents", "CI_TAG_FOLDER_COLLECTOR_CARD_PENTACLES", "inventory_items_mp", "document_card_pentacles_set"),
    folder("collector_card_swords", "documents", "CI_TAG_FOLDER_COLLECTOR_CARD_SWORDS", "inventory_items_mp", "document_card_swords_set"),
    folder("collector_card_wands", "documents", "CI_TAG_FOLDER_COLLECTOR_CARD_WANDS", "inventory_items_mp", "document_card_wands_set"),
    folder("collector_fossils_common", "valuables", "CI_TAG_FOLDER_COLLECTOR_FOSSILS_COMMON", "inventory_items_mp", "provision_fossil_set_01_common"),
    folder("collector_fossils_rare", "valuables", "CI_TAG_FOLDER_COLLECTOR_FOSSILS_RARE", "inventory_items_mp", "provision_fossil_set_03_rare"),
    folder("collector_fossils_uncommon", "valuables", "CI_TAG_FOLDER_COLLECTOR_FOSSILS_UNCOMMON", "inventory_items_mp", "provision_fossil_set_02_uncommon"),
    folder("plumes", "materials", "CI_TAG_FOLDER_PLUMES", "satchel_textures", "feathers_plume"),
    folder("collectible_feathers", "materials", "CI_TAG_FOLDER_COLLECTIBLE_FEATHERS", "satchel_textures", "provision_bird_feather_flight"),
    folder("craft_feathers", "materials", "CI_TAG_FOLDER_CRAFT_FEATHERS", "satchel_textures", "feathers_crafting"),
    folder("cig_card_act_set", "documents", "CI_TAG_FOLDER_CIG_CARD_ACT_SET", "inventory_items", "folder_cig_card_act_set"),
    folder("cig_card_aml_set", "documents", "CI_TAG_FOLDER_CIG_CARD_AML_SET", "inventory_items", "folder_cig_card_aml_set"),
    folder("cig_card_art_set", "documents", "CI_TAG_FOLDER_CIG_CARD_ART_SET", "inventory_items", "folder_cig_card_art_set"),
    folder("cig_card_grl_set", "documents", "CI_TAG_FOLDER_CIG_CARD_GRL_SET", "inventory_items", "folder_cig_card_grl_set"),
    folder("cig_card_gun_set", "documents", "CI_TAG_FOLDER_CIG_CARD_GUN_SET", "inventory_items", "folder_cig_card_gun_set"),
    folder("cig_card_hor_set", "documents", "CI_TAG_FOLDER_CIG_CARD_HOR_SET", "inventory_items", "folder_cig_card_hor_set"),
    folder("cig_card_inv_set", "documents", "CI_TAG_FOLDER_CIG_CARD_INV_SET", "inventory_items", "folder_cig_card_inv_set"),
    folder("cig_card_lnd_set", "documents", "CI_TAG_FOLDER_CIG_CARD_LND_SET", "inventory_items", "folder_cig_card_lnd_set"),
    folder("cig_card_pam_set", "documents", "CI_TAG_FOLDER_CIG_CARD_PAM_SET", "inventory_items", "folder_cig_card_pam_set"),
    folder("cig_card_plt_set", "documents", "CI_TAG_FOLDER_CIG_CARD_PLT_SET", "inventory_items", "folder_cig_card_plt_set"),
    folder("cig_card_spt_set", "documents", "CI_TAG_FOLDER_CIG_CARD_SPT_SET", "inventory_items", "folder_cig_card_spt_set"),
    folder("cig_card_veh_set", "documents", "CI_TAG_FOLDER_CIG_CARD_VEH_SET", "inventory_items", "folder_cig_card_veh_set"),
    folder("animal_samples_desert", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_DESERT", "inventory_items_mp", "provision_role_naturalist_sample_desert"),
    folder("animal_samples_domesticated", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_DOMESTICATED", "inventory_items_mp", "provision_role_naturalist_sample_domesticated"),
    folder("animal_samples_forest", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_FOREST", "inventory_items_mp", "provision_role_naturalist_sample_forest"),
    folder("animal_samples_legendary_albino", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_LEGENDARY_ALBINO", "inventory_items_mp", "provision_role_naturalist_sample_albino"),
    folder("animal_samples_legendary_melanistic", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_LEGENDARY_MELANISTIC", "inventory_items_mp", "provision_role_naturalist_sample_melanistic"),
    folder("animal_samples_legendary_patterned", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_LEGENDARY_PATTERNED", "inventory_items_mp", "provision_role_naturalist_sample_patterned"),
    folder("animal_samples_legendary_red_blonde", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_LEGENDARY_RED_BLONDE", "inventory_items_mp", "provision_role_naturalist_sample_redblonde"),
    folder("animal_samples_mountain", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_MOUNTAIN", "inventory_items_mp", "provision_role_naturalist_sample_mountain"),
    folder("animal_samples_swamp", "valuables", "CI_TAG_FOLDER_ANIMAL_SAMPLES_SWAMP", "inventory_items_mp", "provision_role_naturalist_sample_swamp"),
}
