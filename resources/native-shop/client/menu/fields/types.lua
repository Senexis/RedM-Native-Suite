-- Value types for validation. Each check returns true when the value is fine, or
-- false and a short reason: what the value should be. Definitions and patches are
-- always checked; a bad key logs one warning and is ignored

local Util <const> = NativeLib.Util

local Types = {}
NativeShop.Types = Types

--- Checks whether a value is a whole number, integer or float.
---@param value any The value.
---@return boolean
local function isInt(value)
    return math.type(value) == "integer" or (type(value) == "number" and value == math.floor(value))
end

--- Checks an image value.
---@param value any The value.
---@return boolean ok Whether the value is valid.
---@return string? reason What the value should be.
local function checkImage(value)
    if Util.ReadImage(value) then return true end

    return false, 'an image: { "dict", "texture" } or { dict = "...", texture = "..." }'
end

local checks = {
    any = function()
        return true
    end,
    text = function(value)
        if Util.IsText(value) then return true end
        return false, "a text (string, NativeShop.GetText, NativeShop.GetGameText or NativeShop.Format...)"
    end,
    bool = function(value)
        if type(value) == "boolean" then return true end
        return false, "true or false"
    end,
    -- false alone, for keys that take false to turn something off
    ["false"] = function(value)
        if value == false then return true end
        return false, "false"
    end,
    number = function(value)
        if type(value) == "number" then return true end
        return false, "a number"
    end,
    int = function(value)
        if isInt(value) then return true end
        return false, "a whole number"
    end,
    string = function(value)
        if type(value) == "string" then return true end
        return false, "a string"
    end,
    image = checkImage,
    color = function(value)
        if type(value) == "string" then return true end
        return false, 'a color name such as "COLOR_YELLOW"'
    end,
    -- Handler functions arrive as handler slots (strings) from api.lua
    handler = function(value)
        if type(value) == "string" then return true end
        return false, "a function"
    end,
    table = function(value)
        if type(value) == "table" then return true end
        return false, "a table"
    end,
    list = function(value)
        if type(value) == "table" then return true end
        return false, "a list"
    end,
    menuRef = function(value)
        if type(value) == "string" then return true end
        return false, "a menu id or handle"
    end,
}

--- Creates a check for "one of these strings".
---@param ... string The allowed values.
---@return fun(value: any): boolean, string? check
function Types.CreateOneOfCheck(...)
    local allowed = {}
    local names = {}
    for _, name in ipairs({ ... }) do
        allowed[name] = true
        names[#names + 1] = ('"%s"'):format(name)
    end

    local reason = "one of " .. table.concat(names, ", ")

    return function(value)
        if allowed[value] then return true end

        return false, reason
    end
end

--- Creates a check for a number in min..max.
---@param min number The lowest value that passes.
---@param max number The highest value that passes.
---@param whole boolean? Whether only whole numbers pass.
---@return fun(value: any): boolean, string? check
function Types.CreateRangeCheck(min, max, whole)
    return function(value)
        if type(value) ~= "number" or (whole and not isInt(value)) then
            return false, ("a %s from %s to %s"):format(whole and "whole number" or "number", min, max)
        end

        if value < min or value > max then return false, ("from %s to %s"):format(min, max) end

        return true
    end
end

--- Creates a check that accepts what any of the given checks accepts.
---@param ... string|function Checks, by name or function.
---@return fun(value: any): boolean, string? check
function Types.CreateEitherCheck(...)
    local alternatives = { ... }

    return function(value)
        for _, alternative in ipairs(alternatives) do
            if Types.Check(alternative, value) then return true end
        end

        -- Say what each alternative wanted, only once none took it
        local reasons = {}
        for _, alternative in ipairs(alternatives) do
            reasons[#reasons + 1] = select(2, Types.Check(alternative, value))
        end

        return false, table.concat(reasons, " or ")
    end
end

--- Creates a check for a table with known keys; unknown keys are reported by name.
---@param fields table<any, string|function> The check of each key.
---@param options table? Takes what (the reason given for a non-table) and need (a
--- check of the whole table).
---@return fun(value: any): boolean, string? check
function Types.CreateShapeCheck(fields, options)
    options = options or {}

    return function(value)
        if type(value) ~= "table" then return false, options.what or "a table" end

        for key, fieldValue in pairs(value) do
            local fieldCheck = fields[key]
            if fieldCheck == nil then
                return false, ("only known keys, not '%s'"):format(tostring(key))
            end

            local ok, why = Types.Check(fieldCheck, fieldValue)
            if not ok then return false, ("'%s' as %s"):format(tostring(key), why) end
        end

        if options.need then
            local ok, why = options.need(value)
            if not ok then return false, why end
        end

        return true
    end
end

--- Creates a check for a list whose elements pass a check.
---@param elementCheck string|function The elements' check, by name or function.
---@param what string? The reason given for a non-table.
---@return fun(value: any): boolean, string? check
function Types.CreateListCheck(elementCheck, what)
    return function(value)
        if type(value) ~= "table" then return false, what or "a list" end

        for index, element in ipairs(value) do
            local ok, why = Types.Check(elementCheck, element)
            if not ok then return false, ("entry %d as %s"):format(index, why) end
        end

        return true
    end
end

--- Runs a check by name or function. Anything else, such as an unknown name,
--- passes.
---@param check string|function? The check, by name or function.
---@param value any The value to check.
---@return boolean ok Whether the value is valid.
---@return string? reason What the value should be.
function Types.Check(check, value)
    if type(check) == "string" then
        check = checks[check]
    end

    if type(check) ~= "function" then return true end
    return check(value)
end

-- A rank badge: a number, or { level, texture } with the badge's texture in
-- menu_textures
checks.rank = Types.CreateEitherCheck(
    "int",
    Types.CreateShapeCheck({ level = "int", texture = "string" }, {
        need = function(value)
            if value.level == nil then return false, "a rank with a 'level'" end
            return true
        end,
    })
)

Types.checks = checks
