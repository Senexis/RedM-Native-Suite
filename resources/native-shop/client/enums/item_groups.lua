-- The item database's item groups (ITEMDATABASE_FILLOUT_ITEM_INFO)

local Enum <const> = NativeLib.Enum

local ItemGroups = Enum.New({
    "ABILITY_CARD",
    "ADVERT",
    "AMMO",
    "CAMP",
    "CHARACTER",
    "CLOTHING",
    "COACH",
    "COACHMOD",
    "COMPONENT",
    "CONSUMABLE",
    "CORE_ITEM",
    "COUPON",
    "CURRENCY",
    "DOCUMENT",
    "DOG",
    "EMOTE",
    "FEE",
    "HORSE",
    "HORSE_EQUIPMENT",
    "KIT",
    "MINIGAME",
    "MONEY",
    "PROPERTY",
    "PROVISION",
    "UPGRADE",
    "VEHICLE",
    "VOUCHER",
    "WEAPON",
    "WEAPON_DECORATION",
    "WEAPON_MOD",
})
NativeShop.ItemGroups = ItemGroups
