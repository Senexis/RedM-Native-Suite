-- What the satchel shows: the items each resource gave it, by inventory, and the
-- categories (tabs) and folders. Items belong to the resource that gave them, so
-- two resources can fill the same inventory, and a resource that stops takes its
-- items, categories and folders with it. Every change tells the open satchel
-- (Satchel.OnStoreChanged), which redraws what it shows

local Util <const> = NativeLib.Util
local Keys <const> = NativeLib.Keys
local Layout <const> = NativeSatchel.Layout

---@class SatchelRecord
---@field uid integer The item's number, unique while the resource runs; its row's
--- uiItemID.
---@field resource string The resource that gave it.
---@field inventory string The inventory it is in.
---@field id string|number The resource's own id for it.
---@field definition table What the resource gave, its keys checked.
---@field stamp integer When it was added or its count last changed, for Recent.
---@field item table? The definition with the item database's keys filled
--- (Fill.Get).

---@class Store
---@field inventories table<string, SatchelRecord[]> The records of each inventory,
--- in the order they were added.
---@field byUid table<integer, SatchelRecord> Every record, by uid.
---@field categories table[] The categories, the game's first (Layout), then
--- those resources added.
---@field folders table<string, table> The folders, by id.
---@field tagVersion integer Counts changes to the categories and folders, whose
--- tags the item database fill reads.
local Store = {
    inventories = {},
    byUid = {},
    categories = {},
    folders = {},
    tagVersion = 0,
}
NativeSatchel.Store = Store

-- The owner of the game's own categories and folders (Layout)
local GAME <const> = "game"

-- The numbers handed out so far: uids and stamps
local lastUid = 0
local lastStamp = 0

-- What each item key takes: a list of the kinds it may be. Any key may also be
-- false, which keeps the item database from filling it
local ITEM_KEYS <const> = {
    id = { "string", "number" },
    count = { "number" },
    max = { "number" },
    itemDatabase = { "string", "number" },
    category = { "string" },
    categories = { "table" },
    folder = { "string" },
    folderOnly = { "boolean" },
    label = { "text" },
    description = { "text" },
    image = { "image" },
    color = { "string" },
    quality = { "number" },
    special = { "boolean" },
    effects = { "table" },
    value = { "number", "text" },
    valueLabel = { "text" },
    totalValue = { "number", "text" },
    selectionValue = { "number", "text" },
    selectionLabel = { "text" },
    tip = { "text" },
    use = { "text" },
    hold = { "text" },
    drop = { "boolean" },
    discard = { "boolean", "text" },
    send = { "boolean" },
    equipped = { "boolean" },
    disabled = { "boolean" },
    order = { "number" },
    maxCount = { "boolean" },
    useEnabled = { "boolean" },
    useVisible = { "boolean" },
    holdEnabled = { "boolean" },
    holdVisible = { "boolean" },
    discardEnabled = { "boolean" },
    discardVisible = { "boolean" },
    extra1 = { "text" },
    extra1Hold = { "boolean" },
    extra1Enabled = { "boolean" },
    extra1Visible = { "boolean" },
    extra2 = { "text" },
    extra2Hold = { "boolean" },
    extra2Enabled = { "boolean" },
    extra2Visible = { "boolean" },
    valueVisible = { "boolean" },
    indexText = { "text" },
    preview = { "boolean" },
}

-- The item keys of the prompts, which an open's prompts option also gives every
-- item of an inventory
local PROMPT_KEYS <const> = {}
for _, key in ipairs({
    "use",
    "hold",
    "drop",
    "discard",
    "send",
    "useEnabled",
    "useVisible",
    "holdEnabled",
    "holdVisible",
    "discardEnabled",
    "discardVisible",
    "extra1",
    "extra1Hold",
    "extra1Enabled",
    "extra1Visible",
    "extra2",
    "extra2Hold",
    "extra2Enabled",
    "extra2Visible",
}) do
    PROMPT_KEYS[key] = ITEM_KEYS[key]
end

-- The item keys that change where an item shows or whether it does: a change to
-- any other key only rewrites its row and panel, so the focus stays
local PLACE_KEYS <const> = {
    count = true,
    itemDatabase = true,
    category = true,
    categories = true,
    folder = true,
    folderOnly = true,
    order = true,
    image = true,
}

