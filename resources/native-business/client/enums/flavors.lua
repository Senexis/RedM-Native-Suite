-- The moonshine flavors, as the moonshine panel shows them. Each is the flavor
-- field's value (MoonshineFlavor 0-10); the GameText attribute is the name the
-- game's UI file picks for it

local Enum <const> = NativeLib.Enum

local Flavors = Enum.New({
    unflavored = 0,
    agaritaSunrise = 1,
    appleBerryCrumb = 2,
    berryCobbler = 3,
    berryMint = 4,
    evergreen = 5,
    poisonPoppys = 6,
    spicedIsland = 7,
    tropicalPunch = 8,
    wildCider = 9,
    wildCreek = 10,
})
NativeBusiness.Flavors = Flavors

Flavors:AddAttribute("GameText", {
    unflavored = "MSHINE_FLAVOR_UNFLAVORED",
    agaritaSunrise = "MSHINE_FLAVOR_AGARITA_SUNRISE",
    appleBerryCrumb = "MSHINE_FLAVOR_APPLE_BERRY_CRUMB",
    berryCobbler = "MSHINE_FLAVOR_BERRY_COBBLER",
    berryMint = "MSHINE_FLAVOR_BERRY_MINT",
    evergreen = "MSHINE_FLAVOR_EVERGREEN",
    poisonPoppys = "MSHINE_FLAVOR_POISON_POPPYS",
    spicedIsland = "MSHINE_FLAVOR_SPICED_ISLAND",
    tropicalPunch = "MSHINE_FLAVOR_TROPICAL_PUNCH",
    wildCider = "MSHINE_FLAVOR_WILD_CIDER",
    wildCreek = "MSHINE_FLAVOR_WILD_CREEK",
})
