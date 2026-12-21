-- Keys that several resources set on one thing a suite resource shows (a card, a
-- bar, a display): each key has a check and a default, the last resource to set
-- a key wins, and a resource that stops gives its keys back, so each goes back to
-- its default unless another resource set it since

local Text <const> = NativeLib.Text

---@class NativeLibOwnedKeys
local OwnedKeys = {}
NativeLib.OwnedKeys = OwnedKeys

---@class NativeLibOwnedKeysInstance
---@field definitions table<string, table> Each key's check and default.
---@field subject string What the keys belong to, for problem texts.
---@field names string The key names, for problem texts.
---@field values table<string, any> The keys resources set.
---@field owners table<string, string> The resource that set each key.
local Instance = {}
local Metatable = { __index = Instance }

--- Checks a yes-or-no key.
---@param value any The value.
---@return boolean ok
---@return string want What the key takes, for the problem text.
function OwnedKeys.CheckBoolean(value)
    return type(value) == "boolean", "true or false"
end

--- Checks a text key: a string, a number or a text value.
---@param value any The value.
---@return boolean ok
---@return string want What the key takes, for the problem text.
function OwnedKeys.CheckText(value)
    return Text.IsText(value), "a text"
end

--- Lists key names for a problem text: "a", "b" or "c".
---@param definitions table<string, table> The keys.
---@return string names
local function listNames(definitions)
    local names = {}
    for key in pairs(definitions) do
        names[#names + 1] = ("%q"):format(key)
    end

    table.sort(names)
    if #names < 2 then return names[1] or "" end
    return ("%s or %s"):format(table.concat(names, ", ", 1, #names - 1), names[#names])
end

--- Creates a set of owned keys.
---@param definitions table<string, table> Each key's { check, default } (see
--- guide).
---@param subject string What the keys belong to, for problem texts ("the bar").
---@param names string? The key names for problem texts; the keys, sorted, when
--- nil.
---@return NativeLibOwnedKeysInstance keys
function OwnedKeys.New(definitions, subject, names)
    return setmetatable({
        definitions = definitions,
        subject = subject,
        names = names or listNames(definitions),
        values = {},
        owners = {},
    }, Metatable)
end

--- Checks whether a key is one of the set's.
---@param key any The key.
---@return boolean
function Instance:IsKey(key)
    return self.definitions[key] ~= nil
end

--- Gets a key as it shows: the one a resource set, or its default.
---@param key string The key.
---@return any value
function Instance:Get(key)
    local definition = self.definitions[key]
    if not definition then return nil end

    local value = self.values[key]
    if value ~= nil then return value end

    -- A default that is a function is read each time, for one that changes
    if type(definition.default) == "function" then return definition.default() end
    return definition.default
end

--- Gets the resource that set a key.
---@param key string The key.
---@return string? resource Nil when the key has its default.
function Instance:GetOwner(key)
    return self.owners[key]
end

--- Sets a key after checking it.
---@param key any The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem What was wrong, when the key or value was refused.
function Instance:Set(key, value, resource)
    local definition = self.definitions[key]
    if not definition then
        return false, ("%q isn't a key of %s: it takes %s"):format(tostring(key), self.subject, self.names)
    end

    if value ~= nil and definition.check then
        local ok, want = definition.check(value)
        if not ok then return false, ("%s should be %s or nil"):format(key, want) end
    end

    self.values[key] = value
    self.owners[key] = value ~= nil and resource or nil
    return true
end

--- Gives back every key a resource set, as when it stops.
---@param resource string The resource.
---@return string[] keys The keys given back, to write again.
function Instance:Forget(resource)
    local keys = {}
    for key, owner in pairs(self.owners) do
        if owner == resource then
            keys[#keys + 1] = key
        end
    end

    for _, key in ipairs(keys) do
        self.values[key] = nil
        self.owners[key] = nil
    end

    return keys
end

--- Gives every key back to its default.
function Instance:Clear()
    self.values = {}
    self.owners = {}
end