local CATEGORY_KEYS <const> = {
    id = { "string" },
    inventory = { "string" },
    after = { "string" },
    show = { "string" },
    icon = { "string" },
    title = { "text" },
    description = { "text" },
    empty = { "table" },
    locked = { "table" },
    slots = { "number" },
    tags = { "table" },
    lockedImage = { "image" },
    maxItems = { "number" },
    folderItems = { "boolean" },
}

local FOLDER_KEYS <const> = {
    id = { "string" },
    category = { "string" },
    label = { "text" },
    title = { "text" },
    description = { "text" },
    image = { "image" },
    order = { "number" },
    tags = { "table" },
    count = { "number", "boolean" },
    minItems = { "number" },
    openEnabled = { "boolean" },
    extra1 = { "text" },
    extra1Hold = { "boolean" },
    extra1Enabled = { "boolean" },
    extra1Visible = { "boolean" },
    extra2 = { "text" },
    extra2Hold = { "boolean" },
    extra2Enabled = { "boolean" },
    extra2Visible = { "boolean" },
    tip = { "text" },
}

-- The values of a category's show key
local SHOWS <const> = { recent = true, all = true }

--- Copies a definition with the keys it should have, warning about wrong kinds and,
--- in the resource's debug mode, unknown keys (both left out).
---@param definition table The definition, or a patch of one.
---@param keys table What each key takes.
---@param what string What it is, for the warnings: "An item", "A category" or "A
--- folder".
---@param resource string The resource that gave it.
---@return table copy
local function checkKeys(definition, keys, what, resource)
    return Keys.Check(definition, keys, {
        owner = resource,
        what = what,
        details = { { "Id", tostring(definition.id) } },
    })
end

--- Checks the prompt keys an open gives an inventory's items, as an item's keys
--- are checked.
---@param keys table Key -> value.
---@param inventory string The inventory, for the warnings.
---@return table copy
function Store.CheckPromptKeys(keys, inventory)
    return Keys.Check(keys, PROMPT_KEYS, {
        what = "An open's prompts",
        details = { { "Inventory", inventory } },
    })
end

