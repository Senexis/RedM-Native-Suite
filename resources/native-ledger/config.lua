-- The resource's settings. What the ledger's pages say, and where the book lies,
-- are up to the resources that use it, as example-ledger shows

local Config = {}
NativeLedger.Config = Config

-- How long the book's assets (its model, flow block, anim scene and sounds) may
-- take to load before the ledger doesn't open
Config.loadTimeoutMs = 10000

-- How long the open anim may take to reach the book before the ledger closes, as
-- when the player is held in another task (the camps give up after 6 s too)
Config.openTimeoutMs = 6000

-- How long the close anim may play before we end it ourselves
Config.closeTimeoutMs = 4000

-- The camera's field of view while reading, in degrees
Config.cameraFovDeg = 55.0

-- How long the camera takes to ease back to the player when the book closes. It
-- cuts in with no ease, as the camps' does
Config.cameraEaseMs = 1000

-- How long the notice stays that tells the player why the ledger doesn't open or
-- closed
Config.notifyDurationMs = 4000

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu")
