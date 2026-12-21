-- The resource's settings

local Config = {}
NativeTithing.Config = Config

-- The HUD context enabled while the panel shows, or false to leave it to your own
-- resource. HUD_CTX_TITHING shows the panel and fades out the game's own cash,
-- which the panel shows itself. HUD_CTX_IN_CAMP_WITH_SUPPLIES hides the panel in
-- RedM, so it isn't an option
Config.hudContext = "HUD_CTX_TITHING"

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
