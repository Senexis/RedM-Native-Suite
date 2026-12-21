-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets are its own, and the
-- prompts' events reach the resources that listen to them

local Consumers <const> = NativeLib.Consumers
local Handles <const> = NativeDeath.Handles
local Screen <const> = NativeDeath.Screen
local Prompts <const> = NativeDeath.Prompts

Consumers.AddExports()

exports("SetKey", function(handle, key, value)
    return Handles.Set(handle, key, value, Consumers.GetCaller())
end)

exports("GetKey", function(handle, key)
    return Handles.Get(handle, key)
end)

exports("GetState", function()
    return Screen.state
end)

exports("SetListening", function(name, on)
    if not Prompts.IsPrompt(name) then return false end

    Consumers.SetListening(Consumers.GetCaller(), name, "after", false, on == true)
    return true
end)

-- A resource's keys go back to their defaults when the resource stops; everything
-- goes off the screen when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Prompts.Release()
        Screen.Release()
        return
    end

    Consumers.Forget(resource)
    Handles.Forget(resource)
end)

-- The flow block loads once, then the container is made with nothing on screen;
-- the prompts' text blocks load too
Screen.Start()
Prompts.LoadTexts()
