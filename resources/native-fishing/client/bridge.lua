-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets are its own

local Consumers <const> = NativeLib.Consumers
local Card <const> = NativeFishing.Card

Consumers.AddExports()

exports("SetKey", function(key, value)
    return Card.Set(key, value, Consumers.GetCaller())
end)

exports("GetKey", function(key)
    return Card.Get(key)
end)

exports("Show", function()
    Card.Show(Consumers.GetCaller())
    return true
end)

exports("Hide", function()
    Card.Hide()
    return true
end)

exports("IsShown", function()
    return Card.IsShown()
end)

exports("GetHolder", function()
    return Card.GetHolder()
end)

-- A resource's keys go back to their defaults when the resource stops, and the
-- card it showed hides; the card goes off the screen when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Card.Release()
        return
    end

    Consumers.Forget(resource)
    Card.Forget(resource)
end)
