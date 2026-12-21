-- The resource's settings. What the screen shows, and when, is up to the
-- resources that use it

local Config = {}
NativeMissionInfo.Config = Config

-- Whether Back closes the screen. The game's own screen is closed by its script,
-- which shows it while the player waits for a mission to start
Config.closeOnBack = true

-- The controls of the two prompts the core draws while the screen shows, Ready Up
-- and the profile, as script prompts: the screen's own hotkeys take no input
Config.readyControl = "INPUT_GAME_MENU_ACCEPT"
Config.profileControl = "INPUT_GAME_MENU_OPTION"

-- How long an open waits for the picture's texture dictionary to load, in ms
Config.imageWaitMs = 2000

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
-- The screen shows next to play, so it also closes when the player mounts or aims
-- or fires a weapon
NativeLib.SetInterrupts("menu", {
    mounted = true,
    aiming = true,
})
