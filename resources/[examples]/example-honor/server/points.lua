-- The honor example's server side: /honor_points keeps each player's honor points
-- in memory, from -100 to 100, and sets their level from them, as a server's own
-- honor system would

local MIN_POINTS <const> = -100
local MAX_POINTS <const> = 100

-- Each player's points, by server id
local points = {}

RegisterCommand("honor_points", function(source, arguments)
    if source == 0 then return end

    local change = tonumber(arguments[1]) or 0
    local total = math.min(math.max((points[source] or 0) + change, MIN_POINTS), MAX_POINTS)
    points[source] = total

    NativeHonor.SetLevelFor(source, NativeHonor.GetLevelFor(total, MIN_POINTS, MAX_POINTS))
end, false)

AddEventHandler("playerDropped", function()
    points[source] = nil
end)
