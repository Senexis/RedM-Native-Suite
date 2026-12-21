-- The exports client/api.lua calls, and forgetting a resource that stopped, with
-- the coupons and the tile it set. Events reach each resource through its
-- dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local HubApp <const> = NativeHub.HubApp
local State <const> = NativeHub.State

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

export("Open", function(options)
    return HubApp.Open(options)
end)

export("Close", function()
    HubApp.Close("script")
end)

export("IsOpen", function(page)
    return HubApp.IsOpen(page)
end)

export("SetTileKey", function(key, value)
    return State.SetTileKey(key, value, Consumers.GetCaller())
end)

export("GetTileKey", State.GetTileKey)

export("AddCoupon", function(definition, position)
    return State.AddCoupon(definition, Consumers.GetCaller(), position)
end)

export("RemoveCoupon", State.RemoveCoupon)
export("HasCoupon", function(id)
    return State.GetCoupon(id) ~= nil
end)

export("SetCouponKey", State.SetCouponKey)
export("GetCouponKey", State.GetCouponKey)
export("GetCouponIds", State.GetCouponIds)

export("ClearCoupons", function()
    return State.ClearCoupons(Consumers.GetCaller())
end)

export("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        HubApp.CloseNow()
        NativeHub.Render.Release()
        return
    end

    Consumers.Forget(resource)
    State.ClearOwned(resource)
end)

-- Close an app a stopped copy of the resource left open, as nothing would handle
-- it
HubApp.CloseNow()
