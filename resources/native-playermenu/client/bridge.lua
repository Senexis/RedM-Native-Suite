-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets are its own, and the
-- menu it opens sends its events to it

local Consumers <const> = NativeLib.Consumers
local Menu <const> = NativePlayerMenu.Menu

Consumers.AddExports()

exports("SetKey", function(page, key, value)
    return Menu.Set(page, key, value, Consumers.GetCaller())
end)

exports("GetKey", function(page, key)
    return Menu.Get(page, key)
end)

exports("Open", function(options)
    return Menu.Open(Consumers.GetCaller(), options)
end)

exports("Close", function()
    -- Close only a menu the caller opened; another caller gets a debug warning
    if not Consumers.CheckOwner(Menu.session, "Close", "A player menu call was for a menu this resource didn't open, so it does nothing:") then
        return false
    end

    return Menu.Close("script")
end)

exports("Show", function(name)
    if not Menu.session then return false, "closed" end
    if not Consumers.CheckOwner(Menu.session, "Show", "A player menu call was for a menu this resource didn't open, so it does nothing:") then
        return false, "owner"
    end

    return Menu.Show(name)
end)

exports("IsOpen", function()
    return (Menu.IsOpen())
end)

-- A resource's keys go back to their defaults when the resource stops, and the
-- menu it opened closes; everything goes when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Menu.Release()
        return
    end

    Consumers.Forget(resource)
    Menu.Forget(resource)

    local open, owner = Menu.IsOpen()
    if open and owner == resource then
        Menu.CloseNow()
    end
end)

-- Close a menu a stopped copy of the resource left open, as nothing would answer
-- it
Menu.CloseNow()
