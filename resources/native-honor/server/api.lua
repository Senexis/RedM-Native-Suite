-- Native Honor server API, loaded in any resource's server side with:
--     server_script "@native-honor/server/api.lua"
-- It defines the global NativeHonor on the server. Each call runs on the player's
-- client, as the client API does, made as this resource

if NativeHonor and NativeHonor.__serverApi then return end

-- This resource, which the client side names the calls after
local RESOURCE <const> = GetCurrentResourceName()

NativeHonor = { __serverApi = true }

--- Sets the level a player's bar shows, as NativeHonor.SetLevel does on their
--- client.
---@param player integer The player's server id, or -1 for every player.
---@param level integer? 1 (worst) to 16 (best), or nil for the default, 9.
---@param options table? `show` (false doesn't show the bar) and `showMs` (how
--- long it shows, 4000 by default).
function NativeHonor.SetLevelFor(player, level, options)
    TriggerClientEvent("native-honor:setLevel", player, RESOURCE, level, options)
end

--- Sets a player's bar's one key, level, as NativeHonor.Set does on their client:
--- SetFor(player, "level", 9) and SetFor(player, { level = 9 }) do the same.
---@param player integer The player's server id, or -1 for every player.
---@param key string|table "level", or a table of key -> new value.
---@param value any The new value, or the options when key is a table.
---@param options table? As NativeHonor.SetLevelFor takes.
function NativeHonor.SetFor(player, key, value, options)
    if type(key) == "table" then
        NativeHonor.SetLevelFor(player, key.level, value)
    elseif key == "level" then
        NativeHonor.SetLevelFor(player, value, options)
    end
end

--- Sets several keys at once, as NativeHonor.SetFor(player, table) does.
---@param player integer The player's server id, or -1 for every player.
---@param patch table Key -> new value.
---@param options table? As NativeHonor.SetLevelFor takes.
function NativeHonor.UpdateFor(player, patch, options)
    NativeHonor.SetFor(player, type(patch) == "table" and patch or {}, options)
end

--- Shows a player's bar, for a time or until NativeHonor.HideFor. The show
--- belongs to this resource, so only its HideFor ends it.
---@param player integer The player's server id, or -1 for every player.
---@param durationMs integer? How long it shows; nil until this resource hides it.
function NativeHonor.ShowFor(player, durationMs)
    TriggerClientEvent("native-honor:show", player, RESOURCE, durationMs)
end

--- Hides the bar this resource showed a player.
---@param player integer The player's server id, or -1 for every player.
function NativeHonor.HideFor(player)
    TriggerClientEvent("native-honor:hide", player, RESOURCE)
end

--- Turns a value in a range into a level: the range is cut into 16 equal parts,
--- values outside it count as its ends, and the middle of the range is level 9.
--- A range with max at or below min gives 9.
---@param value number The value, such as the player's honor points.
---@param min number The worst honor.
---@param max number The best honor.
---@return integer level 1-16.
function NativeHonor.GetLevelFor(value, min, max)
    if max <= min then return 9 end

    local fraction = (math.min(math.max(value, min), max) - min) / (max - min)
    return math.min(16, math.floor(fraction * 16) + 1)
end
