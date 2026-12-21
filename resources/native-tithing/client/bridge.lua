-- The core's side of the API, with one export for each call api.lua makes. The
-- owner of a call is the resource that invoked it; a panel's id names which panel
-- a call is for, so a call for a panel that was hidden or replaced does nothing

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Panel <const> = NativeTithing.Panel

--- Gets the panel on screen when the caller owns it and it has an id, saying in
--- debug mode when it doesn't.
---@param id integer The panel's id.
---@param call string The call's name, for the warning.
---@return table? panel
local function getOwned(id, call)
    local panel = Panel.Get(id)
    if Consumers.CheckOwner(panel, call, "A tithing panel call was for a panel that was hidden or replaced, so it does nothing:", { { "Panel", tostring(id) } }) then
        return panel
    end
end

exports("Show", function(definition)
    if type(definition) ~= "table" then
        Util.Warn("A tithing panel needs a definition table, so it doesn't show:", {
            { "Resource", Consumers.GetCaller() },
        })
        return nil
    end

    return Panel.Show(Consumers.GetCaller(), definition)
end)

exports("Update", function(id, patch)
    if not getOwned(id, "Update") then return false end
    return Panel.Update(id, type(patch) == "table" and patch or {})
end)

exports("GetKey", function(id, key)
    return Panel.GetKey(id, key)
end)

exports("Hide", function(id)
    if id == nil then return Panel.HideOwnedBy(Consumers.GetCaller()) end
    if not getOwned(id, "Hide") then return false end
    return Panel.Hide(id)
end)

exports("IsShown", function(id)
    if id == nil then return Panel.current ~= nil end
    return Panel.Get(id) ~= nil
end)

-- A resource's panel goes when the resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Panel.Release()
        return
    end

    Panel.HideOwnedBy(resource)
end)
