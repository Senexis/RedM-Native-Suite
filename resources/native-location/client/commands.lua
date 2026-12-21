-- /native_location: the resource's own command, for integrators checking the bar
--   /native_location
--       prints the bar's keys, who set them, and whether it shows

local Util <const> = NativeLib.Util
local Bar <const> = NativeLocation.Bar

--- Gets a key's line: its value and who set it.
---@param key string
---@return string line
local function describe(key)
    return ("%s (%s)"):format(NativeLib.Text.ToString(Bar.Get(key)), Bar.keys:GetOwner(key) or "default")
end

RegisterCommand("native_location", function()
    Util.Log("The location bar:", {
        { "Location", describe("location") },
        { "Text", describe("text") },
        { "Duration", describe("durationMs") },
        { "Showing", ("%s (%s)"):format(tostring(Bar.IsShowing()), Bar.shownBy or "nobody") },
    })
end, false)
