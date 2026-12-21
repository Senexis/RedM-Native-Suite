-- The exports client/api.lua calls, and forgetting a resource that stopped, with
-- the items and the mode it set. Events reach each resource through its
-- dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Items <const> = NativeShelf.Items
local Shelf <const> = NativeShelf.Shelf

Consumers.AddExports()

--- Adds an export that prints its errors; a failed call returns false and
--- "failed".
---@param name string The export's name.
---@param handler function What the export runs.
local function export(name, handler)
    Consumers.AddExport(name, handler, false, "failed")
end

export("SetListening", function(name, on)
    Consumers.SetListening(Consumers.GetCaller(), name, "after", false, on == true)
end)

export("AddItem", function(item, keys)
    local id, problem = Items.Add(item, keys, Consumers.GetCaller())
    Shelf.Start()
    return id, problem
end)

export("FindItem", function(item)
    local id = Items.ToId(item)
    return id and Items.Get(id) and id or nil
end)

export("RemoveItem", Items.Remove)
export("HasItem", function(id)
    return Items.Get(id) ~= nil
end)

export("SetItemKey", function(id, key, value)
    return Items.SetKey(id, key, value, Consumers.GetCaller())
end)

export("GetItemKey", Items.GetKey)
export("GetItemIds", Items.GetIds)

export("ClearItems", function()
    return Items.Clear(Consumers.GetCaller())
end)

export("SetMode", function(mode)
    local ok, problem = Items.SetMode(mode, Consumers.GetCaller())
    Shelf.Start()
    return ok, problem
end)

export("GetMode", function()
    return Items.mode
end)

export("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Shelf.Release()
        return
    end

    Consumers.Forget(resource)
    Items.Forget(resource)
end)
