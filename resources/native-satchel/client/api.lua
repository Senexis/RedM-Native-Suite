-- Native Satchel API, loaded in any resource with:
--     client_script "@native-satchel/client/api.lua"
-- It defines the global NativeSatchel in that resource. Items, categories and
-- folders are copied into native-satchel and belong to this resource; event
-- handlers stay here, and native-satchel calls our dispatcher when one of our
-- events happens. When native-satchel restarts, we give it everything again. Call
-- Open from a thread: it waits for the game's texts and pictures

if NativeSatchel and NativeSatchel.__api then return end

-- This resource, and the resource we talk to
local RESOURCE <const> = GetCurrentResourceName()
local CORE <const> = "native-satchel"

-- The events, and those that have a before phase
local EVENTS <const> = {
    open = true,
    close = true,
    category = true,
    focus = true,
    folder = true,
    use = true,
    hold = true,
    drop = true,
    discard = true,
    send = true,
    extra1 = true,
    extra2 = true,
}
local CANCELABLE <const> = { open = true }

NativeSatchel = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeSatchel] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeSatchel",
    namespace = NativeSatchel,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local copy <const> = NativeLib.Util.Copy
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch:
--- `NativeSatchel.UpdateItem("bread", { tip = NativeSatchel.unset })`. A nil in a
--- patch leaves the key as it is.
NativeSatchel.unset = { __nativeSatchelUnset = true }

-- What we gave native-satchel, by inventory, to give it again after it restarts
local items = {}
local categories = {}
local folders = {}

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    cancelable = CANCELABLE,
    listening = "phase",
    unknownMessage = "The satchel has no event by this name. Not listening.",
    beforeMessage = 'Only "open" has a "before" phase. Not listening.',
})

--- Gets an inventory's name: "player" when none is given.
---@param inventory any
---@return string
local function getInventory(inventory)
    if type(inventory) == "string" and inventory ~= "" then return inventory end
    return "player"
end

--- Finds one of our items in what we keep.
---@param inventory string
---@param id any
---@return integer? index
local function findItem(inventory, id)
    for index, item in ipairs(items[inventory] or {}) do
        if item.id == id then return index end
    end

    return nil
end

--- Marks a game text, by key or hash, for any text key of an item, category or
--- folder. The game's category titles are known only by hash.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeSatchel.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Handles
-- ===================================================================

---@class SatchelItem
---@field id string|number The item's id.
---@field inventory string The item's inventory.
local Item = {}

---@class SatchelCategory
---@field id string The tab's id.
local Category = {}

---@class SatchelFolder
---@field id string The folder's id.
local Folder = {}

local ItemMetatable <const> = { __index = createDynamicIndex(Item) }
local CategoryMetatable <const> = { __index = createDynamicIndex(Category) }
local FolderMetatable <const> = { __index = createDynamicIndex(Folder) }

--- Merges a patch into a kept definition: NativeSatchel.unset clears a key, the id
--- stays.
---@param target table
---@param patch table
local function mergeInto(target, patch)
    for key, value in pairs(patch) do
        if key ~= "id" then
            if value == NativeSatchel.unset then
                target[key] = nil
            else
                target[key] = copy(value)
            end
        end
    end
end

-- ===================================================================
-- Items
-- ===================================================================

--- Replaces this resource's items in an inventory.
---@param list table[] The items, each with an id, a count and any item key.
---@param inventory string? "player" by default.
function NativeSatchel.SetItems(list, inventory)
    inventory = getInventory(inventory)
    items[inventory] = {}
    for _, item in ipairs(type(list) == "table" and list or {}) do
        if type(item) == "table" then
            table.insert(items[inventory], copy(item))
        end
    end

    if isRunning() then
        getCore():SetItems(items[inventory], inventory)
    end
end

--- Adds an item, or replaces this resource's item with the same id.
---@param item table The item.
---@param inventory string? "player" by default.
---@return SatchelItem|false item The item's handle; false when it was refused.
function NativeSatchel.AddItem(item, inventory)
    if type(item) ~= "table" then
        printWarning("NativeSatchel.AddItem needs an item table. Ignoring it.")
        return false
    end

    inventory = getInventory(inventory)
    items[inventory] = items[inventory] or {}
    local index = findItem(inventory, item.id)
    if index then
        items[inventory][index] = copy(item)
    else
        table.insert(items[inventory], copy(item))
    end

    if not isRunning() or getCore():AddItem(item, inventory) ~= true then return false end
    return NativeSatchel.GetItemHandle(item.id, inventory)
