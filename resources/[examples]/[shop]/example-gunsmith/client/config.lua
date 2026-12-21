-- The gunsmith's settings

local Config = {}
ExampleGunsmith.Config = Config

-- The chat command that opens the gunsmith
Config.command = "gunsmith"

-- How many rounds of ammo come with a weapon bought here
Config.ammoCount = 12

-- Prices in dollars of weapons the game's item database has no price for. A weapon
-- the player does not have, with no price from the game or here, is not offered.
-- Flaco's Revolver has no acquire cost in either catalog (a unique weapon); the
-- M1899's is catalog_sp's COST_SHOP_DEFAULT, for a database that lacks it
Config.prices = {
    WEAPON_REVOLVER_CATTLEMAN_MEXICAN = 150,
    WEAPON_PISTOL_M1899 = 350,
}
