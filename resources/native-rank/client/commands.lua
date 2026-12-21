-- /native_rank: the rank bar's own command, for integrators checking what is on
-- the bar
--   /native_rank state   prints the bar's owner and values

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Bar <const> = NativeRank.Bar
local Bridge <const> = NativeRank.Bridge
local Values <const> = NativeRank.Values

--- Prints who owns the bar and what it shows.
local function printState()
    local values = Bar.values
    if not values then
        Util.Log("No rank is on the bar.")
        return
    end

    Util.Log("The rank on the bar:", {
        { "Owner", Bridge.owner },
        { "Rank", Bind.fields["mp_rank_bar.rank_text"] },
        { "Header", Bind.fields["mp_rank_bar.rank_header_text"] },
        {
            "Meter",
            ("%s of %s to %s"):format(tostring(Values.Read(values, "value")), tostring(Values.Read(values, "min")), tostring(Values.Read(values, "max"))),
        },
        { "Dimmed", tostring(Values.Read(values, "dimmed")) },
    })
end

RegisterCommand("native_rank", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_rank state")
end, false)
