-- The resource's settings. What the camera display says, and when it shows, is up
-- to the resources that use it

local Config = {}
NativeCamera.Config = Config

-- The HUD context turned on while the display shows. The game's camera turns on
-- HUD_CTX_PLAYER_CAMERA_MODE, which shows the display's lines and hides most of
-- the rest of the HUD (the radar fades, the reticle and the money go)
Config.hudContext = "HUD_CTX_PLAYER_CAMERA_MODE"

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
