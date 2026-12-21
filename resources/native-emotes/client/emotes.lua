-- The store of every resource's emotes: what each category holds and in which
-- order, and the emote each slot shows. Emotes are kept by key ("resource:id"), so
-- two resources may use the same id. Each emote key is a field the wheel shows;
-- handlers stay in their own resource, and an emote only says whether it has one

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Categories <const> = NativeEmotes.Categories

-- The keys of a definition that are true or false
local BOOLEAN_KEYS <const> = { "favorite", "favoritable", "favoriteVisible", "sample" }

-- The keys of a definition that keep what they are given, or nil for false
local PLAIN_KEYS <const> = { "label", "description", "image", "order", "disabled", "favoriteText" }

-- The kit emote description keys the game uses, after the emote's own name
local DESCRIPTION_SUFFIXES <const> = { "_DESC", "_DESCRIPTION" }

---@class EmoteRecord
---@field key string "resource:id".
---@field resource string The resource that added it.
---@field id string Its id within that resource.
---@field category string "actions", "taunts", "reactions" or "greets".
---@field label any Its name, as any text.
---@field description any Its description, as any text, or nil.
---@field image table? { dict, texture }.
---@field emote integer? The kit emote's hash.
---@field emoteName string? The kit emote's name, when given by name.
---@field order number? Sorts the category, lower first.
---@field disabled any False, true, or a text shown instead of the description.
---@field favorite boolean? Whether the wheel marks it as its slot's favorite, and
--- starts the slot on it.
---@field favoritable boolean? False hides the Favor prompt while it is focused.
---@field favoriteVisible boolean? Shows or hides the Favor prompt apart from
--- whether it works; nil follows favoritable.
---@field favoriteText any The Favor prompt's text while it is focused; nil for the
--- game's Favor or Unfavor.
---@field sample boolean? Whether its slot shows the button prompt; nil while it
--- isn't disabled.
---@field hasHandler boolean Whether its resource has an onUse handler for it.
---@field added integer When it was added, to keep the order for equal orders.

---@class Emotes
---@field byKey table<string, EmoteRecord> Every emote, by key.
---@field lists table<string, EmoteRecord[]> Each category's emotes, in wheel
--- order.
---@field shown table<string, integer> The index each category's slot shows.
local Emotes = {
    byKey = {},
    lists = {},
    shown = {},
}
NativeEmotes.Emotes = Emotes

for _, category in pairs(Categories:GetCases()) do
    Emotes.lists[category] = {}
end

local addedCount = 0

-- The keys a definition or patch may have
local KEYS <const> = {
    id = true,
    category = true,
    label = true,
    description = true,
    image = true,
    emote = true,
    order = true,
    disabled = true,
    favorite = true,
    favoritable = true,
    favoriteVisible = true,
    favoriteText = true,
    sample = true,
    hasHandler = true,
}

--- Gets the detail lines that name an emote, for warnings.
---@param resource string The resource that added it.
---@param id any Its id.
---@return table details
local function getDetails(resource, id)
    return {
        { "Resource", resource },
        { "Emote", tostring(id) },
    }
end

--- Gets the game's description key for a kit emote, when the game has one.
---@param name string The kit emote's name.
---@return string? key
local function getKitDescriptionKey(name)
    for _, suffix in ipairs(DESCRIPTION_SUFFIXES) do
        local key = name .. suffix
        if Util.IsTrue(DoesTextLabelExist(key)) then return key end
    end

    return nil
end

--- Sorts a category's emotes by order, then by when they were added.
---@param category string The category.
local function sortList(category)
    table.sort(Emotes.lists[category], function(left, right)
        local leftOrder = left.order or math.huge
        local rightOrder = right.order or math.huge
        if leftOrder ~= rightOrder then return leftOrder < rightOrder end

        return left.added < right.added
    end)
end

--- Checks whether a value is the API's marker that clears a key.
---@param value any
---@return boolean
local function isUnset(value)
    return type(value) == "table" and value.__nativeEmotesUnset == true
end

--- Splits a definition or patch into the keys it sets and the keys it clears
--- (NativeEmotes.unset), warning about a key emotes don't have.
---@param definition table The definition or patch.
---@param details table The detail lines for warnings.
---@return table? values The keys it sets; nil when a key is wrong.
---@return table clears The keys it clears, as keys.
local function splitKeys(definition, details)
    local values = {}
    local clears = {}
    for key, value in pairs(definition) do
        if not KEYS[key] then
            Util.Warn(("Emotes have no %s key. Ignoring the change."):format(tostring(key)), details)
            return nil, clears
        end

        if isUnset(value) then
            clears[key] = true
        else
            values[key] = value
        end
    end

    if clears.category or clears.id then
        Util.Warn("An emote's id and category can't be cleared. Ignoring the change.", details)
        return nil, clears
    end

    return values, clears
