-- The resource's settings. The wanted display itself has nothing to set: what it
-- shows, and when, is up to the resources that use it

local Config = {}
NativeWanted.Config = Config

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
