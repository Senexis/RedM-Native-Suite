-- Game item data from the game's item database (ITEMDATABASE), cut down to what
-- fills an item's keys
--
-- An item with itemDatabase = "<item>" gets its label, description, image,
-- effects, weapon stats, warmth and price from the game unless it sets them
-- itself. Keys it sets later win, and unsetting one brings the game's back

local Util <const> = NativeLib.Util
local Styles <const> = NativeShop.Styles
local Scenes <const> = NativeShop.Scenes

-- The reads themselves are native-lib's (NativeLib.ItemDatabase), which
-- native-satchel and native-catalog share

---@class ItemDatabase
---@field dicts table<string, boolean> The icon dictionaries asked for, by name:
--- the library's.
local ItemDatabase = {
    dicts = NativeLib.ItemDatabase.dicts,
    Lookup = NativeLib.ItemDatabase.Lookup,
}
NativeShop.ItemDatabase = ItemDatabase

--- Prints what the game gave for each of a menu's item database entries, with debug
--- warnings on. Runs on entering a menu, since debug is often turned on later.
---@param menu table The menu.
function ItemDatabase.DumpMenu(menu)
    if not Util.IsDebug(menu.owner) then return end

    for _, item in ipairs(menu.items) do
        local info = item.values.itemDatabase ~= nil and ItemDatabase.Lookup(item.values.itemDatabase)
        if info then
            ItemDatabase.Dump(menu, item, info)
        end
    end
end

