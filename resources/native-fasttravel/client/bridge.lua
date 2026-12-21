-- The exports api.lua calls, and forgetting a resource that stopped. Every call is
-- made as the calling resource: the open menu belongs to the resource that opened
-- it, and only that resource can change or close it. Events reach each resource
-- through its dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Menu <const> = NativeFastTravel.Menu

--- Gets the open menu when the caller owns it, saying in debug mode when it
--- doesn't.
---@param call string The call's name, for the warning.
---@return FastTravelSession? session
local function getOwned(call)
    local session = Menu.session
    if Consumers.CheckOwner(session, call, "A fast travel call was for a menu this resource didn't open, so it does nothing:") then
        return session
    end
end

Consumers.AddExports()

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

exports("Open", function(options)
    if type(options) ~= "table" then
        Util.Warn("The fast travel menu needs an options table, so it doesn't open:", {
            { "Resource", Consumers.GetCaller() },
        })
        return false, "options"
    end

    return Menu.Open(Consumers.GetCaller(), options)
end)

exports("Update", function(patch)
    if not getOwned("Update") then return false end
    return Menu.Update(type(patch) == "table" and patch or {})
end)

exports("Refuse", function(text)
    if not getOwned("Refuse") then return end
    Menu.Refuse(text)
end)

exports("Close", function()
    if not getOwned("Close") then return false end

    Menu.Close("script")
    return true
end)

exports("IsOpen", function()
    return Menu.session ~= nil
end)

exports("GetFocused", function()
    local session = Menu.session
    if not session or not session.focus then return nil end
    return Menu.Describe(session.destinations[session.focus])
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Menu.Stop()
        return
    end

    Consumers.Forget(resource)
    if Menu.session and Menu.session.owner == resource then
        Menu.Close("stopped")
    end
end)
