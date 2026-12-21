-- Permissions: named yes-or-no checks that menus, items and prompts point to with
-- their permission key. A resource sets each one with NativeShop.SetPermission,
-- either itself (allowed) or as an ace permission the core asks the server about.
-- While one is denied, what points to it shows grayed with its reason as the
-- tooltip. They only decide what the shop shows: servers check again on every
-- request
--
-- A permission: { owner, name, ace, allowed, reason }, by its full key
-- ("resource:name")

local Util <const> = NativeLib.Util

---@class Permissions
---@field list table<string, table> Every permission, by its full key.
---@field OnChange fun() Redraws what follows permissions, after one changed. Set
--- by hooks.lua.
---@field OnAllowedChange fun(permission: table) Tells a permission's resource that
--- it is allowed or denied now. Set by hooks.lua.
local Permissions = {
    list = {},
}
NativeShop.Permissions = Permissions

Permissions.OnChange = function() end
Permissions.OnAllowedChange = function() end

-- The keys we already warned about, so an unknown permission warns once
local warned = {}

-- The most aces the server answers in one check
local MAX_ACES <const> = 64

-- What a denied permission shows when it gives no reason: the game's "This option
-- is not available right now."
local DEFAULT_REASON <const> = Util.GetGameText("MPC_ACTION_NOT_AVAILABLE")

--- Sets whether a permission is allowed, telling its resource and redrawing when
--- that changed.
---@param permission table The permission.
---@param allowed boolean Whether it is allowed now.
local function setAllowed(permission, allowed)
    if permission.allowed == allowed then return end

    permission.allowed = allowed
    Permissions.OnAllowedChange(permission)
    Permissions.OnChange()
end

-- The number of the last ace check, its request id
local lastCheck = 0

--- Asks the server about every ace permission, through the core's own checkAces
--- callback (the same channel as NativeShop.Request).
function Permissions.Check()
    local aces = {}
    local seen = {}
    for _, permission in pairs(Permissions.list) do
        if permission.ace and not seen[permission.ace] then
            seen[permission.ace] = true
            aces[#aces + 1] = permission.ace
        end
    end

    if #aces == 0 then return end
    if #aces > MAX_ACES then
        Util.Warn(("Only the first %d ace permissions are checked."):format(MAX_ACES), {
            { "Permissions", #aces },
        })
    end

    -- Ask the server, and take the answer of the latest check only
    lastCheck = lastCheck + 1
    local check = lastCheck
    CreateThread(function()
        local ok, answers = NativeLib.Server.Request("checkAces", aces)
        if check ~= lastCheck or not ok or type(answers) ~= "table" then return end

        for _, permission in pairs(Permissions.list) do
            if permission.ace and answers[permission.ace] ~= nil then
                setAllowed(permission, answers[permission.ace] == true)
            end
        end
    end)
end

--- Sets a permission for a resource: allowed by the resource itself, or an ace
--- permission the core asks the server about (denied until the server answers). The
--- keys given replace the ones set before, and allowed and ace replace each other.
---@param owner string The resource that sets it.
---@param name string The permission's name.
---@param definition table { allowed?, ace?, reason? }
---@return boolean ok Whether the definition is valid.
function Permissions.Set(owner, name, definition)
    local where = { { "Resource", owner }, { "Permission", tostring(name) } }
    if type(name) ~= "string" or name == "" or name:find(":", 1, true) then
        Util.Warn("A permission needs a name without a colon. Ignoring it.", where)
        return false
    end

    if type(definition) ~= "table" then
        Util.Warn("A permission needs a table with allowed or ace. Ignoring it.", where)
        return false
    end

    if definition.allowed ~= nil and type(definition.allowed) ~= "boolean" then
        Util.Warn("A permission's allowed must be true or false. Ignoring it.", where)
        return false
    end

    if definition.ace ~= nil and (type(definition.ace) ~= "string" or definition.ace == "") then
        Util.Warn("A permission's ace must be the ace permission's name. Ignoring it.", where)
        return false
    end

    if definition.reason ~= nil and not Util.IsText(definition.reason) then
        Util.Warn("A permission's reason must be a text. Ignoring it.", where)
        return false
    end

    -- Keep what is not given, unless allowed and ace replace each other
    local key = owner .. ":" .. name
    local permission = Permissions.list[key] or { owner = owner, name = name, allowed = false }
    Permissions.list[key] = permission
    if definition.reason ~= nil then
        permission.reason = definition.reason
    end

    if definition.ace ~= nil then
        local changed = permission.ace ~= definition.ace
        permission.ace = definition.ace
        if changed then
            setAllowed(permission, false)
            Permissions.Check()
        end
    elseif definition.allowed ~= nil then
        permission.ace = nil
        setAllowed(permission, definition.allowed)
    end

    Permissions.OnChange()
    return true
end

--- Checks whether a permission is allowed. A permission no resource has set is
--- denied, with a warning the first time.
---@param key string The permission's full key.
---@return boolean
function Permissions.IsAllowed(key)
    if type(key) ~= "string" then return false end

    local permission = Permissions.list[key]
    if permission then return permission.allowed end

    if not warned[key] then
        warned[key] = true
        Util.Warn("A permission is used before it is set. Denying it.", {
            { "Permission", key },
            { "Expected", "NativeShop.SetPermission(name, { allowed = true })" },
        })
    end

    return false
end

--- Gets the tooltip of what a denied permission grays out: its reason in red, else
--- the game's "This option is not available right now." in red.
---@param key string The permission's full key.
---@return string tooltip
function Permissions.GetTooltip(key)
    local permission = Permissions.list[key]
    local reason = permission and permission.reason
    if reason == nil then
        reason = DEFAULT_REASON
    end

    return Util.GetErrorText(Util.GetTextString(reason))
end

--- Forgets every permission a resource set.
---@param owner string The resource.
function Permissions.RemoveOwner(owner)
    for key, permission in pairs(Permissions.list) do
        if permission.owner == owner then
            Permissions.list[key] = nil
        end
    end
end

-- A server resource asks for a new check after it changed a player's aces
RegisterNetEvent(NativeShop.NAME .. ":checkPermissions", function()
    Permissions.Check()
end)
