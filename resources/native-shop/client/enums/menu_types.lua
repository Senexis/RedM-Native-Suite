-- The item database's menu types, which name the scene a shop layout menu shows
-- (MENU_LIST, ITEM_LIST, ...)
-- MENU_TYPE_NONE is for catalog menus and folders, and ACTION_* for rows that
-- start a game action
-- An action type is also a game text key, the action's label

local Enum <const> = NativeLib.Enum

local MenuTypes = Enum.New({
    "ACTION_APPLY_HORSE_INSURANCE",
    "ACTION_APPLY_VEHICLE_INSURANCE",
    "ACTION_CARE_HORSE",
    "ACTION_CLEAN_WEAPON",
    "ACTION_RENAME_HORSE",
    "BOUNTY_MANAGEMENT",
    "CLOTHING_MODIFY",
    "CLOTHING_STAT_INFO_BOX",
    "COUPON_MANAGEMENT",
    "HORSE_MANAGEMENT",
    "HORSE_STAT_INFO_BOX",
    "ITEM_GRID",
    "ITEM_LIST",
    "ITEM_LIST_COLOUR_PALETTE",
    "ITEM_LIST_COLOUR_PALETTE_COMBO",
    "ITEM_LIST_DESCRIPTION",
    "ITEM_LIST_HORSE_STATS",
    "ITEM_LIST_RECIPES",
    "ITEM_LIST_RPG_STATS",
    "ITEM_LIST_TEXTURE_DESCRIPTION",
    "ITEM_LIST_VEHICLE_STATS",
    "ITEM_LIST_WEAPON_STATS",
    "ITEM_SELL_LIST_HORSE_STATS",
    "MENU_LIST",
    "MENU_LIST_HORSE_STATS",
    "MENU_LIST_WEAPON_STATS",
    "MENU_STYLE_SELECTOR",
    "MENU_TYPE_NONE",
    "RECEIVE_MAIL_MANAGEMENT",
    "SADDLE_MANAGEMENT",
    "VEHICLE_MANAGEMENT",
    "WEAPON_MANAGEMENT",
})
NativeShop.MenuTypes = MenuTypes
