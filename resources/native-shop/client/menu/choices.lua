-- What a menu's Sort and Filter rows share: both are a table on the menu's values
-- with a list of choices, and a choice goes by its own id or the item key it reads

local Choices = {}
NativeShop.Choices = Choices

--- Gets a menu's options of a kind: its table under that key of the menu's values,
--- nil when the menu has none or the table lists no choice.
---@param menu table The menu.
---@param key string "sort" or "filter".
---@return table? options
function Choices.GetOptions(menu, key)
    local value = menu.values[key]
    if type(value) == "table" and type(value.options) == "table" and #value.options > 0 then
        return value
    end
    return nil
end

--- Gets a choice's id: its own, else the item key it reads.
---@param choice table The choice.
---@return any id
function Choices.GetId(choice)
    if choice.id ~= nil then return choice.id end
    return choice.key
end

--- Gets one of a menu's choices of a kind by its id.
---@param menu table The menu.
---@param key string "sort" or "filter".
---@param id any The choice's id.
---@return table? choice
---@return integer? index Its place in the options.
function Choices.Find(menu, key, id)
    local options = Choices.GetOptions(menu, key)
    if not options or id == nil then return nil end

    for index, choice in ipairs(options.options) do
        if Choices.GetId(choice) == id then return choice, index end
    end

    return nil
end
