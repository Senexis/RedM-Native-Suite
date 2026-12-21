-- The resource's settings

local Config = {}
NativeTranslate.Config = Config

-- The HUD context enabled each frame while the overlay shows, as the game's
-- catalog enables it, or false for none
Config.hudContext = "HUD_CTX_TRANSLATE_OVERLAY"

-- How long the overlay may take to show after it launched before it counts as not
-- shown
Config.showTimeoutMs = 1000

-- How long the notice stays that tells the player why the overlay doesn't open or
-- closed
Config.notifyDurationMs = 4000

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
-- The game opens the overlay over what the player holds and inspects (a
-- newspaper, the journal, the catalog), so neither keeps it from opening
NativeLib.SetInterrupts("menu", {
    carrying = false,
    inspecting = false,
})
