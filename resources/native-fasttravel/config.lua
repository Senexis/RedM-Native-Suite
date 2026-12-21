-- The resource's settings

local Config = {}
NativeFastTravel.Config = Config

-- Picking a destination only closes the menu and tells the resource, which moves
-- the player itself

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu", {
    melee = true,
    apps = { "shop_menu", "abilities" },
})
