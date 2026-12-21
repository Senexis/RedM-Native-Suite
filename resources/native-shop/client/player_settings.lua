-- Player settings: what each player picks for themselves in the core's settings
-- menu (settings_menu.lua), kept in the core's storage (KVP) between sessions. A
-- pick only stands in for the server's Config: whatever a shop or menu sets itself
-- (an open option, a menu or row key, NativeShop.SetHoldToClose) still wins. Hold
-- to Close Off counts only where Back works (input.lua), so it never traps the
-- player. The language and the units are kept by Translations and Format; these
-- are the rest

local Config <const> = NativeShop.Config

---@class PlayerSettings
---@field OnChange fun(name: string) Applies a pick that changed to what is open.
--- Set by hooks.lua.
---@field HasMenu fun(key: string): boolean Checks whether a menu exists. Set by
--- hooks.lua.
local PlayerSettings = {}
NativeShop.PlayerSettings = PlayerSettings

PlayerSettings.OnChange = function() end
PlayerSettings.HasMenu = function()
    return false
end

-- Where each pick is kept
local KVP <const> = "player_%s"

-- What each setting takes, besides nil for the server's Config
local CHOICES <const> = {
    holdToClose = { [true] = true, [false] = true },
}

-- Each pick, read from storage on first use; "none" when the player picked nothing
local picks = {}

--- Checks whether the server's Config.settingsMenu shows a setting, so the player
--- can pick it.
---@param name string The setting's name: "language", "units" or "holdToClose".
---@return boolean
function PlayerSettings.IsShown(name)
    if type(Config.settingsMenu) == "table" and Config.settingsMenu[name] == false then
        return false
    end

    return true
end

--- Gets what the player picked for a setting, if anything. A setting the server's
--- Config.settingsMenu hides has no pick.
---@param name string "holdToClose".
---@return any pick Nil when the player picked nothing.
function PlayerSettings.Get(name)
    if not PlayerSettings.IsShown(name) then return nil end

    if picks[name] == nil then
        local saved = GetResourceKvpString(KVP:format(name))
        if saved == "1" or saved == "0" then
            picks[name] = saved == "1"
        elseif saved and CHOICES[name] and CHOICES[name][saved] then
            picks[name] = saved
        else
            picks[name] = "none"
        end
    end

    if picks[name] == "none" then return nil end
    return picks[name]
end

--- Picks a setting for the player, and remembers it for the next session.
---@param name string "holdToClose".
---@param value any true or false; nil to go back to the server's Config.
---@return boolean ok False when the name or value is not one the setting takes.
function PlayerSettings.Set(name, value)
    local choices = CHOICES[name]
    if not choices or (value ~= nil and not choices[value]) then return false end

    local key = KVP:format(name)
    if value == nil then
        DeleteResourceKvp(key)
        picks[name] = "none"
    else
        SetResourceKvp(key, type(value) == "boolean" and (value and "1" or "0") or value)
        picks[name] = value
    end

    PlayerSettings.OnChange(name)
    return true
end

--- Gets whether holding Back closes the shop for a shop that doesn't say: the
--- player's pick, else the server's Config.holdToClose.
---@return boolean
function PlayerSettings.GetHoldToClose()
    local pick = PlayerSettings.Get("holdToClose")
    if pick ~= nil then return pick end
    return Config.holdToClose == true
end

-- The menus of resources' own settings that the settings menu lists, one per
-- resource, by resource: { key, row, order }
PlayerSettings.groups = {}

-- How many groups were ever added, to list them in the order they came
local groupCount = 0

--- Adds a resource's menu of its own settings to the settings menu, in place of the
--- one it added before.
---@param owner string The resource.
---@param key string The menu's key.
---@param row table The row that opens it: label, description and tooltip.
function PlayerSettings.AddGroup(owner, key, row)
    groupCount = groupCount + 1
    PlayerSettings.groups[owner] = { key = key, row = row, order = groupCount }
end

--- Takes a resource's menu of settings out of the settings menu, as when it stops.
---@param owner string The resource.
---@param key string? Only when its menu is this one.
function PlayerSettings.RemoveGroup(owner, key)
    local group = PlayerSettings.groups[owner]
    if group and (key == nil or group.key == key) then
        PlayerSettings.groups[owner] = nil
    end
end

--- Gets the resources' menus of settings whose menus exist, in the order they were
--- added.
---@return table[] groups { owner, key, row } each.
function PlayerSettings.GetGroups()
    local list = {}
    for owner, group in pairs(PlayerSettings.groups) do
        if PlayerSettings.HasMenu(group.key) then
            list[#list + 1] = {
                owner = owner,
                key = group.key,
                row = group.row,
                order = group.order,
            }
        end
    end

    table.sort(list, function(first, second)
        return first.order < second.order
    end)
    return list
end