end

--- Gets the handle of one of this resource's items.
---@param id string|number The item's id.
---@param inventory string? "player" by default.
---@return SatchelItem? item Nil when there is no such item.
function NativeSatchel.GetItemHandle(id, inventory)
    inventory = getInventory(inventory)
    if not findItem(inventory, id) then return nil end
    return setmetatable({ id = id, inventory = inventory }, ItemMetatable)
end

--- Changes keys of one of this resource's items; NativeSatchel.unset clears one.
---@param id string|number The item's id.
---@param patch table The keys to change.
---@param inventory string? "player" by default.
---@return boolean ok False when there is no such item.
function NativeSatchel.UpdateItem(id, patch, inventory)
    inventory = getInventory(inventory)
    local index = findItem(inventory, id)
    if not index or type(patch) ~= "table" then return false end

    mergeInto(items[inventory][index], patch)
    return isRunning() and getCore():UpdateItem(id, patch, inventory) == true
end

--- Sets the count of one of this resource's items; 0 hides it.
---@param id string|number The item's id.
---@param count number
---@param inventory string? "player" by default.
---@return boolean ok False when there is no such item.
function NativeSatchel.SetCount(id, count, inventory)
    inventory = getInventory(inventory)
    local index = findItem(inventory, id)
    if not index then return false end

    items[inventory][index].count = math.max(math.floor(tonumber(count) or 0), 0)
    return isRunning() and getCore():SetCount(id, count, inventory) == true
end

--- Adds to the count of one of this resource's items, never below 0.
---@param id string|number The item's id.
---@param by number How many to add; a negative number takes some away.
---@param inventory string? "player" by default.
---@return integer? count The new count; nil when there is no such item.
function NativeSatchel.ChangeCount(id, by, inventory)
    inventory = getInventory(inventory)
    local index = findItem(inventory, id)
    if not index then return nil end

    local item = items[inventory][index]
    item.count = math.max(math.floor(tonumber(item.count) or 0) + math.floor(tonumber(by) or 0), 0)
    if isRunning() then
        getCore():SetCount(id, item.count, inventory)
    end

    return item.count
end

--- Takes out one of this resource's items.
---@param id string|number The item's id.
---@param inventory string? "player" by default.
---@return boolean ok False when there is no such item.
function NativeSatchel.RemoveItem(id, inventory)
    inventory = getInventory(inventory)
    local index = findItem(inventory, id)
    if not index then return false end

    table.remove(items[inventory], index)
    return isRunning() and getCore():RemoveItem(id, inventory) == true
end

--- Gets a copy of one of this resource's items.
---@param id string|number The item's id.
---@param inventory string? "player" by default.
---@return table? item
function NativeSatchel.GetItem(id, inventory)
    inventory = getInventory(inventory)
    local index = findItem(inventory, id)
    return index and copy(items[inventory][index]) or nil
end

--- Gets copies of this resource's items in an inventory.
---@param inventory string? "player" by default.
---@return table[] items
function NativeSatchel.GetItems(inventory)
    return copy(items[getInventory(inventory)] or {})
end

--- Takes out this resource's items, of one inventory or of all.
---@param inventory string? Every inventory when nil.
function NativeSatchel.ClearItems(inventory)
    if inventory == nil then
        items = {}
    else
        items[inventory] = nil
    end

    if isRunning() then
        getCore():ClearItems(inventory)
    end
end

-- ===================================================================
-- Categories and folders
-- ===================================================================

--- Takes a copy of the game's own tab or folder of an id, so this resource can
--- change its keys.
---@param getter string The core's export: GetGameCategory or GetGameFolder.
---@param kept table This resource's tabs or folders, by id.
---@param id string
---@return table? definition Nil when the game has none of that id.
local function adoptGame(getter, kept, id)
    if not isRunning() then return nil end

    local definition = getCore()[getter](getCore(), id)
    if type(definition) ~= "table" then return nil end

    kept[id] = definition
    return definition
end

--- Adds a tab, or replaces this resource's tab with the same id. It goes last, or
--- after the tab its after key names, and is removed when this resource stops.
---@param definition table id, inventory, after, show, icon, title, description,
--- empty, locked, slots, tags.
---@return SatchelCategory|false category The tab's handle; false when refused.
function NativeSatchel.AddCategory(definition)
    if type(definition) ~= "table" or type(definition.id) ~= "string" then
        printWarning("NativeSatchel.AddCategory needs a table with an id. Ignoring it.")
        return false
    end

    categories[definition.id] = copy(definition)
    if not isRunning() or getCore():AddCategory(definition) ~= true then return false end
    return NativeSatchel.GetCategoryHandle(definition.id)
