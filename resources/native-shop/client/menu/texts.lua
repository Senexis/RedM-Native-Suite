-- Texts by convention: a menu or item with a textKey takes the texts its resource
-- has under that key, for the fields it doesn't set itself. textKey =
-- "store.beans" gives an item store.beans.label, .description and .tooltip, and a
-- menu store.title's title and .subtitle, as translated texts, so they follow the
-- language; textValues fills their placeholders. A field the definition sets wins
-- over the text, and the text wins over what an item database entry fills

local Translations <const> = NativeLib.Translations
local Util <const> = NativeLib.Util

local Texts = {}
NativeShop.Texts = Texts

-- The fields a textKey fills, by record kind
Texts.FIELDS = {
    item = { "label", "description", "tooltip" },
    menu = { "title", "subtitle" },
}

--- Fills one of a record's text fields from its text, when the field is empty or
--- one we or the item database filled, and clears one we filled that has no text
--- anymore.
---@param menu table The menu, or the item's menu.
---@param record table The menu or the item.
---@param field string The field, such as "label".
---@param key string? The field's text key; nil when the resource has no such text.
---@return boolean changed Whether the field's value changed.
local function fillField(menu, record, field, key)
    local values = record.values
    local filledByDatabase = record.filled and record.filled[field]
    if values[field] ~= nil and not record.textFilled[field] and not filledByDatabase then
        return false
    end

    local want = nil
    if key then
        want = { __nativeText = key, resource = menu.owner, values = values.textValues }
    end

    if not want and not record.textFilled[field] then return false end

    local changed = not Util.IsEqual(values[field], want)
    values[field] = want
    record.textFilled[field] = want ~= nil or nil
    if want and filledByDatabase then
        record.filled[field] = nil
    end

    return changed
end

--- Warns that a record's textKey has none of the texts it fills.
---@param kind string "item" or "menu".
---@param menu table The menu, or the item's menu.
---@param record table The menu or the item.
---@param textKey string The record's textKey.
local function warnNoTexts(kind, menu, record, textKey)
    local fields = {}
    for index, field in ipairs(Texts.FIELDS[kind]) do
        fields[index] = textKey .. "." .. field
    end

    local details = Util.GetWhere(menu.key, kind == "item" and record.id or nil)
    details[#details + 1] = { "Looked for", table.concat(fields, ", ") }
    Util.Warn(("The textKey '%s' has no texts. Ignoring it."):format(textKey), details)
end

--- Fills a menu's or item's text fields from its textKey, and clears the ones it
--- filled before when the key no longer has them. Fields the definition sets itself
--- stay as they are.
---@param kind string "item" or "menu".
---@param menu table The menu, or the item's menu.
---@param record table The menu or the item.
---@param set table<string, boolean>? The keys the definition or a patch just set,
--- which stop being filled.
---@return string[] changed The fields whose value changed.
function Texts.Fill(kind, menu, record, set)
    -- Stop filling the fields the definition just set
    record.textFilled = record.textFilled or {}
    if set then
        for key in pairs(set) do
            record.textFilled[key] = nil
        end
    end

    -- Fill each field from its text under the key
    local textKey = record.values.textKey
    local changed = {}
    local found = false
    for _, field in ipairs(Texts.FIELDS[kind]) do
        local key = textKey and textKey .. "." .. field
        local has = key ~= nil and Translations.Has(menu.owner, key)
        found = found or has
        if fillField(menu, record, field, has and key or nil) then
            changed[#changed + 1] = field
        end
    end

    if textKey and not found then
        warnNoTexts(kind, menu, record, textKey)
    end

    return changed
end
