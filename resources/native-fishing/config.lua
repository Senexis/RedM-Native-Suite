-- The resource's settings. What the card shows, and when, is up to the resources
-- that use it

local Config = {}
NativeFishing.Config = Config

-- How long the card waits for its flow block to load
Config.flowTimeoutMs = 5000

-- What the card steps back for while it is up, besides a resource holding the
-- library's InfoBox hold (native-shop's cards take it): UI apps and UI state
-- machines that use the same card. The game has one, so theirs wins, and ours
-- comes back once they are gone. By default, native-shop's shop menu app and the
-- state machine of native-shop's cards and native-catalog's item panel
Config.yieldTo = {
    apps = { "shop_menu" },
    stateMachines = { 0xA872702B },
}

-- How often the card checks for them while a resource wants it shown
Config.holdCheckMs = 250

-- How long they must be gone before the card comes back, so a shop that hid for
-- its own card and opens again after keeps the card away
Config.resumeDelayMs = 1000

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
