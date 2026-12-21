-- The resource's settings

local Config = {}
NativeMap.Config = Config

-- How long a card waits for its picture's texture dictionary before it shows
-- without it
Config.imageWaitMs = 2000

-- The map card type a blip with a card gets (_SET_BLIP_MAP_CARD_INFO), which makes
-- the map focus it. The game's own map script writes cards of its own for the
-- types it knows (1-86), so this is one it doesn't
Config.cardInfoType = 200

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