end

--- Reads the kit emote a definition names, and the game's texts for it.
---@param emote any The definition's emote: false, a name or a hash.
---@return table? changes The record's emote and emoteName; nil when it is wrong.
local function readKitEmote(emote)
    if emote == false then
        return { emote = false, emoteName = false }
    elseif type(emote) == "string" then
        return { emote = Util.ToUnsigned(joaat(emote)), emoteName = emote }
    elseif type(emote) == "number" then
        return { emote = Util.ToUnsigned(emote), emoteName = false }
    end

    return nil
end

--- Checks whether a definition's image is { dictionary, texture }.
---@param image any
---@return boolean
local function isImage(image)
    if type(image) ~= "table" or type(image[1]) ~= "string" then return false end

    return type(image[2]) == "string" or type(image[2]) == "number"
end

--- Checks the keys a definition sets, warning about the first that is wrong.
---@param definition table The definition or patch, split.
---@param details table The detail lines for warnings.
---@return table? changes The category and emote the record takes; nil when a key
--- is wrong.
local function checkDefinition(definition, details)
    local changes = {}
    if definition.category ~= nil then
        if not Categories:HasName(definition.category) then
            Util.Warn('An emote\'s category is "actions", "taunts", "reactions" or "greets". Ignoring it.', details)
            return nil
        end

        changes.category = definition.category
    end

    if definition.emote ~= nil then
        local kit = readKitEmote(definition.emote)
        if not kit then
            Util.Warn("An emote's emote is a kit emote's name or hash. Ignoring it.", details)
            return nil
        end

        changes.emote = kit.emote
        changes.emoteName = kit.emoteName
    end

    for _, key in ipairs(BOOLEAN_KEYS) do
        if definition[key] ~= nil and type(definition[key]) ~= "boolean" then
            Util.Warn(("An emote's %s is true or false. Ignoring it."):format(key), details)
            return nil
        end
    end

    if definition.image ~= nil and definition.image ~= false and not isImage(definition.image) then
        Util.Warn("An emote's image is { dictionary, texture }. Ignoring it.", details)
        return nil
    end

    return changes
end

--- Fills an emote's record from a definition's keys, checking each. Keys the
--- definition leaves out keep what the record has.
---@param record EmoteRecord The record to fill.
---@param definition table The definition or patch.
---@param details table The detail lines for warnings.
---@return boolean ok False when a key is wrong; the record is then left as it was.
local function applyKeys(record, definition, details)
    local clears
    definition, clears = splitKeys(definition, details)
    if not definition then return false end

    local changes = checkDefinition(definition, details)
    if not changes then return false end

    for key, value in pairs(changes) do
        record[key] = value or nil
    end

    for _, key in ipairs(PLAIN_KEYS) do
        if definition[key] ~= nil then
            record[key] = definition[key] or nil
        end
    end

    -- False is kept by these: it hides what nil shows
    for _, key in ipairs(BOOLEAN_KEYS) do
        if definition[key] ~= nil then
            record[key] = definition[key]
        end
    end

    if definition.hasHandler ~= nil then
        record.hasHandler = definition.hasHandler == true
    end

    for key in pairs(clears) do
        record[key] = nil
        if key == "emote" then
            record.emoteName = nil
        end
    end

    return true
end

--- Gets an emote's name: its own label, or the game's name for its kit emote.
---@param record EmoteRecord The emote.
---@return any text Any text, or nil when it has none.
function Emotes.GetLabel(record)
    if record.label ~= nil then return record.label end
    if record.emoteName and Util.IsTrue(DoesTextLabelExist(record.emoteName)) then
        return Text.GetGameText(record.emoteName)
    end

    return nil
end

--- Gets an emote's description: its disabled text, its own description, or the
--- game's for its kit emote.
---@param record EmoteRecord The emote.
---@return any text Any text, or nil when it has none.
function Emotes.GetDescription(record)
    if record.disabled ~= nil and record.disabled ~= true and record.disabled ~= false then
        return record.disabled
    end

    if record.description ~= nil then return record.description end
    if record.emoteName then
        local key = getKitDescriptionKey(record.emoteName)
        if key then return Text.GetGameText(key) end
    end

    return nil
end

