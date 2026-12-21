-- The resource's settings. What the menu shows, and what its rows do, is up to
-- the resources that use it

local Config = {}
NativePlayerMenu.Config = Config

-- Whether the camp page's Set Camp Location row goes on to the size page by
-- itself. The game's script moves its flow on (the row's wrapper waits for it);
-- off, the resource that opened the menu gets the select event and moves nothing
Config.campLocationNext = true

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu", {
    melee = true,
    mounted = false,
    vehicle = false,
    cover = true,
    cinematic = true,
    apps = { "shop_menu", "satchel", "abilities", "lobbies_menu" },
})
