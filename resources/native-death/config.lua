-- The resource's settings. The death screen itself has nothing to set: what it
-- shows, when, and what each prompt does are up to the resources that use it

local Config = {}
NativeDeath.Config = Config

-- The library's settings all keep their defaults. To change one for this resource
-- only, call its method here, such as NativeLib.SetWatchIntervalMs(100). The docs'
-- library settings page lists every method and its default
