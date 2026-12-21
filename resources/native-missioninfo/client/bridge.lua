-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets are its own, and the
-- screen it opens sends its events to it

local Consumers <const> = NativeLib.Consumers
local Screen <const> = NativeMissionInfo.Screen

Consumers.AddExports()

exports("SetKey", function(key, value)
    return Screen.Set(key, value, Consumers.GetCaller())
end)

exports("GetKey", function(key)
    return Screen.Get(key)
end)

exports("Open", function(options)
    return Screen.Open(Consumers.GetCaller(), options)
end)

exports("Close", function()
    -- Close only a screen the caller opened
    local open, owner = Screen.IsOpen()
    if not open or owner ~= Consumers.GetCaller() then return false end

    return Screen.Close("script")
end)

exports("IsOpen", function()
    return (Screen.IsOpen())
end)

-- A resource's keys go back to their defaults when the resource stops, and the
-- screen it opened closes; everything goes when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Screen.Release()
        return
    end

    Consumers.Forget(resource)
    Screen.Forget(resource)

    local open, owner = Screen.IsOpen()
    if open and owner == resource then
        Screen.CloseNow()
    end
end)

-- Close a screen a stopped copy of the resource left open, as nothing would answer
-- it
Screen.CloseNow()
