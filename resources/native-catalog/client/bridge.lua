-- The exports api.lua calls, and forgetting a resource that stopped. Every call
-- is made as the calling resource: its catalogs are its own. Handler functions
-- never cross resources, so api.lua replaces them with handler slots (strings)
-- and runs them itself when a slot is named; events reach each resource through
-- the dispatcher it registers (NativeLib.Consumers)

local Consumers <const> = NativeLib.Consumers
local Util <const> = NativeLib.Util
local Busy <const> = NativeCatalog.Busy
local Book <const> = NativeCatalog.Book
local ItemDatabase <const> = NativeCatalog.ItemDatabase
local getCaller <const> = Consumers.GetCaller

---@class Bridge
local Bridge = {}
NativeCatalog.Bridge = Bridge

--- Runs a handler in the owner's resource, in a thread of its own there.
---@param owner string The consumer's resource name.
---@param slot string The handler slot.
---@param event table The event passed to the handler.
---@param busy integer? The token of the book's busy (busy.lua), which the consumer
--- finishes when the handler returns.
function Bridge.RunHandler(owner, slot, event, busy)
    local started = Consumers.Call(owner, {
        call = "handler",
        slot = slot,
        event = event,
        busy = busy,
    })
    if busy and not started then
        Busy.Finish(busy)
    end
end

--- Sends a named event to a consumer, and to every resource listening to all
--- catalogs.
---@param owner string The consumer's resource name.
---@param name string The event's name, such as "close".
---@param event table The event.
function Bridge.Emit(owner, name, event)
    Consumers.Emit(owner, name, event)
end

-- The fields this resource keeps on a catalog and its sections for its own use,
-- which the exports never hand back
local CATALOG_OWN <const> = {
    items = true,
    sectionsById = true,
    order = true,
    pages = true,
    where = true,
    indexBuilt = true,
}
local SECTION_OWN <const> = { parent = true, firstPage = true, indexPage = true }

--- Copies a catalog's value as it was defined, without the resource's own section
--- fields (a sub-section's parent would make the copy endless).
---@param value any A catalog's or section's value.
---@return any copy
local function copyDefinition(value)
    if type(value) ~= "table" then return value end

    local copied = {}
    for key, field in pairs(value) do
        if not SECTION_OWN[key] then
            copied[key] = copyDefinition(field)
        end
    end

    return copied
end

Consumers.AddExport("Register", function(dispatcher)
    Consumers.Register(getCaller(), dispatcher)
    return true
end)
Consumers.AddExport("SetListening", function(name, phase, all, on)
    Consumers.SetListening(getCaller(), name, phase, all == true, on == true)
end)
Consumers.AddExport("FinishHandler", Busy.Finish)
Consumers.AddExport("WarnIfSlow", function(what, elapsedMs, details)
    Util.WarnIfSlow(getCaller(), what, elapsedMs, details)
end)
Consumers.AddExport("SetDebug", function(on)
    Util.SetDebug(getCaller(), on == true)
end)

Consumers.AddExport("Define", function(definition)
    if type(definition) ~= "table" or type(definition.id) ~= "string" then
        Util.Warn("A catalog definition must be a table with an id. Ignoring it.")
        return nil
    end

    return Book.Define(getCaller(), definition)
end)
Consumers.AddExport("Has", function(key)
    return Book.Get(key) ~= nil
end)
Consumers.AddExport("Update", function(key, patch)
    if type(patch) == "table" then
        Book.Update(key, patch)
    end
end)
Consumers.AddExport("Get", function(key, field)
    local catalog = Book.Get(key)
    if not catalog or CATALOG_OWN[field] then return nil end

    return copyDefinition(catalog[field])
end)
Consumers.AddExport("UpdateItem", function(key, id, patch)
    if type(patch) == "table" then
        Book.UpdateItem(key, id, patch)
    end
end)
Consumers.AddExport("GetItem", function(key, id, field)
    local catalog = Book.Get(key)
    local entry = catalog and catalog.items[id]
    if not entry then return nil end

    return Util.Copy(entry.item[field])
end)
Consumers.AddExport("UpdateSection", function(key, id, patch)
    if type(patch) == "table" then
        Book.UpdateSection(key, id, patch)
    end
end)
Consumers.AddExport("GetSection", function(key, id, field)
    local catalog = Book.Get(key)
    local section = catalog and catalog.sectionsById[id]
    if not section or SECTION_OWN[field] then return nil end

    return copyDefinition(section[field])
end)
Consumers.AddExport("Remove", Book.Remove)
Consumers.AddExport("Open", function(key, options)
    local ok, reason = Book.Open(key, options)
    return { ok = ok, err = reason }
end)
Consumers.AddExport("Close", function(key)
    local session = Book.session
    if session and (key == nil or session.catalog.key == key) then
        Book.Close(session, "script")
    end
end)
Consumers.AddExport("TurnTo", Book.TurnTo)
Consumers.AddExport("IsOpen", function(key)
    local session = Book.session
    return session ~= nil and (key == nil or session.catalog.key == key)
end)

Consumers.AddExport("GetItemPictures", function(item)
    if type(item) ~= "string" and type(item) ~= "number" then return nil end
    local info = ItemDatabase.Lookup(item)
    if not info then return nil end

    return Util.Copy(ItemDatabase.GetPictures(info))
end)

-- A consumer that stops takes its catalogs with it, closing the book if one of
-- them is open
AddEventHandler("onResourceStop", function(name)
    if name == Util.RESOURCE then return end

    Book.RemoveOwner(name)
    Consumers.Forget(name)
end)

-- Lay the open book out again in the new language or units, in place
AddEventHandler("native-lib:languageChanged", function()
    if Book.session then
        Book.Relayout(Book.session.catalog)
    end
end)

AddEventHandler("native-lib:unitsChanged", function()
    if Book.session then
        Book.Relayout(Book.session.catalog)
    end
end)