--- Prints, as a debug warning, what the game gave for one item database entry.
---@param menu table The menu.
---@param item table The menu's item.
---@param info table The item's item database data.
function ItemDatabase.Dump(menu, item, info)
    local details = Util.GetWhere(menu.key)
    details[#details + 1] = { "Game Data", ItemDatabase.Describe(info) }
    Util.DebugWarn(menu.owner, ("The game gave this data for item '%s'."):format(tostring(item.id)), details)
end

--- Formats a table's entries as sorted "key=value" pairs. Levels with a duration
--- read as "level/duration".
---@param values table? The entries.
---@return string text "none" without entries.
local function formatValues(values)
    if not values then return "none" end

    local parts = {}
    for key, value in pairs(values) do
        if type(value) == "table" then
            parts[#parts + 1] = ("%s=%s/%s"):format(key, value.level, value.duration)
        else
            parts[#parts + 1] = key .. "=" .. tostring(value)
        end
    end

    table.sort(parts)
    return table.concat(parts, " ")
end

--- Joins a list with a separator, or gives "none" for an empty one.
---@param list string[] The entries.
---@param separator string What goes between them.
---@return string text
local function joinOrNone(list, separator)
    if #list == 0 then return "none" end
    return table.concat(list, separator)
end

--- Describes what the game gave for an item, as one line for debug warnings.
---@param info table The item's item database data.
---@return string text The description, on one line.
function ItemDatabase.Describe(info)
    local getName = NativeShop.HashNames.GetName

    -- Describe each texture and whether its dictionary is loaded
    local textures = {}
    for _, texture in ipairs(info.textures) do
        local loaded = texture.dict and Util.IsTrue(HasStreamedTxdLoaded(texture.dict))
        textures[#textures + 1] = ("%s/%s (type %s, %s)"):format(tostring(texture.dict), texture.texture, getName(texture.type), loaded and "loaded" or "not loaded")
    end

    local tags = {}
    for _, tag in ipairs(info.tags or {}) do
        tags[#tags + 1] = getName(tag[1]) .. "/" .. getName(tag[2])
    end

    local labels = {}
    for _, label in ipairs(info.labels or {}) do
        labels[#labels + 1] = ("%s %q"):format(getName(label[2]), Util.GetGameString(label[1]) or "")
    end

    local price = "none"
    if info.price and info.price.gold then
        price = info.price.gold .. " gold"
    elseif info.price then
        price = ("$%.2f"):format(info.price.cash)
    end

    -- The inventory's description key, then the UI data's
    local keys = info.descriptionKeys
    local descriptionKeys = ("inventory 0x%s %q, ui data 0x%s %q"):format(Util.ToHex(keys[1]), tostring(Util.GetGameString(keys[1])), Util.ToHex(keys[2]), tostring(Util.GetGameString(keys[2])))

    local parts = {
        ("label %q"):format(tostring(info.label)),
        ("description %q (keys: %s)"):format(tostring(info.description), descriptionKeys),
        ("brand %q"):format(tostring(info.brand)),
        ("catalog description %q"):format(tostring(info.catalogDescription)),
        "read lines: " .. #(info.readLines or {}),
        "category: " .. getName(info.category),
        "effects: " .. formatValues(info.effects),
        "weapon: " .. formatValues(info.weaponStats),
        "warmth: " .. tostring(info.warmth),
        "price: " .. price,
        "tags: " .. joinOrNone(tags, " "),
        "labels: " .. joinOrNone(labels, " "),
        "textures: " .. joinOrNone(textures, "; "),
    }
    return table.concat(parts, ", ")
end

-- The keys an item database entry fills
local FILLS <const> = {
    "label",
    "description",
    "image",
    "effects",
    "weaponStats",
    "warmth",
    "price",
}

--- Checks whether the item shows a key at all where it is now: the row's image only
--- on styles with one, the details only on scenes that show them.
---@param menu table The menu.
---@param item table The menu's item.
---@param key string The key.
---@return boolean
local function isKeyShown(menu, item, key)
    if key == "label" then return true end
    if key == "image" then
        return Styles.Get(NativeShop.State.GetStyle(menu, item)).byKey.image ~= nil
    end

    return Scenes.Get(menu.values.scene).details[key] == true
end

--- Fills the item's keys from its item database entry. A filled key never covers
--- another (scene clashes): on the weapon scene the game's description and warmth
--- give way to its weapon bars.
---@param menu table The menu.
---@param item table The menu's item.
---@param set table<string, any>? The keys just set by the consumer, which stop
--- being filled.
---@return string[] changed The keys it changed.
function ItemDatabase.Fill(menu, item, set)
    -- Stop filling the keys the consumer just set
    item.filled = item.filled or {}
    if set then
        for key in pairs(set) do
            if key ~= "itemDatabase" then
                item.filled[key] = nil
            end
        end
    end

    local info = false
    if item.values.itemDatabase ~= nil then
        info = ItemDatabase.Lookup(item.values.itemDatabase)
        if not info then
            Util.Warn(("The game has no item '%s' for the itemDatabase key. Ignoring it."):format(tostring(item.values.itemDatabase)), Util.GetWhere(menu.key, item.id))
        end
    end

    -- Work out the value each key wants, with false for a key the item sets itself
    local want = {}
    for _, key in ipairs(FILLS) do
        if item.values[key] == nil or item.filled[key] then
            want[key] = info and isKeyShown(menu, item, key) and info[key] or nil
        else
            want[key] = false
        end
    end

    -- Leave out a filled key that would cover another on the scene
    for _, clash in ipairs(Scenes.Get(menu.values.scene).clashes) do
        local first = clash[1]
        local second = clash[2]
        local hasFirst = want[first] or want[first] == false and item.values[first] ~= nil
        local hasSecond = want[second] or want[second] == false and item.values[second] ~= nil
        if hasFirst and hasSecond then
            if want[first] then
                want[first] = nil
            elseif want[second] then
                want[second] = nil
            end
        end
    end

    -- Write the filled keys, noting the ones that changed
    local changed = {}
    for _, key in ipairs(FILLS) do
        local value = want[key]
        if value ~= false then
            if not Util.IsEqual(item.values[key], value) then
                changed[#changed + 1] = key
            end

            item.values[key] = Util.Copy(value)
            item.filled[key] = value ~= nil or nil
        end
    end

    return changed
end

--- Waits briefly for the item database icons' dictionaries before the shop
--- launches, up to a second in all.
function ItemDatabase.Load()
    local deadline = GetGameTimer() + 1000
    for dict in pairs(ItemDatabase.dicts) do
        RequestStreamedTxd(dict, false)
        Util.WaitFor(function()
            return Util.IsTrue(HasStreamedTxdLoaded(dict))
        end, math.max(0, deadline - GetGameTimer()))
    end
end
