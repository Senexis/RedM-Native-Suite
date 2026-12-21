-- The resource's settings. What the pages show isn't config: the game's values
-- fill them, and resources add to them with NativeStats.AddBuilder

local Config = {}
NativeStats.Config = Config

-- How often an open page's values are written again from the game and the
-- builders, so the cores and other live values follow; 0 writes them only when a
-- page shows
Config.refreshIntervalMs = 1000

-- Whether the game's pause menu shows these pages too: its Player tile opens the
-- same screen inside the pause menu, which nothing fills in RedM. While the pause
-- menu is open the resource fills and answers it as it does its own app
Config.fillPauseMenu = true

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu")
