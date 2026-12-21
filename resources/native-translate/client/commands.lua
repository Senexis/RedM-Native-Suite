-- /native_translate: the resource's own command, for integrators checking what is
-- on screen
--   /native_translate state   prints the page's owner and layout

local Util <const> = NativeLib.Util
local Overlay <const> = NativeTranslate.Overlay

RegisterCommand("native_translate", function(_, arguments)
    if arguments[1] ~= "state" then
        Util.Log("Usage: /native_translate state")
        return
    end

    local page = Overlay.current
    if not page then
        Util.Log("No translation overlay page is open.")
        return
    end

    Util.Log("The translation overlay page on screen:", {
        { "Owner", page.owner },
        { "Page", page.id },
        { "Layout", page.layoutName },
        { "Deck", page.deck or "-" },
        { "Shown", tostring(page.shown == true) },
        { "Closing", page.closeReason or "no" },
    })
end, false)
