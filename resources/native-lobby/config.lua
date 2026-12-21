-- The resource's settings

local Config = {}
NativeLobby.Config = Config

-- How long the notice of why the lobby closed shows, in ms
Config.notifyDurationMs = 4000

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
