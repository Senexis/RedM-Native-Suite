-- Enums: named values, readable both ways. An enum is a plain table of NAME =
-- value (the game's names hash to their unsigned joaat hash), with methods to go
-- from a value back to its name, list the names and values, and attach more data
-- to each value (attributes). The game's enums every resource needs are in
-- NativeLib.Enums (shared/enums/), one file each

local Util <const> = NativeLib.Util

---@class NativeLibEnum
---@field all table[] Every enum made from a list of names, so hash names can be
--- read for logs.
local Enum = { all = {} }
NativeLib.Enum = Enum

local Registry = {}
Registry.__index = Registry

--- Gets the registry behind an enum table.
---@param enum table The enum table, or the registry itself.
---@return table registry The table that holds the enum's names, attributes and
--- methods.
local function getRegistry(enum)
    local meta = getmetatable(enum)
    return meta and meta.__index or enum
end

--- Makes an enum from a list of names, each given its unsigned hash, or a table of
--- names to values. Hash enums are also listed in Enum.all, for logs.
---@param definition table A list of names, or a table of name -> value.
---@return table enum NAME = value, plus the enum's methods.
function Enum.New(definition)
    -- Give each name its hash, or keep the values given
    local enum = {}
    local names = {}
    local hashed = definition[1] ~= nil
    if hashed then
        for _, name in ipairs(definition) do
            enum[name] = Util.ToUnsigned(joaat(name))
        end
    else
        for name, value in pairs(definition) do
            enum[name] = value
        end
    end

    -- Map each value back to its name
    for name, value in pairs(enum) do
        names[Util.ToUnsigned(value)] = name
    end

    -- Put the methods behind the enum, and list hash enums for logs
    local registry = setmetatable({ names = names, attributes = {}, reverse = {} }, Registry)
    setmetatable(enum, { __index = registry })
    if hashed then
        Enum.all[#Enum.all + 1] = enum
    end

    return enum
end

--- Gets the name of a value, or nil when the enum has none.
---@param value integer? The value to look up.
---@return string? name
function Registry:GetName(value)
    if value == nil then return nil end
    return getRegistry(self).names[Util.ToUnsigned(value)]
end

--- Gets the value of a name, or nil when the enum has none.
---@param name string The name to look up.
---@return integer? value
function Registry:GetValue(name)
    return rawget(self, name)
end

--- Checks whether the enum has a name.
---@param name string The name to look up.
---@return boolean
function Registry:HasName(name)
    return rawget(self, name) ~= nil
end

--- Gets the name of a value, or the value itself (as 0x and eight hex digits) when
--- it has none.
---@param value integer The value to name.
---@return string text
function Registry:ToString(value)
    return self:GetName(value) or ("0x%08X"):format(Util.ToUnsigned(value))
end

--- Gets every value of the enum with its name.
---@return table<integer, string> cases Value -> name.
function Registry:GetCases()
    return getRegistry(self).names
end

--- Gets every value of the enum, in no particular order.
---@return integer[] values
function Registry:GetValues()
    local values = {}
    for value in pairs(getRegistry(self).names) do
        values[#values + 1] = value
    end

    return values
end

--- Attaches data to the enum's values: data maps a name (or a value) to anything.
--- Adds the methods Get<Name>(value) and GetValueFrom<Name>(data) to read it both
--- ways.
---@param attribute string The attribute's name, such as "Scene".
---@param data table Name or value -> the attribute.
function Registry:AddAttribute(attribute, data)
    -- Key the data by value, and keep the way back from data to value
    local registry = getRegistry(self)
    local byValue = {}
    local reverse = {}
    for key, item in pairs(data) do
        local value = type(key) == "string" and rawget(self, key) or key
        if value ~= nil then
            byValue[Util.ToUnsigned(value)] = item
            reverse[item] = value
        end
    end

    -- Store the attribute and add its two methods
    registry.attributes[attribute] = byValue
    registry.reverse[attribute] = reverse
    registry["Get" .. attribute] = function(_, value)
        return value ~= nil and byValue[Util.ToUnsigned(value)] or nil
    end
    registry["GetValueFrom" .. attribute] = function(_, item)
        return reverse[item]
    end
end

--- Gets the names of the bits set in a value of a flag enum, joined with "|". Bits
--- without a name are added as a number.
---@param flags integer The value of the flag enum.
---@return string names "none" when no bit is set.
function Registry:GetFlagNames(flags)
    if not flags or flags == 0 then return "none" end

    local names = {}
    local rest = flags
    for bit = 0, 31 do
        local flag = 1 << bit
        local name = flags & flag ~= 0 and self:GetName(flag)
        if name then
            names[#names + 1] = name
            rest = rest & ~flag
        end
    end

    if rest ~= 0 then
        names[#names + 1] = tostring(rest)
    end

    return table.concat(names, "|")
end