end

--- Changes keys of one of this resource's tabs, or of one of the game's; the tab
--- keeps its place. NativeSatchel.unset clears a key.
---@param id string The tab's id.
---@param patch table The keys to change.
---@return boolean ok False when there is no such tab.
function NativeSatchel.UpdateCategory(id, patch)
    local category = categories[id] or adoptGame("GetGameCategory", categories, id)
    if not category or type(patch) ~= "table" then return false end

    mergeInto(category, patch)
    return isRunning() and getCore():AddCategory(category) == true
end

--- Gets the handle of one of this resource's tabs, or of one of the game's, whose
--- keys the handle changes for every open.
---@param id string The tab's id.
---@return SatchelCategory? category Nil when there is no such tab.
function NativeSatchel.GetCategoryHandle(id)
    if not categories[id] and not adoptGame("GetGameCategory", categories, id) then return nil end
    return setmetatable({ id = id }, CategoryMetatable)
end

--- Removes one of this resource's tabs.
---@param id string
---@return boolean ok
function NativeSatchel.RemoveCategory(id)
    categories[id] = nil
    return isRunning() and getCore():RemoveCategory(id) == true
end

--- Adds a folder, or replaces this resource's folder with the same id.
---@param definition table id, category, label, image, order, tags and more.
---@return SatchelFolder|false folder The folder's handle; false when refused.
function NativeSatchel.AddFolder(definition)
    if type(definition) ~= "table" or type(definition.id) ~= "string" then
        printWarning("NativeSatchel.AddFolder needs a table with an id. Ignoring it.")
        return false
    end

    folders[definition.id] = copy(definition)
    if not isRunning() or getCore():AddFolder(definition) ~= true then return false end
    return NativeSatchel.GetFolderHandle(definition.id)
end

--- Changes keys of one of this resource's folders, or of one of the game's.
--- NativeSatchel.unset clears a key.
---@param id string The folder's id.
---@param patch table The keys to change.
---@return boolean ok False when there is no such folder.
function NativeSatchel.UpdateFolder(id, patch)
    local folder = folders[id] or adoptGame("GetGameFolder", folders, id)
    if not folder or type(patch) ~= "table" then return false end

    mergeInto(folder, patch)
    return isRunning() and getCore():AddFolder(folder) == true
end

--- Gets the handle of one of this resource's folders, or of one of the game's,
--- whose keys the handle changes for every open.
---@param id string The folder's id.
---@return SatchelFolder? folder Nil when there is no such folder.
function NativeSatchel.GetFolderHandle(id)
    if not folders[id] and not adoptGame("GetGameFolder", folders, id) then return nil end
    return setmetatable({ id = id }, FolderMetatable)
end

--- Removes one of this resource's folders.
---@param id string
---@return boolean ok
function NativeSatchel.RemoveFolder(id)
    folders[id] = nil
    return isRunning() and getCore():RemoveFolder(id) == true
end

-- ===================================================================
-- Item, Category and Folder Handles
-- ===================================================================

--- Sets one key of the item, or several with a table. Same as item:Set<Key>(value)
--- and item:Update(table); nil or NativeSatchel.unset clears a key.
---@param key string|table The item key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the item was taken out.
function Item:Set(key, value)
    if type(key) == "table" then return NativeSatchel.UpdateItem(self.id, key, self.inventory) end
    if key == "count" then return NativeSatchel.SetCount(self.id, value, self.inventory) end
    if value == nil then
        value = NativeSatchel.unset
    end

    return NativeSatchel.UpdateItem(self.id, { [key] = value }, self.inventory)
end

--- Sets several keys at once, as item:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function Item:Update(patch)
    return NativeSatchel.UpdateItem(self.id, patch, self.inventory)
end

--- Gets one key of the item as this resource set it. Same as item:Get<Key>().
---@param key string? The item key; nil gives a copy of the whole item.
---@return any value
function Item:Get(key)
    local item = NativeSatchel.GetItem(self.id, self.inventory)
    if not item or key == nil then return item end
    return item[key]
end

--- Adds to the item's count, never below 0.
---@param by number How many to add; a negative number takes some away.
---@return integer? count The new count; nil when the item was taken out.
function Item:ChangeCount(by)
    return NativeSatchel.ChangeCount(self.id, by, self.inventory)
end

