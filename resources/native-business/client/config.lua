-- The business HUDs' and the trader menu's settings. The boards have no settings
-- of their own: they show what a resource gives them, in the game's own panels,
-- and the game hides them wherever it hides the rest of the HUD

local Config = {}
NativeBusiness.Config = Config

-- How long the trader menu may take to show after it launched before it counts as
-- not shown
Config.showTimeoutMs = 1000

-- How long the notice stays that tells the player why the trader menu doesn't open
-- or closed
Config.notifyDurationMs = 4000

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu", {
    mounted = true,
    carrying = false,
    apps = { "shop_menu" },
})
