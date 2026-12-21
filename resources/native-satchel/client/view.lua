-- What an open satchel shows: its tabs, the grid of a tab (items, folder tiles,
-- then the empty and locked slots of a satchel with a capacity) and the list of an
-- open folder, in order

local Store <const> = NativeSatchel.Store
local Fill <const> = NativeSatchel.Fill

---@class View
local View = {}
NativeSatchel.View = View

-- The most tabs the game's satchel has room for
local MAX_TABS <const> = 11

-- The grid's row width, and the fewest slots a satchel with a capacity shows
local ROW_WIDTH <const> = 4
local MIN_SLOTS <const> = 16

-- The category of items that have none of their own (and none from the item
-- database)
local DEFAULT_CATEGORY <const> = "provisions"

-- The fewest items a folder needs to show as a tile, unless it sets minItems; with
-- fewer, its items show on their own
local MIN_FOLDER_ITEMS <const> = 2

-- The most items a Recent tab shows, unless it sets maxItems
local RECENT_COUNT <const> = 16

-- The image of a locked slot, past a category's slots, unless it sets lockedImage
local LOCKED_IMAGE <const> = { "generic_textures", "lock" }

--- Adds a tab to an ordered list, then the tabs that follow it, once each.
---@param state table { ordered, placed, followers }.
---@param category table
local function placeTab(state, category)
    if state.placed[category] then return end

    state.placed[category] = true
    state.ordered[#state.ordered + 1] = category
    for _, follower in ipairs(state.followers[category.id] or {}) do
        placeTab(state, follower)
    end
end

--- Orders one inventory's tabs: each in the order it was added, except a tab with
--- an after key, which follows the tab of that id.
---@param list table[] The inventory's categories, in the order they were added.
---@return table[] ordered
local function placeAfter(list)
    local ids = {}
    for _, category in ipairs(list) do
        ids[category.id] = true
    end

    local state = { ordered = {}, placed = {}, followers = {} }
    local follows = {}
    for _, category in ipairs(list) do
        local after = category.after
        if after ~= nil and after ~= category.id and ids[after] then
            follows[category] = true
            state.followers[after] = state.followers[after] or {}
            local group = state.followers[after]
            group[#group + 1] = category
        end
    end

    for _, category in ipairs(list) do
        if not follows[category] then
            placeTab(state, category)
        end
    end

    -- Tabs that follow each other in a loop keep the order they were added
    for _, category in ipairs(list) do
        placeTab(state, category)
    end

    return state.ordered
end

--- Groups the categories of an open's inventories by inventory.
---@param inventories table<string, boolean> The open's inventories, as a set.
---@return string[] order The inventories, in the order their first category was
--- added.
---@return table<string, table[]> byInventory Each inventory's categories.
local function groupByInventory(inventories)
    local order = {}
    local byInventory = {}
    for _, category in ipairs(Store.categories) do
        local inventory = category.inventory
        if inventories[inventory] then
            if not byInventory[inventory] then
                byInventory[inventory] = {}
                order[#order + 1] = inventory
            end

            local list = byInventory[inventory]
            list[#list + 1] = category
        end
    end

    return order, byInventory
end

--- Adds a tab to the open's tabs, or warns that it is left out when they are full.
---@param categories table[] The tabs so far.
---@param category table The tab to add.
local function addTab(categories, category)
    if #categories >= MAX_TABS then
        NativeLib.Util.Warn("The satchel has room for 11 tabs. Leaving out the rest.", {
            { "Left out", category.id },
        })
        return
    end

    categories[#categories + 1] = category
end

--- Gets the tabs of an open: the categories of its inventories, at most 11. Each
--- inventory's tabs stay together, in the order they were added or after the tab
--- their after key names, so a tab added to the player's inventory later still
--- comes before the horse's.
---@param inventories table<string, boolean> The open's inventories, as a set.
---@return table[] categories
function View.GetCategories(inventories)
    local order, byInventory = groupByInventory(inventories)
    local categories = {}
    for _, inventory in ipairs(order) do
        for _, category in ipairs(placeAfter(byInventory[inventory])) do
            addTab(categories, category)
        end
    end

    return categories
end

--- Gets the folder an item shows in, when the folder exists.
---@param item table The item, filled.
---@return table? folder
local function getFolder(item)
    return item.folder and Store.folders[item.folder] or nil
end

--- Gets the picture of an item's tile: its own, or its folder's for an item with
--- none, such as a folderOnly item shown outside its folder.
---@param item table The item, filled.
---@return table? image
function View.GetItemImage(item)
    if item.image then return item.image end

    local folder = getFolder(item)
    return folder and folder.image or nil
end

--- Gets the category an item shows in: its own, its folder's, or the default.
---@param item table The item, filled.
---@return string category
function View.GetItemCategory(item)
    if item.category then return item.category end

    local folder = getFolder(item)
    return folder and folder.category or DEFAULT_CATEGORY
end

--- Checks whether an item lists a tab in its categories key, the tabs it shows in
--- besides its own.
---@param item table The item, filled.
---@param id string The tab's id.
---@return boolean
local function listsCategory(item, id)
    if type(item.categories) ~= "table" then return false end

    for _, listed in ipairs(item.categories) do
        if listed == id then return true end
    end

    return false
end

--- Gets the shown items of an inventory with their filled keys, in the order they
--- were added.
---@param inventory string
---@return table[] entries { kind = "item", record, item }.
local function getShownItems(inventory)
    local entries = {}
    for _, record in ipairs(Store.GetList(inventory)) do
        local item = Fill.Get(record)
        if item.count > 0 then
            entries[#entries + 1] = { kind = "item", record = record, item = item }
        end
    end

    return entries
end

--- Sorts entries by their order, lower first, keeping the order they came in
--- otherwise.
---@param entries table[]
local function sortByOrder(entries)
    for index, entry in ipairs(entries) do
        entry.position = index
    end

    table.sort(entries, function(left, right)
        if left.order ~= right.order then return left.order < right.order end
        return left.position < right.position
    end)
end

--- Counts the items of each folder among shown items.
---@param shown table[] As getShownItems gives them.
---@return table<string, integer> counts By folder id.
local function countFolders(shown)
    local counts = {}
    for _, entry in ipairs(shown) do
        if getFolder(entry.item) then
            counts[entry.item.folder] = (counts[entry.item.folder] or 0) + 1
        end
    end

    return counts
end

--- Makes a folder tile's entry.
---@param folder table
---@param count integer How many items it holds.
---@return table entry
local function folderEntry(folder, count)
    return { kind = "folder", folder = folder, count = count, order = tonumber(folder.order) or 0 }
end

--- Adds the empty and locked slots of a category with a capacity, as the game draws
--- an upgradeable satchel: a satchel smaller than 16 shows 16 slots, the rest
--- locked; a bigger one fills its last row.
---@param entries table[]
---@param category table Its slots and lockedImage keys.
local function addSlots(entries, category)
    local slots = category.slots
    if type(slots) ~= "number" then return end

    local count = #entries
    local fillTo = 0
    if slots < MIN_SLOTS then
        fillTo = MIN_SLOTS
    elseif count > 0 and count % ROW_WIDTH ~= 0 then
        local rowEnd = math.ceil(count / ROW_WIDTH) * ROW_WIDTH
        if slots < rowEnd then
            fillTo = rowEnd
        end
    end

    for index = count + 1, fillTo do
        local locked = index > slots
        entries[#entries + 1] = {
            kind = locked and "locked" or "empty",
            slot = index,
            image = locked and (category.lockedImage or LOCKED_IMAGE) or nil,
        }
    end
end

--- Gets the Recent tab: the newest items first, a folderOnly item as its folder's
--- tile.
---@param category table
---@return table[] entries
local function buildRecent(category)
    local shown = getShownItems(category.inventory)
    table.sort(shown, function(left, right)
        return left.record.stamp > right.record.stamp
    end)

    local folderCounts = countFolders(shown)
    local entries = {}
    local seen = {}
    for _, entry in ipairs(shown) do
        if #entries >= (category.maxItems or RECENT_COUNT) then
            break
        end

        local folder = getFolder(entry.item)
        if folder and entry.item.folderOnly then
            if not seen[folder.id] then
                seen[folder.id] = true
                entries[#entries + 1] = folderEntry(folder, folderCounts[folder.id])
            end
        elseif not folder or category.folderItems ~= false then
            entries[#entries + 1] = entry
        end
    end

    return entries
end

--- Gets the items and folder tiles of a category's own tab (or of an "all" tab),
--- by order. A folder with too few items shows them on their own instead.
---@param category table
---@return table[] entries
local function buildCategory(category)
    local all = category.show == "all"
    local shown = getShownItems(category.inventory)
    local folderCounts = countFolders(shown)
    local entries = {}
    local seen = {}
    for _, entry in ipairs(shown) do
        local item = entry.item
        local folder = getFolder(item)
        if folder and (all or folder.category == category.id) then
            local count = folderCounts[folder.id]
            if count < (folder.minItems or MIN_FOLDER_ITEMS) and not item.folderOnly then
                entry.order = tonumber(item.order) or 0
                entries[#entries + 1] = entry
            elseif not seen[folder.id] then
                seen[folder.id] = true
                entries[#entries + 1] = folderEntry(folder, count)
            end
        elseif all or (not folder and View.GetItemCategory(item) == category.id) or listsCategory(item, category.id) then
            -- A tab the item lists shows it on its own, outside its folder
            entry.order = tonumber(item.order) or 0
            entries[#entries + 1] = entry
        end
    end

    sortByOrder(entries)
    return entries
end

--- Gets a tab's grid: its items and folder tiles, by order, then its empty and
--- locked slots.
---@param category table
---@return table[] entries { kind = "item" | "folder" | "empty" | "locked", ... }.
function View.BuildTab(category)
    local entries
    if category.show == "recent" then
        entries = buildRecent(category)
    else
        entries = buildCategory(category)
    end

    addSlots(entries, category)
    return entries
end

--- Gets an open folder's list: its shown items in the tab's inventory, by order.
---@param category table The tab it opened in.
---@param folderId string
---@return table[] entries
function View.BuildFolder(category, folderId)
    local entries = {}
    for _, entry in ipairs(getShownItems(category.inventory)) do
        if entry.item.folder == folderId then
            entry.order = tonumber(entry.item.order) or 0
            entries[#entries + 1] = entry
        end
    end

    sortByOrder(entries)
    return entries
end
