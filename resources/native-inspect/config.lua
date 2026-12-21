-- The resource's settings. What the card shows, and when, is up to the resources
-- that use it

local Config = {}
NativeInspect.Config = Config

-- The HUD context turned on while the card shows, as the game's weapon inspection
-- turns it on (it takes the radar away), or false for none
Config.hudContext = "HUD_CTX_INSPECT_ITEM"

-- How long the card waits for its flow block to load
Config.flowTimeoutMs = 5000

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
