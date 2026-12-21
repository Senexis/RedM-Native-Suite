-- Native Rank client API, loaded in any resource with:
--     client_script "@native-rank/client/api.lua"
-- It defines the global NativeRank in that resource; every call goes to the
-- running native-rank resource through its exports. The bar takes a key for each
-- field the game's weapon wheel reads (rank, value, min, max, text, dimmed and
-- alpha), set in any of these ways, which all do the same:
--     NativeRank.SetValue(250)
--     NativeRank.Set("value", 250)
--     NativeRank.Set({ value = 250, max = 1000 })
--     NativeRank.Update({ value = 250, max = 1000 })

if NativeRank and NativeRank.__clientApi then return end

-- The resource we talk to
local CORE <const> = "native-rank"

NativeRank = { __clientApi = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeRank] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers

--- The value that clears a key in a patch: `NativeRank.Update({ text =
--- NativeRank.unset })` gives the header back to its default, the player's name.
--- NativeRank.Set(key, nil) clears it too.
NativeRank.unset = { __nativeRankUnset = true }

--- Marks a text the game already has, by its text key, for the rank or the header.
---@param key string The game's text key.
---@return table text A game text.
function NativeRank.GetGameText(key)
    return { __nativeGameText = key }
end

--- Sets one key of the bar, or several from a table, and puts this resource's
--- rank on the bar in place of any resource's. Keys this resource set before stay.
---@param key string|table The key, such as rank or value, or a table of them.
---@param value any Its new value; nil gives the key its default.
---@return boolean ok False when a key is unknown or its value refused.
---@return string? problem What was wrong with the keys.
function NativeRank.Set(key, value)
    local patch = key
    if type(key) ~= "table" then
        if value == nil then
            value = NativeRank.unset
        end

        patch = { [tostring(key)] = value }
    end

    return exports[CORE]:Set(patch)
end

--- Changes several keys of the bar at once, as NativeRank.Set(table) does.
--- NativeRank.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when a key is unknown or its value refused.
---@return string? problem What was wrong with the keys.
function NativeRank.Update(patch)
    return NativeRank.Set(type(patch) == "table" and patch or {})
end

--- Puts the bar back on its defaults (rank 1, the player's name, an empty meter)
--- when this resource's rank is on it.
---@return boolean cleared False when another resource's rank is on the bar.
function NativeRank.Clear()
    return exports[CORE]:Clear() == true
end

--- Gets one key as the bar shows it (its default when nobody set it), or a copy of
--- every key set with owner (the resource that set them). Same as
--- NativeRank.Get<Key>().
---@param key string? The key; nil for every key.
---@return any value Nil for the header's default (the player's name).
function NativeRank.Get(key)
    return exports[CORE]:Get(key)
end

-- NativeRank.Set<Key>(value) as NativeRank.Set("<key>", value), and
-- NativeRank.Get<Key>() as NativeRank.Get("<key>")
setmetatable(NativeRank, { __index = ApiHelpers.CreateNamespaceIndex(NativeRank) })
