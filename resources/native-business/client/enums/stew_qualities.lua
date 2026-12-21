-- The camp stew pot's qualities, as the trader panel's status line shows them.
-- Each is the status field's value (ProductionOperational 2-7), for which the
-- game's UI file picks a line (STEW_POT_UI_*)

local Enum <const> = NativeLib.Enum

local StewQualities = Enum.New({
    base = 2,
    low = 3,
    medium = 4,
    high = 5,
    best = 6,
    daily = 7,
})
NativeBusiness.StewQualities = StewQualities
