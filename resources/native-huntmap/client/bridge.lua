-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets and the map it opens are
-- its own

local Consumers <const> = NativeLib.Consumers
local Zones <const> = NativeHuntMap.Zones
local Map <const> = NativeHuntMap.Map

Consumers.AddExports()

exports("SetKey", function(zone, key, value)
    return Zones.Set(zone, key, value, Consumers.GetCaller())
end)

exports("GetKey", function(zone, key)
    return Zones.Get(zone, key)
end)

exports("Open", function(options, onClose)
    options = type(options) == "table" and options or {}
    local id, reason = Map.Open(Consumers.GetCaller(), {
        interrupts = options.interrupts,
        onClose = onClose,
    })

    return { ok = id ~= nil, id = id, err = reason }
end)

exports("Close", function()
    -- Close only a map the caller opened
    local map = Map.current
    if not map or map.owner ~= Consumers.GetCaller() then return false end

    return Map.Close(map.id)
end)

exports("IsOpen", function()
    return Map.current ~= nil
end)

-- A resource's keys go back to their defaults and its map closes when the
-- resource stops; everything closes when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Map.CloseNow("stop")
        return
    end

    Consumers.Forget(resource)
    Zones.Forget(resource)
    local map = Map.current
    if map and map.owner == resource then
        -- Its onClose can't run any more
        map.onClose = nil
        Map.CloseNow("stop")
    end
end)
