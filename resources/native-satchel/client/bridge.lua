-- The exports api.lua calls, the server's open and close requests, and forgetting
-- a resource that stopped. Every call is made as the calling resource: its items,
-- categories and folders are its own. Events reach each resource through its
-- dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Store <const> = NativeSatchel.Store
local Satchel <const> = NativeSatchel.Satchel

Consumers.AddExports()

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

exports("SetItems", function(items, inventory)
    Store.SetItems(Consumers.GetCaller(), inventory, items)
end)

exports("AddItem", function(item, inventory)
    return Store.AddItem(Consumers.GetCaller(), inventory, item)
end)

exports("UpdateItem", function(id, patch, inventory)
    return Store.UpdateItem(Consumers.GetCaller(), inventory, id, patch)
end)

exports("SetCount", function(id, count, inventory)
    return Store.SetCount(Consumers.GetCaller(), inventory, id, count)
end)

exports("ChangeCount", function(id, by, inventory)
    return Store.ChangeCount(Consumers.GetCaller(), inventory, id, by)
end)

exports("RemoveItem", function(id, inventory)
    return Store.RemoveItem(Consumers.GetCaller(), inventory, id)
end)

exports("GetItem", function(id, inventory)
    return Store.GetItem(Consumers.GetCaller(), inventory, id)
end)

exports("GetItems", function(inventory)
    return Store.GetItems(Consumers.GetCaller(), inventory)
end)

exports("ClearItems", function(inventory)
    Store.ClearItems(Consumers.GetCaller(), type(inventory) == "string" and inventory or nil)
end)

exports("AddCategory", function(definition)
    return Store.AddCategory(Consumers.GetCaller(), definition)
end)

exports("RemoveCategory", function(id)
    return Store.RemoveCategory(Consumers.GetCaller(), id)
end)

exports("GetGameCategory", function(id)
    return Store.GetGameCategory(id)
end)

exports("GetGameFolder", function(id)
    return Store.GetGameFolder(id)
end)

exports("AddFolder", function(definition)
    return Store.AddFolder(Consumers.GetCaller(), definition)
end)

exports("RemoveFolder", function(id)
    return Store.RemoveFolder(Consumers.GetCaller(), id)
end)

exports("Open", function(options)
    return Satchel.Open(options)
end)

exports("Close", function()
    Satchel.Close("script")
end)

exports("IsOpen", function()
    return Satchel.IsOpen()
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

-- The server's NativeSatchel.OpenFor and CloseFor
RegisterNetEvent(NativeSatchel.NAME .. ":open", function(options)
    CreateThread(function()
        local ok, reason = Satchel.Open(type(options) == "table" and options or nil)
        if not ok then
            Util.DebugWarn(NativeLib.RESOURCE, "The server's OpenFor didn't open the satchel:", {
                { "Reason", tostring(reason) },
            })
        end
    end)
end)

RegisterNetEvent(NativeSatchel.NAME .. ":close", function()
    Satchel.Close("script")
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Satchel.CloseNow()
        return
    end

    -- The satchel closes when a resource that gave it items stops: drawing it again
    -- without them makes the game throw
    if Satchel.IsOpen() and Store.HasResource(resource) then
        Satchel.CloseNow("stopped")
    end

    Consumers.Forget(resource)
    Store.RemoveResource(resource)
end)

-- Close a satchel a stopped copy of the resource left open, as nothing would
-- handle it
Satchel.CloseNow()
