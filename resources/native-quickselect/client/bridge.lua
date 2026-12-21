-- The exports api.lua calls, and forgetting a resource that stopped. Every call is
-- made as the calling resource: its items and its block are its own. Events reach
-- each resource through its dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Items <const> = NativeQuickSelect.Items
local Panels <const> = NativeQuickSelect.Panels
local Wheel <const> = NativeQuickSelect.Wheel

Consumers.AddExports()

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

exports("SetItem", function(item, count)
    return Items.Set(Consumers.GetCaller(), item, count)
end)

exports("GetItems", function()
    return Items.GetAll(Consumers.GetCaller())
end)

exports("ClearItems", function()
    Items.RemoveResource(Consumers.GetCaller())
end)

exports("SetHorseInfo", function(horse, info)
    return Panels.SetHorseInfo(horse, info)
end)

exports("SetHorsePanel", function(on)
    Panels.SetHorsePanel(on)
end)

exports("SetPutAway", function(on)
    Panels.SetPutAway(on)
end)

exports("SetTackle", function(kind)
    return Panels.SetTackle(kind)
end)

exports("SetBlocked", function(on)
    Wheel.SetBlocked(Consumers.GetCaller(), on == true)
end)

exports("IsBlocked", function()
    return Wheel.IsBlocked()
end)

exports("IsOpen", function()
    return Wheel.session ~= nil
end)

exports("GetWheel", function()
    return Wheel.session and Wheel.session.wheel or nil
end)

exports("GetHighlighted", function()
    return Wheel.GetHighlighted()
end)

exports("Close", function()
    Wheel.Close("script")
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

-- The player's game inventory can be new after a respawn: put the items back
AddEventHandler("playerSpawned", function()
    Items.Sync()
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Wheel.CloseNow()
        Items.RemoveResource(nil)
        return
    end

    Consumers.Forget(resource)
    Items.RemoveResource(resource)
    Wheel.SetBlocked(resource, false)
end)
