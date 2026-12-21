-- The default categories, slots and cards: the game's own, with its text keys,
-- textures and prices. They are data only: every card and slot starts from them,
-- and resources change any of it through the card and slot handles

local GetGameText <const> = NativeLib.Text.GetGameText

---@class Cards
---@field categories table[] The categories in the game's order: id, title, icon,
--- slot.
---@field slots table[] The four loadout slots: title, rank, kind.
---@field defaults table[] The default card definitions, in browsing order.
local Cards = {}
NativeAbilities.Cards = Cards

-- The categories, in the order the selection page's filter cycles through them
-- slot is the kind of slot the category's cards fit: "active" or "passive"
Cards.categories = {
    {
        id = "deadeye",
        title = GetGameText("NET_PLAYER_ABILITY_CATEGORY_TITLE_DEAD_EYE"),
        slot = "active",
    },
    {
        id = "combat",
        title = GetGameText("NET_PLAYER_ABILITY_CATEGORY_TITLE_COMBAT"),
        icon = "MENU_ICON_ABILITY_COMBAT",
        slot = "passive",
    },
    {
        id = "recovery",
        title = GetGameText("NET_PLAYER_ABILITY_CATEGORY_TITLE_RECOVERY"),
        icon = "MENU_ICON_ABILITY_RECOVERY",
        slot = "passive",
    },
    {
        id = "defense",
        title = GetGameText("NET_PLAYER_ABILITY_CATEGORY_TITLE_DEFENSE"),
        icon = "MENU_ICON_ABILITY_DEFENSE",
        slot = "passive",
    },
}

-- The loadout slots: the first is the Dead Eye card's, the rest hold passive cards
Cards.slots = {
    { title = GetGameText("NET_PLAYER_ABILITY_ACTIVE_SLOT_TITLE"), rank = 0, kind = "active" },
    { title = GetGameText("NET_PLAYER_ABILITY_PASSIVE_SLOT_1_TITLE"), rank = 10, kind = "passive" },
    { title = GetGameText("NET_PLAYER_ABILITY_PASSIVE_SLOT_2_TITLE"), rank = 20, kind = "passive" },
    { title = GetGameText("NET_PLAYER_ABILITY_PASSIVE_SLOT_3_TITLE"), rank = 40, kind = "passive" },
}

-- The tier color of each category, by tier, as the game's card widgets read them
Cards.colors = {
    deadeye = {
        "ABILITY_CARD_DEAD_EYE_TIER_1",
        "ABILITY_CARD_DEAD_EYE_TIER_2",
        "ABILITY_CARD_DEAD_EYE_TIER_3",
    },
    combat = {
        "ABILITY_CARD_COMBAT_TIER_1",
        "ABILITY_CARD_COMBAT_TIER_2",
        "ABILITY_CARD_COMBAT_TIER_3",
    },
    recovery = {
        "ABILITY_CARD_RECOVERY_TIER_1",
        "ABILITY_CARD_RECOVERY_TIER_2",
        "ABILITY_CARD_RECOVERY_TIER_3",
    },
    defense = {
        "ABILITY_CARD_DEFENSE_TIER_1",
        "ABILITY_CARD_DEFENSE_TIER_2",
        "ABILITY_CARD_DEFENSE_TIER_3",
    },
}

-- What a card the player doesn't own shows: the card back
Cards.back = { "ability_cards", "ability_card_back" }

-- The most cards the game's browse page is made for
Cards.MAX_CARDS = 35

-- The most tiers a card has: the upgrade page shows three
Cards.MAX_TIERS = 3

-- Tier I's price is the game's own for every card (COST_SHOP_DEFAULT in the item
-- database); the upgrades' follow Red Dead Online
local PRICES <const> = { 50, 350, 500 }

-- The text key suffix of each tier's description
local TIER_NAMES <const> = { "ONE", "TWO", "THREE" }

-- Each category's texture dictionary
local DICTIONARIES <const> = {
    deadeye = "ability_cards_set_a",
    recovery = "ability_cards_set_b",
    combat = "ability_cards_set_c",
    defense = "ability_cards_set_d",
}

--- Creates a default card definition from the game's names for it.
---@param id string The card's id, the game's name in lowercase: "paint_it_black".
---@param category string The category's id.
---@param rank integer The rank the card shows, Red Dead Online's.
---@return table card
local function createCard(id, category, rank)
    local key = "ABILITY_CARD_" .. id:upper()
    local tiers = {}
    for index, price in ipairs(PRICES) do
        tiers[index] = {
            price = { cash = price },
            description = GetGameText(("%s_TIER_%s_DESC"):format(key, TIER_NAMES[index])),
        }
    end

    return {
        id = id,
        category = category,
        rank = rank,
        label = GetGameText(key),
        image = { DICTIONARIES[category], "ability_card_" .. id },
        tiers = tiers,
    }
end

Cards.defaults = {
    createCard("a_moment_to_recuperate", "deadeye", 2),
    createCard("focus_fire", "deadeye", 2),
    createCard("paint_it_black", "deadeye", 2),
    createCard("slow_and_steady", "deadeye", 24),
    createCard("quite_an_inspiration", "deadeye", 44),
    createCard("slippery_bastard", "deadeye", 50),

    createCard("gunslingers_choice", "combat", 10),
    createCard("horseman", "combat", 10),
    createCard("sharpshooter", "combat", 10),
    createCard("necessity_breeds", "combat", 16),
    createCard("landons_patience", "combat", 18),
    createCard("the_short_game", "combat", 38),
    createCard("hangman", "combat", 42),
    createCard("winning_streak", "combat", 48),

    createCard("come_back_stronger", "recovery", 10),
    createCard("iron_lung", "recovery", 10),
    createCard("kick_in_the_butt", "recovery", 10),
    createCard("live_for_the_fight", "recovery", 10),
    createCard("ride_like_the_wind", "recovery", 10),
    createCard("peak_condition", "recovery", 14),
    createCard("eye_for_an_eye", "recovery", 28),
    createCard("strange_medicine", "recovery", 32),
    createCard("cold_blooded", "recovery", 36),
    createCard("the_gift_of_focus", "recovery", 40),

    createCard("fool_me_once", "defense", 10),
    createCard("friends_for_life", "defense", 10),
    createCard("strength_in_numbers", "defense", 10),
    createCard("hunker_down", "defense", 20),
    createCard("to_fight_another_day", "defense", 22),
    createCard("the_unblinking_eye", "defense", 26),
    createCard("take_the_pain_away", "defense", 34),
    createCard("of_single_purpose", "defense", 40),
    createCard("never_without_one", "defense", 46),
}

--- Gets a category by its id.
---@param id string The category's id.
---@return table? category
---@return integer? index Its place in the game's order.
function Cards.GetCategory(id)
    for index, category in ipairs(Cards.categories) do
        if category.id == id then return category, index end
    end
end
