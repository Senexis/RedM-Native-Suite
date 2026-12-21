-- The resource's settings

local Config = {}
NativeLocker.Config = Config

-- How long a refused move's reason stays in the footer
Config.reasonMs = 4000

-- How long the notice of why the locker closed shows
Config.notifyDurationMs = 4000

-- The sounds the locker plays, as { name, sound set }, or false for none
Config.sounds = {
    equip = { "SELECT", "HUD_SHOP_SOUNDSET" },
    store = { "SELECT", "HUD_SHOP_SOUNDSET" },
    stow = { "SELECT", "HUD_SHOP_SOUNDSET" },
    refused = { "ERROR", "HUD_SHOP_SOUNDSET" },
}

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu", {
    melee = true,
    mounted = true,
    vehicle = true,
    cover = true,
    horse = "open",
    cinematic = true,
    apps = { "shop_menu", "satchel", "abilities" },
})
