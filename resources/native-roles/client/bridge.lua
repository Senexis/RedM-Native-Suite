-- The exports client/api.lua calls, the server's open and close requests, and
-- forgetting a resource that stopped, with the roles it added. Events reach each
-- resource through its dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local RolesApp <const> = NativeRoles.RolesApp
local State <const> = NativeRoles.State
local Events <const> = NativeRoles.Events
local Toasts <const> = NativeRoles.Toasts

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
    return RolesApp.Open(options)
end)

export("Close", function()
    RolesApp.Close("script")
end)

export("IsOpen", function()
    return RolesApp.IsOpen()
end)

export("AddRole", function(definition)
    return State.AddRole(definition, Consumers.GetCaller())
end)

export("RemoveRole", State.RemoveRole)

export("GetRoleIds", function()
    local ids = {}
    for _, role in ipairs(State.roles) do
        ids[#ids + 1] = role.id
    end

    return ids
end)

export("HasRole", function(id)
    return State.byId[id] ~= nil
end)

export("GetRankCount", function(id)
    local role = State.byId[id]
    return role and State.GetRankCount(role) or 0
end)

export("GetKitItemIds", function(id)
    local ids = {}
    local role = State.byId[id]
    for _, item in ipairs(role and role.kit or {}) do
        ids[#ids + 1] = item.id
    end

    return ids
end)

export("HasKitItem", function(id, itemId)
    local role = State.byId[id]
    return role ~= nil and role.kitById[itemId] ~= nil
end)

export("SetRoleKey", State.SetRoleKey)
export("GetRoleKey", State.GetRoleKey)
export("SetRankKey", State.SetRankKey)
export("GetRankKey", State.GetRankKey)
export("AddKitItem", State.AddKitItem)
export("RemoveKitItem", State.RemoveKitItem)
export("SetItemKey", State.SetItemKey)
export("GetItemKey", State.GetItemKey)
export("Refuse", Events.Refuse)

export("ShowRankUp", function(id, rank)
    local role = State.byId[id]
    if not role or math.type(rank) ~= "integer" then return false end

    Toasts.RankUp(role, rank)
    return true
end)

export("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

-- The server's NativeRoles.OpenFor and CloseFor
RegisterNetEvent(NativeRoles.NAME .. ":open", function(options)
    CreateThread(function()
        local ok, reason = RolesApp.Open(type(options) == "table" and options or nil)
        if not ok then
            Util.DebugWarn("roles", "The server's OpenFor didn't open the role progression app:", {
                { "Reason", tostring(reason) },
            })
        end
    end)
end)

RegisterNetEvent(NativeRoles.NAME .. ":close", function()
    RolesApp.Close("script")
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        RolesApp.CloseNow()
        return
    end

    Consumers.Forget(resource)
    State.RemoveOwned(resource)
end)

-- Close a role progression app a stopped copy of the resource left open, as
-- nothing would handle it
RolesApp.CloseNow()
