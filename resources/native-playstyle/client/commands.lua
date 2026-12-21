-- /native_playstyle: the resource's own command, for integrators checking the icon
--   /native_playstyle
--       prints the icon's keys and who set them

local Util <const> = NativeLib.Util
local Icon <const> = NativePlaystyle.Icon

RegisterCommand("native_playstyle", function()
    Util.Log("The passive icon:", {
        {
            "Visible",
            ("%s (%s)"):format(tostring(Icon.Get("visible")), Icon.keys:GetOwner("visible") or "default"),
        },
        {
            "State",
            ("%s (%s)"):format(Icon.Get("state"), Icon.keys:GetOwner("state") or "default"),
        },
    })
end, false)
