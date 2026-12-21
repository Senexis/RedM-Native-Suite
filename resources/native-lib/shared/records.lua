-- Plain records a resource keeps for what it shows (a role, a pass, a card): each
-- key has a rule of { check, want, clearable }, a record is made from its
-- defaults and a definition's keys, and one key is set after its rule accepts the
-- value. The resource marks its screens to be written again after a set

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text

---@class NativeLibRecords
local Records = {}
NativeLib.Records = Records

--- Checks that a value is a list of texts, or false for none.
---@param value any The value.
---@return boolean
function Records.IsTextList(value)
    if value == false then return true end
    if type(value) ~= "table" then return false end

    for index, text in pairs(value) do
        if math.type(index) ~= "integer" or not Text.IsText(text) then return false end
    end

    return true
end

--- Checks a key and its value against the rules.
---@param rules table<string, table> The keys and their { check, want } rules.
---@param key string The key.
---@param value any The value.
---@return string? problem
local function checkValue(rules, key, value)
    local rule = rules[key]
    if not rule then return ("%q isn't a key here"):format(tostring(key)) end
    if not rule.check(value) then return ("%s should be %s"):format(key, rule.want) end
end

--- Checks a table of keys against their rules.
---@param values table The keys and values.
---@param rules table<string, table> The keys and their { check, want } rules.
---@param skip table<string, boolean> Keys checked elsewhere.
---@return string? problem
function Records.Check(values, rules, skip)
    for key, value in pairs(values) do
        if not skip[key] then
            local problem = checkValue(rules, key, value)
            if problem then return problem end
        end
    end
end

--- Makes a record from its defaults and a definition's keys.
---@param defaults table The keys and their default values.
---@param definition table The keys the definition gave.
---@return table record
function Records.Create(defaults, definition)
    local record = {}
    for key, default in pairs(defaults) do
        local given = definition[key]
        if given == nil then
            record[key] = Util.Copy(default)
        else
            record[key] = Util.Copy(given)
        end
    end

    return record
end

--- Sets one key of a record after checking it against its rule. A nil value
--- clears a key whose rule is clearable.
---@param target table The record.
---@param rules table<string, table> The keys and their { check, want, clearable }
--- rules.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function Records.Set(target, rules, key, value)
    local rule = rules[key]
    if value == nil and rule and rule.clearable then
        target[key] = nil
        return true
    end

    local problem = checkValue(rules, key, value)
    if problem then return false, problem end

    target[key] = Util.Copy(value)
    return true
end

--- Gets the position of a record in a list.
---@param list table[] The records.
---@param record table The record.
---@return integer? position Nil when the list doesn't hold it.
local function findPosition(list, record)
    for position, entry in ipairs(list) do
        if entry == record then return position end
    end
end

--- Puts a record in a list: in the place of the record it replaces, or at the end.
---@param list table[] The records.
---@param record table The record to put.
---@param replaced table? The record it replaces, when the list has one.
function Records.Put(list, record, replaced)
    local position = replaced and findPosition(list, replaced)
    if position then
        list[position] = record
    else
        list[#list + 1] = record
    end
end

--- Takes a record out of a list.
---@param list table[] The records.
---@param record table The record.
function Records.Remove(list, record)
    local position = findPosition(list, record)
    if position then
        table.remove(list, position)
    end
end
