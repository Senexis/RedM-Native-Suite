-- Checking the keys of a definition a resource gave: each known key takes some
-- kinds of value, and the keys a definition has that aren't known or hold the
-- wrong kind are left out, with a warning naming the resource. The kinds are Lua's
-- type names plus "number" (no NaN), "text" (any text value) and "image" ({ dict,
-- texture } or { dict = ..., texture = ... }); a resource adds its own kinds as
-- functions

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text

---@class NativeLibKeys
local Keys = {}
NativeLib.Keys = Keys

-- The kinds every check knows, besides Lua's type names
local KINDS <const> = {
    number = function(value)
        return type(value) == "number" and value == value
    end,
    text = function(value)
        return Text.IsText(value)
    end,
    image = function(value)
        if type(value) ~= "table" then return false end
        return type(value.dict or value[1]) == "string" and type(value.texture or value[2]) == "string"
    end,
}

--- Checks whether a value is of a kind.
---@param kind string The kind: a Lua type name, "number", "text", "image" or one
--- of kinds.
---@param value any The value.
---@param kinds table<string, fun(value: any): boolean>? The resource's own kinds,
--- which win over the built-in ones.
---@return boolean
function Keys.IsKind(kind, value, kinds)
    local check = kinds and kinds[kind] or KINDS[kind]
    if check then return check(value) == true end
    return type(value) == kind
end

--- Checks whether a value is of any of some kinds.
---@param accepted string|string[] The kind, or the kinds it may be.
---@param value any The value.
---@param kinds table<string, fun(value: any): boolean>? The resource's own kinds.
---@return boolean
function Keys.IsAnyKind(accepted, value, kinds)
    if type(accepted) == "string" then return Keys.IsKind(accepted, value, kinds) end

    for _, kind in ipairs(accepted) do
        if Keys.IsKind(kind, value, kinds) then return true end
    end

    return false
end

--- Gets the kinds a key takes, for a warning.
---@param accepted string|string[]
---@return string text
local function describe(accepted)
    if type(accepted) == "string" then return accepted end
    return table.concat(accepted, " or ")
end

--- Checks a definition's keys, and copies the ones it takes. False is kept for
--- every key, as the way to clear one.
---@param definition table The definition.
---@param keys table<string, string|string[]> The kind or kinds each known key
--- takes.
---@param options table owner, what, details, kinds, copy (true by default; see
--- guide).
---@return table checked The keys it takes.
function Keys.Check(definition, keys, options)
    local owner = options.owner or NativeLib.RESOURCE
    local what = options.what or "A definition"
    local checked = {}
    for key, value in pairs(definition) do
        local accepted = keys[key]
        if not accepted then
            local details = { { "Key", tostring(key) } }
            for _, row in ipairs(options.details or {}) do
                details[#details + 1] = row
            end

            Util.DebugWarn(owner, what .. " has a key it doesn't take, so it is left out:", details, ("key:%s:%s"):format(what, tostring(key)))
        elseif value == false or Keys.IsAnyKind(accepted, value, options.kinds) then
            checked[key] = options.copy == false and value or Util.Copy(value)
        else
            local details = {
                { "Resource", owner },
                { "Key", tostring(key) },
                { "Takes", describe(accepted) },
            }
            for _, row in ipairs(options.details or {}) do
                details[#details + 1] = row
            end

            Util.Warn(what .. " has a key with the wrong kind of value, so it is left out:", details)
        end
    end

    return checked
end
