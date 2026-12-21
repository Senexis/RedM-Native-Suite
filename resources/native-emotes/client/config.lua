-- Settings a server owner may want different. Debug and trace printing are the
-- native_emotes_debug and native_emotes_trace convars, since they can change while
-- the server runs

local Config = {}
NativeEmotes.Config = Config

-- Open the wheel when the game's own emote prompt fires: the Emote Wheel entry of
-- the lock-on emote list (on PC: hold right mouse with nothing in front, tap Tab,
-- then hold Tab). /native_emotes open opens it too
Config.openOnGamePrompt = true

-- Send the focused slot's use event when the player lets go of the emote control
Config.useOnRelease = true

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu", {
    damage = false,
    pause = true,
    combat = false,
    melee = true,
    vehicle = true,
    looting = true,
    crouching = true,
    cover = true,
    flag = true,
    cinematic = true,
    apps = { "shop_menu", "abilities" },
})
