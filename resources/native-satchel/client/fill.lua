-- The keys an item's itemDatabase name fills, from the game's item database
-- (NativeLib.ItemDatabase): its texts, image, effects, quality and gold tint, its
-- category and folder through the tags, and its prompts, picked as the game's
-- satchel script picks them. A key the item sets itself (false included) is never
-- filled

local Util <const> = NativeLib.Util
local ItemDatabase <const> = NativeLib.ItemDatabase
local Store <const> = NativeSatchel.Store

---@class Fill
local Fill = {}
NativeSatchel.Fill = Fill

-- The inventory item flags the game's satchel reads the quality stars from, best
-- first
local QUALITY_FLAGS <const> = {
    { 1 << 2, 3 }, -- Legendary
    { 1 << 30, 3 }, -- Perfect
    { 1 << 29, 2 }, -- High
    { 1 << 28, 1 }, -- Poor
}

-- The item database's quality tags and the stars each shows, best first: a
-- carcass or pelt has its quality as a tag, not as a flag
local QUALITY_TAGS <const> = {
    { `CI_TAG_ITEM_QUALITY_LEGENDARY`, 3 },
    { `CI_TAG_ITEM_QUALITY_PERFECT`, 3 },
    { `CI_TAG_ITEM_QUALITY_HIGH`, 2 },
    { `CI_TAG_ITEM_QUALITY_POOR`, 1 },
}

-- The tags that give an item the gold tint, besides the game calling it
-- overpowered
local SPECIAL_TAGS <const> = {
    `CI_TAG_ITEM_OVERPOWERED`,
    `CI_TAG_ITEM_QUALITY_LEGENDARY`,
    `CI_TAG_SHOP_ANIMAL_LEGENDARY`,
}

-- The tags the game's satchel script reads a consumable's prompt from (it has no
-- names for them)
local DRINK_TAGS <const> = { -273840653, 238865292, 999632878, 1130235258, 1177617310 }
local EAT_TAGS <const> = { -1915958659, -809056541, 89124942, 1451036371, 1859991422, 1891031775 }

-- The meat the game cooks, but not these two
local NOT_COOKABLE <const> = {
    [Util.ToUnsigned(`PROVISION_ROTTEN_MEAT`)] = true,
    [Util.ToUnsigned(`CONSUMABLE_CORNEDBEEF_CAN`)] = true,
}

--- Gets a tag's unsigned hash.
---@param tag string|integer The tag's name or hash.
---@return integer hash
local function hashTag(tag)
    if type(tag) == "string" then return Util.GetHash(tag) end
    return Util.ToUnsigned(math.tointeger(tag) or 0)
end

-- The category and folder of each tag, by unsigned hash, and the Store.tagVersion
-- they are of
local tagMaps = { version = -1, categories = {}, folders = {} }

--- Gets the category and folder of each tag, read again after the categories or
--- folders changed.
---@return table maps { categories, folders }: ids by unsigned tag hash.
local function getTagMaps()
    if tagMaps.version == Store.tagVersion then return tagMaps end

    tagMaps = { version = Store.tagVersion, categories = {}, folders = {} }
    for _, category in ipairs(Store.categories) do
        for _, tag in ipairs(category.tags) do
            local hash = hashTag(tag)
            tagMaps.categories[hash] = tagMaps.categories[hash] or category.id
        end
    end

    for id, folder in pairs(Store.folders) do
        for _, tag in ipairs(folder.tags) do
            tagMaps.folders[hashTag(tag)] = id
        end
    end

    return tagMaps
end

--- Checks whether an item has any of a list of tags.
---@param info table The item's data.
---@param tags table A list of tag names or hashes.
---@return boolean
local function hasAny(info, tags)
    for _, tag in ipairs(tags) do
        if ItemDatabase.HasTag(info, tag) then return true end
    end

    return false
end

