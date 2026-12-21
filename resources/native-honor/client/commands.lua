-- /native_honor: the bar's own command, for integrators checking what is on screen
--   /native_honor state
--       prints the level, who set it, whether the bar is up and every show

local Util <const> = NativeLib.Util
local Honor <const> = NativeHonor.Honor

--- Prints the level and every resource's shows.
local function printState()
    local shows = {}
    for resource in pairs(Honor.holds) do
        shows[#shows + 1] = resource .. " (held)"
    end

    local now = GetGameTimer()
    for resource, endsAt in pairs(Honor.showUntil) do
        shows[#shows + 1] = ("%s (%d ms left)"):format(resource, math.max(0, endsAt - now))
    end

    table.sort(shows)
    Util.Log("The honor bar:", {
        { "Level", Honor.level and tostring(Honor.level) or "cleared" },
        { "Set by", Honor.owner or "nobody" },
        { "Shown", tostring(Honor.IsShown()) },
        { "Shows", #shows > 0 and table.concat(shows, ", ") or "none" },
    })
end

RegisterCommand("native_honor", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_honor state")
end, false)
