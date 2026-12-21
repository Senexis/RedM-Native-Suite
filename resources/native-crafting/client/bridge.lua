-- The exports api.lua calls, the server's open and close requests, and forgetting
-- a resource that stopped. Every call is made as the calling resource: the menu it
-- opens is its own, and it answers its crafts. Events reach each resource through
-- its dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Crafting <const> = NativeCrafting.Crafting

Consumers.AddExports()

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

exports("Open", function(options)
    return Crafting.Open(Consumers.GetCaller(), options)
end)

exports("Close", function()
    Crafting.Close("script")
end)

exports("IsOpen", function()
    return Crafting.IsOpen()
end)

exports("SetRecipeKeys", function(id, patch)
    return Crafting.SetRecipeKeys(Consumers.GetCaller(), id, patch)
end)

exports("SetTitle", function(title)
    return Crafting.SetTitle(Consumers.GetCaller(), title)
end)

exports("SetPrompt", function(key, on)
    return Crafting.SetPrompt(Consumers.GetCaller(), key, on)
end)

exports("SetEmptyTip", function(text)
    return Crafting.SetEmptyTip(Consumers.GetCaller(), text)
end)

exports("SetRecipes", function(recipes)
    return Crafting.SetRecipes(Consumers.GetCaller(), recipes)
end)

exports("FinishCraft", function(serial, ok, reason)
    Crafting.FinishCraft(Consumers.GetCaller(), serial, ok, reason)
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

-- The server's NativeCrafting.OpenFor and CloseFor. The menu opens as
-- native-crafting's own: a resource that answers crafts opens it from its client
-- script
RegisterNetEvent(NativeCrafting.NAME .. ":open", function(options)
    CreateThread(function()
        local ok, reason = Crafting.Open(NativeLib.RESOURCE, type(options) == "table" and options or nil)
        if not ok then
            Util.DebugWarn(NativeLib.RESOURCE, "The server's OpenFor didn't open the crafting menu:", {
                { "Reason", tostring(reason) },
            })
        end
    end)
end)

RegisterNetEvent(NativeCrafting.NAME .. ":close", function()
    Crafting.Close("script")
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Crafting.CloseNow()
        return
    end

    Crafting.OnResourceStop(resource)
    Consumers.Forget(resource)
end)

-- Close a menu a stopped copy of the resource left open, as nothing would handle
-- it
Crafting.CloseNow()
