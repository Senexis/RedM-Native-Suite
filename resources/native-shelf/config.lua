-- The resource's settings. The shelf items and the store mode aren't config: a
-- resource sets them with NativeShelf.AddItem and NativeShelf.SetMode

local Config = {}
NativeShelf.Config = Config

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
