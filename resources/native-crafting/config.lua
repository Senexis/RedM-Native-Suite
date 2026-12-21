-- The resource's settings

local Config = {}
NativeCrafting.Config = Config

-- How long a craft waits for the opening resource's onCraft to answer before it
-- counts as failed
Config.craftTimeoutMs = 30000

-- Whether the controls the game's crafting menu blocks (attacks, the wheels, the
-- satchel, moving) stay blocked while it is open
Config.blockControls = true

-- Whether the menu plays the game's crafting sounds
Config.sounds = true

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu", {
    melee = true,
    mounted = true,
    vehicle = true,
    scenario = false,
    cover = true,
    horse = "open",
    cinematic = true,
    apps = { "shop_menu", "satchel", "abilities" },
})