--- Takes the item out.
---@return boolean ok False when it was already taken out.
function Item:Remove()
    return NativeSatchel.RemoveItem(self.id, self.inventory)
end

--- Sets one key of the tab, or several with a table; nil clears a key. Same as
--- category:Set<Key>(value).
---@param key string|table The tab key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the tab was removed.
function Category:Set(key, value)
    if type(key) == "table" then return NativeSatchel.UpdateCategory(self.id, key) end
    if value == nil then
        value = NativeSatchel.unset
    end

    return NativeSatchel.UpdateCategory(self.id, { [key] = value })
end

--- Sets several keys at once, as category:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function Category:Update(patch)
    return NativeSatchel.UpdateCategory(self.id, patch)
end

--- Gets one key of the tab as this resource set it. Same as category:Get<Key>().
---@param key string? The tab key; nil gives a copy of the whole tab.
---@return any value
function Category:Get(key)
    local category = categories[self.id]
    if not category then return nil end
    if key == nil then return copy(category) end
    return copy(category[key])
end

--- Removes the tab.
---@return boolean ok
function Category:Remove()
    return NativeSatchel.RemoveCategory(self.id)
end

--- Sets one key of the folder, or several with a table; nil clears a key. Same as
--- folder:Set<Key>(value).
---@param key string|table The folder key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the folder was removed.
function Folder:Set(key, value)
    if type(key) == "table" then return NativeSatchel.UpdateFolder(self.id, key) end
    if value == nil then
        value = NativeSatchel.unset
    end

    return NativeSatchel.UpdateFolder(self.id, { [key] = value })
end

--- Sets several keys at once, as folder:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function Folder:Update(patch)
    return NativeSatchel.UpdateFolder(self.id, patch)
end

--- Gets one key of the folder as this resource set it. Same as folder:Get<Key>().
---@param key string? The folder key; nil gives a copy of the whole folder.
---@return any value
function Folder:Get(key)
    local folder = folders[self.id]
    if not folder then return nil end
    if key == nil then return copy(folder) end
    return copy(folder[key])
end

--- Removes the folder.
---@return boolean ok
function Folder:Remove()
    return NativeSatchel.RemoveFolder(self.id)
end

-- ===================================================================
-- Opening
-- ===================================================================

--- Opens the satchel. Call it from a thread.
---@param options table? { inventories, category, mode, title, interrupts,
--- prompts }; see Opening.
---@return boolean ok Whether the satchel opened.
---@return string? reason Why not: "open" (already open), "disabled",
--- "empty", "canceled" (an open handler canceled it), "busy", "stopped" or an
--- interrupt's reason such as "water".
function NativeSatchel.Open(options)
    if not isRunning() then return false, "stopped" end
    return getCore():Open(options)
end

--- Closes the satchel.
function NativeSatchel.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether the satchel is open.
---@return boolean
function NativeSatchel.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Turns native-satchel's debug printing on or off, as the native_satchel_debug
--- convar does.
---@param on boolean
function NativeSatchel.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to a satchel event: "open", "close", "category", "focus", "folder",
--- "use", "hold", "drop", "discard", "send", "extra1" or "extra2". A "before"
--- handler ("open" only) runs at once, so it can't wait, and cancels by
--- returning false or calling event:Cancel().
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@param options table? phase ("before" or "after") and allResources.
---@return fun() off Stops listening.
function NativeSatchel.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local off = listeners.Add(name, handler, options.phase, options.allResources == true)
    return off
end

--- Turns an event from native-satchel into what handlers get: this resource's items
--- become their ids, another's become { resource, id }.
---@param event table The event.
---@return table event
local function completeEvent(event)
    local complete = copy(event or {})
    local item = complete.item
    if type(item) == "table" and item[1] then
        if item[1] == RESOURCE then
            complete.item = item[2]
        else
            complete.item = { resource = item[1], id = item[2] }
        end
    end

    return complete
end

--- Runs what native-satchel asks of this resource.
---@param message table { call = "event" | "before", name, event, all }.
---@return any result False from "before" when a handler canceled the event.
local function dispatch(message)
    return listeners.Dispatch(message, completeEvent)
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-satchel and gives it everything this resource set, as
--- after it restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        local core = getCore()
        for _, definition in pairs(categories) do
            core:AddCategory(definition)
        end

        for _, definition in pairs(folders) do
            core:AddFolder(definition)
        end

        for inventory, list in pairs(items) do
            core:SetItems(list, inventory)
        end

        listeners.ResendListening()
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE then
        register()
    end
end)

register()
