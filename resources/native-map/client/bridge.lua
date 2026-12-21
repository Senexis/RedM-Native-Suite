-- The exports api.lua calls, and forgetting a resource that stopped. Every call is
-- made as the calling resource: its cards and zones are its own. Events reach each
-- resource through its dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local MapSession <const> = NativeMap.MapSession
local Store <const> = NativeMap.Store

Consumers.AddExports()

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
    MapSession.OnListening()
end)

exports("SetCard", function(blip, card)
    return Store.SetCard(Consumers.GetCaller(), blip, card)
end)

exports("UpdateCard", function(blip, patch)
    return Store.UpdateCard(Consumers.GetCaller(), blip, patch)
end)

exports("RemoveCard", function(blip)
    return Store.RemoveCard(Consumers.GetCaller(), blip)
end)

exports("GetCard", function(blip)
    return Store.GetCard(Consumers.GetCaller(), blip)
end)

exports("ClearCards", function()
    Store.ClearCards(Consumers.GetCaller())
end)

exports("SetZone", function(zone, definition)
    return Store.SetZone(Consumers.GetCaller(), zone, definition)
end)

exports("RemoveZone", function(zone)
    return Store.RemoveZone(Consumers.GetCaller(), zone)
end)

exports("ClearZones", function()
    Store.ClearZones(Consumers.GetCaller())
end)

exports("Open", function(options)
    return MapSession.Open(options)
end)

exports("Close", function()
    MapSession.Close("script")
end)

exports("IsOpen", function()
    return MapSession.IsOpen()
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Store.ReleaseBlips()
        MapSession.Stop()
        return
    end

    Consumers.Forget(resource)
    Store.RemoveResource(resource)
end)
