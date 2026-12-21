-- The keys of the death screen's handles: the screen and its five prompts. Each
-- handle has a fixed set of keys, each with a check and a default. The last
-- resource to set a key wins; when it stops, the key goes back to its default.
-- The modules that show a handle (screen.lua, prompts.lua) add it here with the
-- function that writes one of its keys to the game

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys

---@class Handles
---@field keys table<string, NativeLibOwnedKeysInstance> The keys resources set, by
--- handle.
---@field writers table<string, function> The function that writes one of a
--- handle's keys, by handle.
---@field order string[] The handles, in the order they were added.
local Handles = {
    keys = {},
    writers = {},
    order = {},
}
NativeDeath.Handles = Handles

-- ===================================================================
-- Checks
-- ===================================================================

--- Checks a whole number of 0 or more.
---@param value any
---@return boolean ok
---@return string want
function Handles.CheckCount(value)
    return math.type(value) == "integer" and value >= 0, "a whole number of 0 or more"
end

--- Checks a whole number.
---@param value any
---@return boolean ok
---@return string want
function Handles.CheckInteger(value)
    return math.type(value) == "integer", "a whole number"
end

-- ===================================================================
-- Handles
-- ===================================================================

--- Adds a handle with its keys.
---@param id string The handle's id, such as "screen" or "respawn".
---@param definitions table Each key's check and default (a function for one read
--- when it's written).
---@param names string The key names, for the problem texts.
---@param write fun(key: string) Writes one key to the game, as it shows.
function Handles.Add(id, definitions, names, write)
    Handles.keys[id] = OwnedKeys.New(definitions, id, names)
    Handles.writers[id] = write
    Handles.order[#Handles.order + 1] = id
end

--- Checks whether a handle is one of the death screen's.
---@param id any
---@return boolean
function Handles.IsHandle(id)
    return Handles.keys[id] ~= nil
end

--- Gets a key as it shows: the one a resource set, or its default.
---@param id string The handle.
---@param key string The key.
---@return any value
function Handles.Get(id, key)
    local keys = Handles.keys[id]
    if not keys then return nil end
    return keys:Get(key)
end

--- Sets one of a handle's keys, checking it, and writes it at once.
---@param id string The handle.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Handles.Set(id, key, value, resource)
    local keys = Handles.keys[id]
    if not keys then
        return false, ("%q isn't a handle of the death screen"):format(tostring(id))
    end

    local ok, problem = keys:Set(key, value, resource)
    if not ok then return false, problem end

    Handles.writers[id](key)
    Util.Trace("A death screen key was set:", {
        { "Handle", id },
        { "Key", key },
        { "Value", value == nil and "default" or Text.ToString(value) },
        { "Resource", resource },
    })
    return true
end

--- Writes every key of every handle, as they show.
function Handles.WriteAll()
    for _, id in ipairs(Handles.order) do
        for key in pairs(Handles.keys[id].definitions) do
            Handles.writers[id](key)
        end
    end
end

--- Gives back every key a resource set.
---@param resource string The resource.
function Handles.Forget(resource)
    for _, id in ipairs(Handles.order) do
        for _, key in ipairs(Handles.keys[id]:Forget(resource)) do
            Handles.writers[id](key)
        end
    end
end

--- Gives every key back to its default, without writing it.
function Handles.Clear()
    for _, keys in pairs(Handles.keys) do
        keys:Clear()
    end
end
