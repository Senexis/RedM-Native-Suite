-- The resource's settings. The tile and the coupons aren't config: a resource sets
-- them with NativeHub.GetTile and NativeHub.AddCoupon

local Config = {}
NativeHub.Config = Config

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu")