--- Tells the open satchel what changed.
---@param record SatchelRecord? The item whose row alone changed (its count, or a
--- key that doesn't move it); nil when anything else did.
local function changed(record)
    if NativeSatchel.Satchel and NativeSatchel.Satchel.OnStoreChanged then
        NativeSatchel.Satchel.OnStoreChanged(record)
    end
end

--- Gets an inventory's name: "player" when none is given.
---@param inventory any
---@return string
local function getInventory(inventory)
    if type(inventory) == "string" and inventory ~= "" then return inventory end
    return "player"
end

-- ===================================================================
-- Items
-- ===================================================================

--- Gets the records of an inventory.
---@param inventory string
---@return SatchelRecord[]
function Store.GetList(inventory)
    return Store.inventories[inventory] or {}
end

--- Finds a resource's item.
---@param resource string
---@param inventory string
---@param id any
---@return SatchelRecord? record
---@return integer? index Its place in its inventory.
local function find(resource, inventory, id)
    for index, record in ipairs(Store.GetList(inventory)) do
        if record.resource == resource and record.id == id then return record, index end
    end

    return nil, nil
end

--- Checks an item definition.
---@param resource string
---@param definition any
---@return table? definition The checked copy; nil when it can't be used.
local function checkItem(resource, definition)
    if type(definition) ~= "table" or (type(definition.id) ~= "string" and type(definition.id) ~= "number") then
        Util.Warn("An item needs an id, a string or a number. Ignoring it.", {
            { "Resource", resource },
        })
        return nil
    end

    local copy = checkKeys(definition, ITEM_KEYS, "An item", resource)
    copy.count = math.max(math.floor(tonumber(copy.count) or 0), 0)
    return copy
end

--- Adds an item, or replaces the resource's item with the same id, in place.
---@param resource string
---@param inventory any
---@param definition table
---@param quiet boolean? Leaves telling the satchel to the caller.
---@return boolean ok
function Store.AddItem(resource, inventory, definition, quiet)
    inventory = getInventory(inventory)
    local checked = checkItem(resource, definition)
    if not checked then return false end

    lastStamp = lastStamp + 1
    local record = find(resource, inventory, checked.id)
    if record then
        record.definition = checked
        record.item = nil
        record.stamp = lastStamp
    else
        lastUid = lastUid + 1
        record = {
            uid = lastUid,
            resource = resource,
            inventory = inventory,
            id = checked.id,
            definition = checked,
            stamp = lastStamp,
        }

        Store.inventories[inventory] = Store.inventories[inventory] or {}
        table.insert(Store.inventories[inventory], record)
        Store.byUid[record.uid] = record
    end

    if not quiet then
        changed()
    end

    return true
end

--- Replaces a resource's items in an inventory.
---@param resource string
---@param inventory any
---@param items table[]
function Store.SetItems(resource, inventory, items)
    inventory = getInventory(inventory)
    local kept = {}
    for _, definition in ipairs(type(items) == "table" and items or {}) do
        if Store.AddItem(resource, inventory, definition, true) then
            kept[definition.id] = true
        end
    end

    -- Take out the resource's items the new list leaves out
    local list = Store.GetList(inventory)
    for index = #list, 1, -1 do
        local record = list[index]
        if record.resource == resource and not kept[record.id] then
            table.remove(list, index)
            Store.byUid[record.uid] = nil
        end
    end

    changed()
end

--- Checks whether a value is the API's marker that clears a key.
---@param value any
---@return boolean
local function isUnset(value)
    return type(value) == "table" and value.__nativeSatchelUnset == true
end

--- Changes keys of a resource's item. A key set to unset (a table with
--- __nativeSatchelUnset) is cleared.
---@param resource string
---@param inventory any
---@param id any
---@param patch table
---@return boolean ok False when there is no such item.
function Store.UpdateItem(resource, inventory, id, patch)
    local record = find(resource, getInventory(inventory), id)
    if not record or type(patch) ~= "table" then return false end

    local cleared = {}
    local values = {}
    for key, value in pairs(patch) do
        if isUnset(value) then
            cleared[key] = true
        elseif key ~= "id" then
            values[key] = value
        end
    end

    values.id = id
    local checked = checkKeys(values, ITEM_KEYS, "An item", resource)
    checked.id = nil
    for key in pairs(cleared) do
        record.definition[key] = nil
    end

    for key, value in pairs(checked) do
        record.definition[key] = value
    end

    record.definition.count = math.max(math.floor(tonumber(record.definition.count) or 0), 0)
    record.item = nil
    if checked.count ~= nil then
        lastStamp = lastStamp + 1
        record.stamp = lastStamp
    end

    local moved = false
    for key in pairs(checked) do
        moved = moved or PLACE_KEYS[key] == true
    end

    for key in pairs(cleared) do
        moved = moved or PLACE_KEYS[key] == true
    end

    changed(not moved and record or nil)
    return true
end

--- Sets the count of a resource's item.
---@param resource string
---@param inventory any
---@param id any
---@param count number
---@return boolean ok False when there is no such item.
function Store.SetCount(resource, inventory, id, count)
    local record = find(resource, getInventory(inventory), id)
    if not record then return false end

    count = math.max(math.floor(tonumber(count) or 0), 0)
    if record.definition.count == count then return true end

    local wasShown = record.definition.count > 0
    lastStamp = lastStamp + 1
    record.definition.count = count
    record.stamp = lastStamp
    if record.item then
        record.item.count = count
    end

    -- An item that stays shown only needs its row; one that shows or hides changes the
    -- tab
    changed((wasShown and count > 0) and record or nil)
    return true
end

--- Adds to the count of a resource's item, never below 0.
---@param resource string
---@param inventory any
---@param id any
---@param by number
---@return integer? count The new count; nil when there is no such item.
function Store.ChangeCount(resource, inventory, id, by)
    local record = find(resource, getInventory(inventory), id)
    if not record then return nil end

    local count = math.max(record.definition.count + math.floor(tonumber(by) or 0), 0)
    Store.SetCount(resource, inventory, id, count)
    return count
end

--- Takes out a resource's item.
---@param resource string
---@param inventory any
---@param id any
---@return boolean ok False when there is no such item.
function Store.RemoveItem(resource, inventory, id)
    inventory = getInventory(inventory)
    local record, index = find(resource, inventory, id)
    if not record then return false end

    table.remove(Store.inventories[inventory], index)
    Store.byUid[record.uid] = nil
    changed()
    return true
