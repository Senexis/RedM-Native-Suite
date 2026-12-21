-- The core's side of the API, with one export for each call api.lua makes

local Consumers <const> = NativeLib.Consumers
local Bar <const> = NativeLocation.Bar

Consumers.AddExports()

exports("SetBarKey", function(key, value)
    return Bar.Set(key, value, Consumers.GetCaller())
end)

exports("GetBarKey", function(key)
    return Bar.Get(key)
end)

exports("ShowBar", function()
    Bar.Show(Consumers.GetCaller())
end)

exports("HideBar", function()
    Bar.Hide()
end)

exports("IsBarShowing", function()
    return Bar.IsShowing()
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Bar.Hide()
        return
    end

    Consumers.Forget(resource)
    Bar.Forget(resource)
end)