--- Adds an emote from a resource's definition.
---@param resource string The resource that adds it.
---@param definition table The emote's definition, without functions.
---@return boolean ok False when it was not added; a warning says why.
function Emotes.Add(resource, definition)
    local details = getDetails(resource, definition and definition.id)
    if type(definition) ~= "table" then
        Util.Warn("An emote's definition is a table. Not adding it.", details)
        return false
    end

    -- Check what every emote needs
    if type(definition.id) ~= "string" or definition.id == "" then
        Util.Warn("An emote needs an id. Not adding it.", details)
        return false
    end

    if definition.category == nil then
        Util.Warn("An emote needs a category. Not adding it.", details)
        return false
    end

    local key = resource .. ":" .. definition.id
    if Emotes.byKey[key] then
        Util.Warn("An emote with this id is already added. Not adding it again.", details)
        return false
    end

    -- Fill the record, then put it in its category
    addedCount = addedCount + 1
    local record = {
        key = key,
        resource = resource,
        id = definition.id,
        hasHandler = false,
        added = addedCount,
    }
    if not applyKeys(record, definition, details) then return false end

    if Emotes.GetLabel(record) == nil then
        Util.Warn("An emote needs a label, or a kit emote the game has a name for. Not adding it.", details)
        return false
    end

    Emotes.byKey[key] = record
    local list = Emotes.lists[record.category]
    list[#list + 1] = record
    sortList(record.category)
    return true
end

--- Changes an emote's keys.
---@param resource string The resource that added it.
---@param id string Its id.
---@param patch table The keys to change; NativeEmotes.unset clears one.
---@return boolean ok
function Emotes.Update(resource, id, patch)
    local record = Emotes.byKey[resource .. ":" .. tostring(id)]
    local details = getDetails(resource, id)
    if not record then
        Util.Warn("No emote has this id. Not changing it.", details)
        return false
    end

    -- Moving to another category takes it out of the old one
    local previous = record.category
    if not applyKeys(record, patch or {}, details) then return false end

    if record.category ~= previous then
        Emotes.RemoveFromList(record, previous)
        local list = Emotes.lists[record.category]
        list[#list + 1] = record
    end

    sortList(record.category)
    return true
end

--- Takes an emote out of a category's list, keeping the slot on the emote it showed
--- when it can.
---@param record EmoteRecord The emote.
---@param category string The category it is in.
function Emotes.RemoveFromList(record, category)
    local list = Emotes.lists[category]
    for index, other in ipairs(list) do
        if other == record then
            table.remove(list, index)
            local shown = Emotes.shown[category]
            if shown and shown > index then
                Emotes.shown[category] = shown - 1
            end

            break
        end
    end
end

--- Removes an emote.
---@param resource string The resource that added it.
---@param id string Its id.
---@return boolean ok False when there was no such emote.
function Emotes.Remove(resource, id)
    local key = resource .. ":" .. tostring(id)
    local record = Emotes.byKey[key]
    if not record then return false end

    Emotes.byKey[key] = nil
    Emotes.RemoveFromList(record, record.category)
    return true
end

--- Removes every emote a resource added.
---@param resource string The resource.
---@return boolean any Whether it had any.
function Emotes.RemoveResource(resource)
    local ids = {}
    for _, record in pairs(Emotes.byKey) do
        if record.resource == resource then
            ids[#ids + 1] = record.id
        end
    end

    for _, id in ipairs(ids) do
        Emotes.Remove(resource, id)
    end

    return #ids > 0
end

--- Gets the emote a category's slot shows, with where it is in the category.
---@param category string The category.
---@return EmoteRecord? record Nil when the category is empty.
---@return integer index Its 1-based place, or 0.
---@return integer count How many emotes the category holds.
function Emotes.GetShown(category)
    local list = Emotes.lists[category]
    local count = #list
    if count == 0 then return nil, 0, 0 end

    local index = Emotes.shown[category]
    if not index or index < 1 or index > count then
        index = 1
        Emotes.shown[category] = index
    end

    return list[index], index, count
end

--- Shows a category's next emote, wrapping round.
---@param category string The category.
---@return boolean moved False when it holds fewer than two.
function Emotes.Cycle(category)
    local _, index, count = Emotes.GetShown(category)
    if count < 2 then return false end

    Emotes.shown[category] = index % count + 1
    return true
end

--- Puts every slot back on its favorite (the first emote set as one), or its first
--- emote, as each open of the wheel starts.
function Emotes.ResetShown()
    for category, list in pairs(Emotes.lists) do
        Emotes.shown[category] = 1
        for index, record in ipairs(list) do
            if record.favorite then
                Emotes.shown[category] = index
                break
            end
        end
    end
end

--- Checks whether an emote is marked as its slot's favorite.
---@param record EmoteRecord? The emote.
---@return boolean
function Emotes.IsFavorite(record)
    return record ~= nil and record.favorite == true
end

--- Checks whether any category holds an emote.
---@return boolean
function Emotes.HasAny()
    for _, list in pairs(Emotes.lists) do
        if #list > 0 then return true end
    end

    return false
end
