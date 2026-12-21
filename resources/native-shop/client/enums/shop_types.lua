-- The item database's shop types, which say what a shop layout is for

local Enum <const> = NativeLib.Enum

local ShopTypes = Enum.New({
    "ST_BAIT",
    "ST_BARBER",
    "ST_BUTCHER",
    "ST_CLOTHING",
    "ST_DOCTOR",
    "ST_FENCE",
    "ST_GENERAL",
    "ST_GUNSMITH",
    "ST_HANDHELD",
    "ST_HARRIET",
    "ST_HORSE_SHOP",
    "ST_MOONSHINE_PROPERTY",
    "ST_MOONSHINE_STILL",
    "ST_POST_OFFICE",
    "ST_SEASON_REWARDS",
    "ST_SOCIALCLUB",
    "ST_TAILOR",
    "ST_TRAPPER",
    "ST_TRAVELLING_SALESMAN",
    "ST_WEAPON_MOD_STORE",
    "ST_WILDERNESS_SUPPLIES",
})
NativeShop.ShopTypes = ShopTypes
