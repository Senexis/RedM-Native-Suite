-- The resource's settings. What the posters say, which ones show and what a pick
-- does are up to the resources that use the board

local Config = {}
NativeBounties.Config = Config

-- Whether browsing the board plays the game's sounds as the focus moves
Config.playSounds = true

-- Whether browsing the board lights up the focused poster's prop and plays the
-- game's selection effect, when the browse names the posters' props
Config.highlight = true

-- Whether browsing the board takes the game's camera at the board, when the browse
-- names the posters' props: a view of the three posters from in front of the
-- middle one, and a close view of the focused poster for Read
Config.camera = true

-- How long the board's flow block may take to load before showing it gives up
Config.loadTimeoutMs = 10000

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
