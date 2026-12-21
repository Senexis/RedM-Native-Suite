-- The location example: /location shows the bar where the player stands, sets
-- the law it warns of, forces a name and sets the bar's keys by hand. The bar's
-- logic is ExampleLocation (client/location.lua); native-location only shows the
-- bar, through NativeLocation from @native-location/client/api.lua

-- What /location can do, for its usage line
local USAGE <const> = "/location | here | bounty <dollars> | wanted <on|off> | restricted <on|off> | name <texture|off> | custom <texture> <text> | hide | state"

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleLocation] " .. text)
end

--- Prints where the player stands, as the bar's logic sees it.
local function printState()
    local coords = GetEntityCoords(PlayerPedId())
    local district = ExampleLocation.FindDistrict(coords)
    local water = ExampleLocation.FindWater(coords)
    local landmark = ExampleLocation.FindLandmark(coords)
    local law = ExampleLocation.law
    say(("Region: %s, district: %s, state: %s, water: %s, landmark: %s"):format(tostring(ExampleLocation.FindRegion(coords)), district and district.id or "none", district and district.state or "none", water and water.location or "none", landmark and (landmark.location or "unnamed") or "none"))
    say(("Bounty: $%s (wanted from %s), warned last: %s, name override: %s, HUD slot: %s, bar showing: %s"):format(tostring(law.bountyDollars), tostring(GetWantedLevelThreshold(1)), tostring(ExampleLocation.warned), tostring(ExampleLocation.nameOverride), tostring(ExampleLocation.GetSlotState()), tostring(NativeLocation.GetBar():IsShowing())))
end

--- Gets the district the player stands in, or says there is none.
---@return table? district
local function getDistrict()
    local district = ExampleLocation.FindDistrict(GetEntityCoords(PlayerPedId()))
    if not district then
        say("You aren't in a district.")
    end

    return district
end

RegisterCommand("location", function(_, arguments)
    local action = arguments[1]
    local enabled = arguments[2] == "on"
    if action == nil or action == "here" then
        ExampleLocation.ShowHere()
    elseif action == "bounty" then
        ExampleLocation.SetBounty(tonumber(arguments[2]) or 0)
        ExampleLocation.ShowHere()
    elseif action == "wanted" then
        local district = getDistrict()
        if district then
            ExampleLocation.SetDeadOrAlive(district.state, enabled)
            ExampleLocation.ShowHere()
        end
    elseif action == "restricted" then
        local coords = GetEntityCoords(PlayerPedId())
        local place = ExampleLocation.FindRegion(coords) or (getDistrict() or {}).id
        if place then
            ExampleLocation.SetRestricted(place, enabled)
            say(("Restricted %s: %s"):format(place, tostring(enabled)))
            ExampleLocation.ShowHere()
        end
    elseif action == "name" then
        ExampleLocation.SetNameOverride(arguments[2] ~= "off" and arguments[2] or nil)
        ExampleLocation.ShowHere()
    elseif action == "custom" and arguments[2] then
        local bar = NativeLocation.GetBar()
        bar:SetLocation(arguments[2])
        bar:SetText(table.concat(arguments, " ", 3))
        bar:Show()
    elseif action == "hide" then
        NativeLocation.GetBar():Hide()
    elseif action == "state" then
        printState()
    else
        say(USAGE)
    end
end, false)

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if ExampleLocation.Volumes then
        ExampleLocation.Volumes.Delete()
    end
end)

CreateThread(ExampleLocation.Run)