--- Gets the quality stars the game shows for an item.
---@param hash integer The item's hash.
---@param info table The item's data.
---@return integer stars 0 to 3.
local function getQuality(hash, info)
    for _, flag in ipairs(QUALITY_FLAGS) do
        if Util.IsTrue(InventoryIsInventoryItemFlagEnabled(hash, flag[1])) then return flag[2] end
    end

    for _, tag in ipairs(QUALITY_TAGS) do
        if ItemDatabase.HasTag(info, tag[1]) then return tag[2] end
    end

    return 0
end

--- Gets the select prompt the game's satchel shows for an item.
---@param info table The item's data.
---@return string? use
local function getUse(info)
    if ItemDatabase.HasTag(info, `CI_TAG_FOLDER_KIT_WATCHES`) then return "equip" end
    if ItemDatabase.HasTag(info, `CI_TAG_ITEM_CONSUMABLE`) then
        if hasAny(info, DRINK_TAGS) then return "drink" end
        if hasAny(info, EAT_TAGS) then return "eat" end
        return "use"
    end

    if ItemDatabase.HasTag(info, `CI_TAG_ITEM_DOCUMENT`) then return "read" end
    return nil
end

--- Gets the hold prompt the game's satchel shows for an item.
---@param hash integer The item's hash.
---@param info table The item's data.
---@return string? hold
local function getHold(hash, info)
    if ItemDatabase.HasTag(info, `CI_TAG_ITEM_CAN_BREAKDOWN`) then return "breakdown" end
    if not NOT_COOKABLE[Util.ToUnsigned(hash)] and hasAny(info, {
        `CI_TAG_ITEM_MEAT_ANIMAL`,
        `CI_TAG_ITEM_MEAT_FISH`,
    }) then
        return "cook"
    end

    return nil
end

--- Gets the keys the item database fills for an item name.
---@param name string|integer The item's name or hash.
---@return table? keys Nil when the game has no such item.
function Fill.GetDatabaseKeys(name)
    local info = ItemDatabase.Lookup(name)
    if not info then return nil end

    local hash = type(name) == "string" and joaat(name) or name
    local discardable = not ItemDatabase.HasTag(info, `CI_TAG_ITEM_CANNOT_DISCARD`)
    local keys = {
        label = info.altName or info.label,
        description = info.altDescription or info.description,
        image = info.image,
        effects = info.effects,
        quality = getQuality(hash, info),
        special = Util.IsTrue(ItemdatabaseIsOverpoweredItem(hash)) or hasAny(info, SPECIAL_TAGS),
        use = getUse(info),
        hold = getHold(hash, info),
        drop = discardable,
        discard = discardable,
    }

    -- The category and folder of the item's first tag that has one
    local maps = getTagMaps()
    for _, tag in ipairs(info.tags or {}) do
        if not keys.category then
            keys.category = maps.categories[tag[1]]
        end

        if not keys.folder then
            keys.folder = maps.folders[tag[1]]
        end
    end

    return keys
end

--- Fills the keys an item leaves out from the item database's entry of its
--- itemDatabase name, warning once in debug mode when the game has none.
---@param item table The item, a copy of its definition.
---@param record SatchelRecord
local function fillDatabaseKeys(item, record)
    local name = item.itemDatabase
    if not name then return end

    local keys = Fill.GetDatabaseKeys(name)
    if not keys then
        Util.DebugWarn(NativeLib.RESOURCE, "The game's item database has no item by this name. Showing the item as it is.", {
            { "Resource", record.resource },
            { "Item", tostring(record.id) },
            { "Name", tostring(name) },
        }, "itemDatabase:" .. tostring(name))
        return
    end

    for key, value in pairs(keys) do
        if item[key] == nil then
            item[key] = value
        end
    end
end

--- Gets an item as the satchel shows it: its definition with the item database's
--- keys filled, kept until the item or the categories and folders change.
---@param record SatchelRecord
---@return table item
function Fill.Get(record)
    if record.item and record.itemVersion == Store.tagVersion then return record.item end

    local item = {}
    for key, value in pairs(record.definition) do
        item[key] = value
    end

    fillDatabaseKeys(item, record)
    record.item = item
    record.itemVersion = Store.tagVersion
    return item
end
