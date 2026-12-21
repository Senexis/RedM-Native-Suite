-- /native_fasttravel: the resource's own command, for integrators checking what is
-- on screen
--   /native_fasttravel state
--       prints the open menu's owner, its filter and the focused destination

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Menu <const> = NativeFastTravel.Menu

--- Prints what the open menu shows.
local function printState()
    local session = Menu.session
    if not session then
        Util.Log("No fast travel menu is open.")
        return
    end

    local region = session.regions[session.region]
    local focused = session.focus and session.destinations[session.focus]
    Util.Log("The fast travel menu on screen:", {
        { "Owner", session.owner },
        { "Destinations", ("%d (%d shown)"):format(#session.destinations, #session.visible) },
        { "Region", region and tostring(region.id) or "none" },
        { "Focused", focused and tostring(focused.id) or "none" },
        { "Bounty", session.bounty and Text.ToString(session.bounty) or "none" },
    })
end

RegisterCommand("native_fasttravel", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_fasttravel state")
end, false)