end

--- Gets a copy of a resource's item, as it gave it.
---@param resource string
---@param inventory any
---@param id any
---@return table? item
function Store.GetItem(resource, inventory, id)
    local record = find(resource, getInventory(inventory), id)
    return record and Util.Copy(record.definition) or nil
end

--- Gets copies of a resource's items in an inventory.
---@param resource string
---@param inventory any
---@return table[] items
function Store.GetItems(resource, inventory)
    local items = {}
    for _, record in ipairs(Store.GetList(getInventory(inventory))) do
        if record.resource == resource then
            items[#items + 1] = Util.Copy(record.definition)
        end
    end

    return items
end

--- Takes a resource's items out of an inventory's list.
---@param list table[] The inventory's records.
---@param resource string
---@return boolean removed Whether it had any.
local function removeResourceItems(list, resource)
    local removed = false
    for index = #list, 1, -1 do
        if list[index].resource == resource then
            Store.byUid[list[index].uid] = nil
            table.remove(list, index)
            removed = true
        end
    end

    return removed
end

--- Takes out a resource's items, of one inventory or all.
---@param resource string
---@param inventory string? Every inventory when nil.
---@param quiet boolean? Leaves telling the satchel to the caller.
---@return boolean removed Whether it had any.
function Store.ClearItems(resource, inventory, quiet)
    local removed = false
    for name, list in pairs(Store.inventories) do
        if (inventory == nil or inventory == name) and removeResourceItems(list, resource) then
            removed = true
        end
    end

    if not quiet then
        changed()
    end

    return removed
end

-- ===================================================================
-- Categories and folders
-- ===================================================================

--- Checks a category definition.
---@param resource string
---@param definition any
---@return table? category
local function checkCategory(resource, definition)
    if type(definition) ~= "table" or type(definition.id) ~= "string" then
        Util.Warn("A category needs an id, a string. Ignoring it.", { { "Resource", resource } })
        return nil
    end

    local category = checkKeys(definition, CATEGORY_KEYS, "A category", resource)
    category.inventory = getInventory(category.inventory)
    if category.show ~= nil and not SHOWS[category.show] then
        Util.Warn('A category\'s show is "recent", "all" or nil. Showing its own items.', {
            { "Resource", resource },
            { "Id", category.id },
        })
        category.show = nil
    end

    category.empty = type(category.empty) == "table" and category.empty or {}
    category.locked = type(category.locked) == "table" and category.locked or {}
    category.tags = type(category.tags) == "table" and category.tags or {}
    category.resource = resource
    return category
end

--- Checks a folder definition.
---@param resource string
---@param definition any
---@return table? folder
local function checkFolder(resource, definition)
    if type(definition) ~= "table" or type(definition.id) ~= "string" or type(definition.category) ~= "string" then
        Util.Warn("A folder needs an id and a category, both strings. Ignoring it.", {
            { "Resource", resource },
        })
        return nil
    end

    local folder = checkKeys(definition, FOLDER_KEYS, "A folder", resource)
    folder.tags = type(folder.tags) == "table" and folder.tags or {}
    folder.resource = resource
    return folder
end

--- Gets the game's own category or folder of an id, as Layout lists it.
---@param list table[] Layout.CATEGORIES or Layout.FOLDERS.
---@param id string
---@return table? definition
local function findGame(list, id)
    for _, definition in ipairs(list) do
        if definition.id == id then return definition end
    end

    return nil
end

--- Gets a copy of the game's own category of an id, for a resource that changes it.
---@param id string
---@return table? definition Nil when the game has no such category.
function Store.GetGameCategory(id)
    return Util.Copy(findGame(Layout.CATEGORIES, id))
end

--- Gets a copy of the game's own folder of an id, for a resource that changes it.
---@param id string
---@return table? definition Nil when the game has no such folder.
function Store.GetGameFolder(id)
    return Util.Copy(findGame(Layout.FOLDERS, id))
end

--- Adds a category, or replaces the resource's own or the game's one of the same
--- id until the resource removes it or stops. Another resource's id is refused.
---@param resource string
---@param definition table
---@return boolean ok
function Store.AddCategory(resource, definition)
    local category = checkCategory(resource, definition)
    if not category then return false end

    local index = Util.FindIndex(Store.categories, "id", category.id)
    local existing = index and Store.categories[index]
    if existing and existing.resource ~= resource and existing.resource ~= GAME then
        Util.Warn("Another resource has a category with this id. Ignoring this one.", {
            { "Resource", resource },
            { "Id", category.id },
        })
        return false
    end

    Store.categories[index or #Store.categories + 1] = category
    Store.tagVersion = Store.tagVersion + 1
    changed()
    return true
end

--- Puts the game's own category back in a place, or removes the place's category
--- when the game has none of that id.
---@param index integer
---@param id string
local function restoreCategory(index, id)
    local game = findGame(Layout.CATEGORIES, id)
    if game then
        Store.categories[index] = checkCategory(GAME, game)
    else
        table.remove(Store.categories, index)
    end
end

--- Removes a resource's category; one of the game's it replaced comes back.
---@param resource string
---@param id string
---@return boolean ok
function Store.RemoveCategory(resource, id)
    for index, category in ipairs(Store.categories) do
        if category.id == id and category.resource == resource then
            restoreCategory(index, id)
            Store.tagVersion = Store.tagVersion + 1
            changed()
            return true
        end
    end

    return false
end

--- Gets a category by id.
---@param id string?
---@return table? category
function Store.GetCategory(id)
    for _, category in ipairs(Store.categories) do
        if category.id == id then return category end
    end

    return nil
end

--- Adds a folder, or replaces the resource's own or the game's one of the same id
--- until the resource removes it or stops. Another resource's id is refused.
---@param resource string
---@param definition table
---@return boolean ok
function Store.AddFolder(resource, definition)
    local folder = checkFolder(resource, definition)
    if not folder then return false end

    local existing = Store.folders[folder.id]
    if existing and existing.resource ~= resource and existing.resource ~= GAME then
        Util.Warn("Another resource has a folder with this id. Ignoring this one.", {
            { "Resource", resource },
            { "Id", folder.id },
        })
        return false
    end

    Store.folders[folder.id] = folder
    Store.tagVersion = Store.tagVersion + 1
    changed()
    return true
end

--- Puts the game's own folder of an id back, or removes the folder when the game
--- has none of that id.
---@param id string
local function restoreFolder(id)
    local game = findGame(Layout.FOLDERS, id)
    Store.folders[id] = game and checkFolder(GAME, game) or nil
end

--- Removes a resource's folder; one of the game's it replaced comes back.
---@param resource string
---@param id string
---@return boolean ok
function Store.RemoveFolder(resource, id)
    local folder = Store.folders[id]
    if not folder or folder.resource ~= resource then return false end

    restoreFolder(id)
    Store.tagVersion = Store.tagVersion + 1
    changed()
    return true
end

--- Checks whether a resource gave the satchel any items, tabs or folders.
---@param resource string
---@return boolean
function Store.HasResource(resource)
    for _, list in pairs(Store.inventories) do
        for _, record in ipairs(list) do
            if record.resource == resource then return true end
        end
    end

    for _, category in ipairs(Store.categories) do
        if category.resource == resource then return true end
    end

    for _, folder in pairs(Store.folders) do
        if folder.resource == resource then return true end
    end

    return false
end

--- Forgets everything a resource gave: its items, categories and folders.
---@param resource string
function Store.RemoveResource(resource)
    local removedItems = Store.ClearItems(resource, nil, true)
    local removedTags = false
    for index = #Store.categories, 1, -1 do
        if Store.categories[index].resource == resource then
            restoreCategory(index, Store.categories[index].id)
            removedTags = true
        end
    end

    for id, folder in pairs(Store.folders) do
        if folder.resource == resource then
            restoreFolder(id)
            removedTags = true
        end
    end

    if removedTags then
        Store.tagVersion = Store.tagVersion + 1
    end

    if removedItems or removedTags then
        changed()
    end
end

-- The game's categories and folders
for _, definition in ipairs(Layout.CATEGORIES) do
    Store.AddCategory(GAME, definition)
end

for _, definition in ipairs(Layout.FOLDERS) do
    Store.AddFolder(GAME, definition)
end
