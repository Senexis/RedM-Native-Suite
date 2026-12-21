-- Player settings: what the player picks in a resource (a hold time, a wheel
-- layout, a HUD position), kept by native-lib between sessions, per resource.
-- Reads are cached and cheap enough for every frame; changes arrive through the
-- native-lib:settingChanged event

local Util <const> = NativeLib.Util

---@class NativeLibSettings
---@field OnChange fun(name: string, value: any) Called when one of this resource's
--- settings changes; does nothing until the resource sets it.
local Settings = {
    OnChange = function() end,
}
NativeLib.Settings = Settings

local RESOURCE <const> = NativeLib.RESOURCE

-- Each setting read, by name; NONE when the player picked nothing
local NONE <const> = {}
local values = {}

--- Gets one of this resource's settings.
---@param name string The setting's name.
---@param default any What to give when the player picked nothing.
---@return any value
function Settings.Get(name, default)
    if values[name] == nil then
        local ok, value = pcall(function()
            return exports["native-lib"]:GetSetting(RESOURCE, name)
        end)

        if ok and value ~= nil then
            values[name] = value
        else
            values[name] = NONE
        end
    end

    if values[name] == NONE then return default end
    return values[name]
end

--- Sets one of this resource's settings for the player, and keeps it for the next
--- session.
---@param name string The setting's name.
---@param value any A string, number or boolean; nil forgets the pick.
---@return boolean set False when native-lib isn't running.
function Settings.Set(name, value)
    local ok = pcall(function()
        exports["native-lib"]:SetSetting(RESOURCE, name, value)
    end)

    if not ok then
        Util.Warn("A setting can't be kept, as the native-lib resource isn't running.", {
            { "Setting", name },
        })
        return false
    end

    return true
end

AddEventHandler("native-lib:settingChanged", function(resource, name, value)
    if resource ~= RESOURCE then return end

    if value == nil then
        values[name] = NONE
    else
        values[name] = value
    end

    Util.CallSafely("Settings.OnChange failed:", "Setting", name, Settings.OnChange, name, value)
end)
