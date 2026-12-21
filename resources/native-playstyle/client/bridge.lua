-- The core's side of the API, with one export for each call api.lua makes

local Consumers <const> = NativeLib.Consumers
local Icon <const> = NativePlaystyle.Icon
local Tickers <const> = NativePlaystyle.Tickers

Consumers.AddExports()

exports("SetIconKey", function(key, value)
    return Icon.Set(key, value, Consumers.GetCaller())
end)

exports("GetIconKey", function(key)
    return Icon.Get(key)
end)

exports("PostTicker", function(step, seconds)
    if not Tickers.IsStep(step) then return false end

    Tickers.Post(step, seconds)
    return true
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Icon.Clear()
        return
    end

    Consumers.Forget(resource)
    Icon.Forget(resource)
end)

Icon.Clear()
CreateThread(Tickers.LoadTexts)
