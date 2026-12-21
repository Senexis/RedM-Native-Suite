-- Native Rank server API, loaded in any resource's server side with:
--     server_script "@native-rank/server/api.lua"
-- It defines the global NativeRank on the server; every call goes to the running
-- native-rank resource through its exports. A rank set here stays with the player
-- until it is cleared, they leave or this resource stops, and is sent again when
-- native-rank starts on their client

if NativeRank and NativeRank.__serverApi then return end

-- The resource we talk to
local RESOURCE <const> = "native-rank"

NativeRank = { __serverApi = true }

--- The value that clears a key in a patch: `NativeRank.UpdateFor(player, { text =
--- NativeRank.unset })`.
NativeRank.unset = { __nativeRankUnset = true }

--- Marks a text the game already has, by its text key, for a rank's rank or text.
---@param key string The game's text key.
---@return table text A game text.
function NativeRank.GetGameText(key)
    return { __nativeGameText = key }
end

--- Sets one key of a player's bar, or several from a table, as the client's
--- NativeRank.Set does, and puts this resource's rank on it in place of any
--- resource's. Keys this resource set for the player before stay.
---@param player integer The player's server id.
---@param key string|table The key, such as rank or value, or a table of them.
---@param value any Its new value; nil gives the key its default.
---@return boolean ok False when the player is unknown or a key refused.
---@return string? problem "unknownPlayer", or what was wrong with the keys.
function NativeRank.SetFor(player, key, value)
    local patch = key
    if type(key) ~= "table" then
        if value == nil then
            value = NativeRank.unset
        end

        patch = { [tostring(key)] = value }
    end

    return exports[RESOURCE]:SetFor(player, patch)
end

--- Changes several keys of a player's bar at once, as NativeRank.SetFor(player,
--- table) does. NativeRank.unset clears one.
---@param player integer The player's server id.
---@param patch table Key -> new value.
---@return boolean ok False when the player is unknown or a key refused.
---@return string? problem "unknownPlayer", or what was wrong with the keys.
function NativeRank.UpdateFor(player, patch)
    return NativeRank.SetFor(player, type(patch) == "table" and patch or {})
end

--- Clears the rank this resource set for a player, which puts their bar back on its
--- defaults.
---@param player integer The player's server id.
---@return boolean cleared False when the player's rank isn't this resource's.
function NativeRank.ClearFor(player)
    return exports[RESOURCE]:ClearFor(player) == true
end

--- Gets one key of the rank the server set for a player (its default when nobody
--- set it), or a copy of every key set with owner.
---@param player integer The player's server id.
---@param key string? The key; nil for every key.
---@return any value Nil when no rank is set for the player.
function NativeRank.GetFor(player, key)
    return exports[RESOURCE]:GetFor(player, key)
end
