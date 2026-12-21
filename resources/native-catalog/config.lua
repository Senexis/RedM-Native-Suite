-- The resource's settings

local Config = {}
NativeCatalog.Config = Config

-- How long Back is held before the book closes
Config.bookCloseMs = 1500

-- The countertop camera's field of view and zoomed field of view, how fast it
-- eases between the two, how fast looking turns it, and how much the hand shakes.
-- The zoomed view is wider than the game's own 17.5
Config.counterCamera = {
    fovDeg = 44.0,
    zoomFovDeg = 21.0,
    ease = 0.5,
    yawSpeed = 10.0,
    pitchSpeed = 5.0,
    shake = 0.1,
}

-- How long the notice stays that tells the player why the book doesn't open or
-- closed
Config.notifyDurationMs = 4000

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu")
