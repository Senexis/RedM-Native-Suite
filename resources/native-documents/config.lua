-- The resource's settings. What a document shows is up to the resources that use
-- it, as example-documents shows

local Config = {}
NativeDocuments.Config = Config

-- How long a document's assets (the journal's flow block and pictures) may take
-- to load before it doesn't show
Config.loadTimeoutMs = 10000

-- How long the player may take to take the document out before it doesn't show
Config.showTimeoutMs = 5000

-- How long the put-away animation may run before the player's tasks are cleared
Config.putAwayTimeoutMs = 3000

-- How long the notice stays that tells the player why the document doesn't open
-- or closed
Config.notifyDurationMs = 4000

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu")
