-- The core's side of the API, with one export for each call api.lua makes, and the
-- server's events. Every call is made as the calling resource: its shows are its
-- own

local Consumers <const> = NativeLib.Consumers
local Honor <const> = NativeHonor.Honor

exports("SetLevel", function(level, options)
    return Honor.SetLevel(Consumers.GetCaller(), level, options)
end)

exports("GetLevel", function()
    return Honor.level
end)

exports("Show", function(durationMs)
    Honor.Show(Consumers.GetCaller(), tonumber(durationMs))
end)

exports("Hide", function()
    return Honor.Hide(Consumers.GetCaller())
end)

exports("IsShown", function()
    return Honor.IsShown()
end)

-- The server API's calls, made as the server-side resource that sent them
RegisterNetEvent(NativeHonor.NAME .. ":setLevel", function(resource, level, options)
    Honor.SetLevel("server:" .. tostring(resource), level, options)
end)

RegisterNetEvent(NativeHonor.NAME .. ":show", function(resource, durationMs)
    Honor.Show("server:" .. tostring(resource), tonumber(durationMs))
end)

RegisterNetEvent(NativeHonor.NAME .. ":hide", function(resource)
    Honor.Hide("server:" .. tostring(resource))
end)

-- A resource's shows and level go when the resource does; the server side's go
-- with it too
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Honor.Release()
        return
    end

    Honor.Forget(resource)
    Honor.Forget("server:" .. resource)
end)

-- The bar shows the default level from the start, until a resource sets one
Honor.Start()
