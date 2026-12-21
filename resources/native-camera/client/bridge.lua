-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets are its own

local Consumers <const> = NativeLib.Consumers
local Display <const> = NativeCamera.Display

Consumers.AddExports()

exports("SetKey", function(key, value)
    return Display.Set(key, value, Consumers.GetCaller())
end)

exports("GetKey", function(key)
    return Display.Get(key)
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
