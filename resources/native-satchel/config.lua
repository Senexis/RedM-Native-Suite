-- The resource's settings

local Config = {}
NativeSatchel.Config = Config

-- The key that opens the satchel, held for openHoldMs as the game's own satchel
-- key is; false for no key
Config.openControl = "INPUT_OPEN_SATCHEL_MENU"
Config.openHoldMs = 250

-- How long the notice of why the satchel didn't open, or closed, shows, in ms
Config.notifyDurationMs = 4000

-- Whether the controls the game's satchel blocks (jump, sprint, melee, the wheels,
-- ...) stay blocked while it is open
Config.blockControls = true

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu", {
    damage = false,
    combat = false,
    melee = true,
    vehicle = true,
    horse = "open",
    cinematic = true,
    apps = { "shop_menu", "abilities" },
})
