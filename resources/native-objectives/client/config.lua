-- The objective line's settings, for what a server picks

local Config = {}
NativeObjectives.Config = Config

-- The most step dots an objective shows; the game's own missions show up to 6
Config.maxSteps = 6

-- How often the core checks whether a timed objective's line is still on screen
Config.checkIntervalMs = 250

-- How long past its duration a timed objective counts as ended when the feed never
-- says so
Config.expireGraceMs = 1000

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
