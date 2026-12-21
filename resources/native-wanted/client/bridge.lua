-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets are its own

local Consumers <const> = NativeLib.Consumers
local Display <const> = NativeWanted.Display

Consumers.AddExports()

exports("SetKey", function(handle, key, value)
    return Display.Set(handle, key, value, Consumers.GetCaller())
end)

exports("GetKey", function(handle, key)
    return Display.Get(handle, key)
end)

exports("Flash", function(handle)
    return Display.Flash(handle)
end)

-- A resource's keys go back to their defaults when the resource stops; everything
-- goes off the screen when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Display.Release()
        return
    end

    Consumers.Forget(resource)
    Display.Forget(resource)
end)

-- The HUD has the container from the start, with nothing on screen
Display.Start()
