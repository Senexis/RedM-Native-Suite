-- The resource's settings. The table HUD itself has nothing to set: what it
-- shows, and when, is up to the resources that use it

local Config = {
    -- How long we wait for the game to load the HUD's or the menu's flow block
    -- before giving up on showing it
    flowTimeoutMs = 5000,

    -- The HUD context we turn on while a table shows, as the game's table game
    -- scripts turn it on: it hides the parts of the HUD the game hides at a table.
    -- false turns none on
    hudContext = "HUD_CTX_IN_MINIGAME",
}
NativeMinigames.Config = Config

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
