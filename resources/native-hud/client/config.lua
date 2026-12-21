-- The HUD's settings, for what a server picks

local Config = {}
NativeHud.Config = Config

-- The HUD context enabled while a HUD shows, or false for none
Config.hudContext = "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"

-- The HUD context enabled while the capitale counter shows, or false for none. The
-- game's outlaw missions menu shows the counter through this one
Config.capitaleContext = "HUD_CTX_MP_OUTLAW_MISSIONS_MENU"

-- How long PlayCountdown keeps the 3-2-1 countdown's trigger set
Config.countdownMs = 3500

-- The HUD context enabled while the bait counter shows, or false to leave the
-- counter's context to you. The game's own, HUD_CTX_FISHING, also hides the
-- ammo, cash and honor and fades the radar out while the counter shows
Config.baitHudContext = "HUD_CTX_FISHING"

-- How long the HUD waits for its flow block to load
Config.flowTimeoutMs = 5000

-- How long a layout change waits for the state machine to exit before it destroys
-- it
Config.exitTimeoutMs = 1000

-- How long a HUD waits for its icons' texture dictionaries before it shows without
-- them
Config.dictTimeoutMs = 3000

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
