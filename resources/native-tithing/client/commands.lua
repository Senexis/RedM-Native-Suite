-- /native_tithing: the resource's own command, for integrators checking what is on
-- screen
--   /native_tithing state   prints the panel's owner and what it shows

local Util <const> = NativeLib.Util
local Format <const> = NativeLib.Format
local Panel <const> = NativeTithing.Panel
local Config <const> = NativeTithing.Config

--- Prints what the panel shows.
local function printState()
    local panel = Panel.current
    if not panel then
        Util.Log("No tithing panel is shown.")
        return
    end

    local values = panel.values
    local supplies = {}
    for _, supply in ipairs({ "health", "ammo", "food" }) do
        if values.supplies[supply] then
            supplies[#supplies + 1] = ("%s %s"):format(supply, tostring(values.supplies[supply]))
        end
    end

    Util.Log("The tithing panel on screen:", {
        { "Owner", panel.owner },
        { "Panel", panel.id },
        { "Line", Panel.GetLine(values) },
        { "Supplies", #supplies > 0 and table.concat(supplies, ", ") or "none" },
        { "Camp funds", ("%d.%02d"):format(Format.SplitMoney(values.campFunds)) },
        { "Player cash", ("%d.%02d"):format(Format.SplitMoney(values.playerCash)) },
        { "HUD context", Config.hudContext or "none" },
    })
end

RegisterCommand("native_tithing", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_tithing state")
end, false)
