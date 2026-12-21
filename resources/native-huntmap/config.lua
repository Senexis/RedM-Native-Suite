-- The resource's settings. Which areas the map marks, and when it opens, are up
-- to the resources that use it

local Config = {}
NativeHuntMap.Config = Config

-- How long the map may take to come up in the player's hands after it opened
-- before it counts as not shown
Config.showTimeoutMs = 3000

-- How long the notice stays that tells the player why the map doesn't open or
-- closed
Config.notifyDurationMs = 4000

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default. The map in
-- the player's hands counts as carrying, so that check is off
NativeLib.SetInterrupts("menu", {
    carrying = false,
})
