-- Native Catalog API, loaded in any resource with:
--     client_script "@native-catalog/client/api.lua"
-- It defines the global NativeCatalog in that resource. Catalog definitions are
-- copied into native-catalog, but functions stay here: we replace them with
-- handler slots ("catalog#key", "catalog/section#key" and "catalog|item|key") that
-- native-catalog names when it wants one run. Item data stays here too, and we put
-- it back into every event

if NativeCatalog and NativeCatalog.__api then return end

-- This resource, and the resource we talk to
local RESOURCE <const> = GetCurrentResourceName()
local CORE <const> = "native-catalog"

-- The events AddEventHandler listens to
local EVENTS <const> = {
    open = true,
    close = true,
    turn = true,
    focus = true,
    blur = true,
    select = true,
    buy = true,
    view = true,
    customize = true,
    prompt = true,
}

NativeCatalog = { __api = true }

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

        error(("[NativeCatalog] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeCatalog",
    namespace = NativeCatalog,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex

--- The value that clears a key in a patch:
--- `item:Update({ brand = NativeCatalog.unset })`. A nil in a patch leaves the key
--- as it is.
NativeCatalog.unset = { __nativeCatalogUnset = true }

--- Sets keys through handle:Set(key, value) one at a time, for Set(table).
---@param handle table The handle.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
local function setEach(handle, patch)
    local ok = true
    for key, value in pairs(patch) do
        if handle:Set(key, value) == false then
            ok = false
        end
    end

    return ok
end

-- An empty table, for loops over what may be missing
local NOTHING <const> = {}

-- ===================================================================
-- Logging
-- ===================================================================

--- Formats a log entry as native-catalog's: the level and message, the resource,
--- then the detail lines.
---@param level string "Warning" or "Error".
---@param message string The message.
---@param details table? Detail lines: { label, value } pairs, or strings printed
--- as they are.
---@return string text
local function formatLines(level, message, details)
    local lines = {
        ("[NativeCatalog] %s: %s"):format(level, message),
        ("  Resource: %s"):format(RESOURCE),
    }
    for _, detail in ipairs(details or NOTHING) do
        if type(detail) == "table" then
            lines[#lines + 1] = ("  %s: %s"):format(detail[1], tostring(detail[2]))
        else
            lines[#lines + 1] = "  " .. tostring(detail)
        end
    end

    return table.concat(lines, "\n")
end

--- Prints a warning, naming this resource.
---@param message string A sentence saying what is wrong and what we do about it.
---@param details table? Detail lines.
local function printWarning(message, details)
    print(formatLines("Warning", message, details))
end

--- Gets the detail lines that name a handler from its slot: its catalog, its
--- section or item, and its key.
---@param slot string The handler slot, such as "book/guns#onOpen".
---@return table details { label, value } pairs.
local function getSlotDetails(slot)
    -- Catalog ids cannot hold "|", "#" or "/", so the first of them splits the id off
    local id, separator, path = slot:match("^([^|#/]+)([|#/])(.*)$")
    if not id then return { { "Handler", slot } } end

    -- Keys never hold the separator, so its last one splits them
    local details = { { "Catalog", id } }
    if separator == "/" then
        local section, key = path:match("^(.*)#([^#]*)$")
        details[#details + 1] = { "Section", section }
        details[#details + 1] = { "Handler", key }
    elseif separator == "|" then
        local item, key = path:match("^(.*)|([^|]*)$")
        details[#details + 1] = { "Item", item }
        details[#details + 1] = { "Handler", key }
    else
        details[#details + 1] = { "Handler", path }
    end

    return details
end

--- Prints an error a handler raised, with the Lua error under the lines that name
--- the handler.
---@param details table Detail lines that name the handler, as getSlotDetails gives
--- them.
---@param reason any The Lua error.
local function printError(details, reason)
    local lines = {}
    for index, detail in ipairs(details) do
        lines[index] = detail
    end

    lines[#lines + 1] = tostring(reason)
    print(formatLines("Error", "A handler failed:", lines))
end

-- ===================================================================
-- Texts
-- ===================================================================

--- Marks a text the game already has, by its text key, for any text key of a
--- catalog, section or item. Texts known only by hash take the hash.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeCatalog.GetGameText(key)
    return { __nativeGameText = key }
end

--- Marks one of this resource's own texts, by its locales key, for any text key.
--- The book reads it in the language in use when it shows.
---@param key string The text's key, such as "catalog.title".
---@param values table? Values for the text's {name} placeholders.
---@return table text A translated text.
function NativeCatalog.GetText(key, values)
    return { __nativeText = key, resource = RESOURCE, values = values }
end

-- ===================================================================
-- Handlers & Copies
-- ===================================================================

-- Each handler function, by its slot
local handlers = {}

-- Catalog item data, by catalog id and then item id
local bookData = {}

-- Catalog handles, by catalog key, so each catalog has one handle
local bookHandles = {}

-- The count behind the ids of catalogs defined without one
local autoCatalogCount = 0

--- Gets the full key of a catalog handle or id. Ids without a resource are this
--- resource's.
---@param reference any A handle, an id, or a full key ("resource:id").
---@return string? key Nil when reference is neither a handle nor a string.
local function getKey(reference)
    if type(reference) == "table" and reference.__nativeCatalog then return reference.key end
    if type(reference) ~= "string" then return nil end
    if reference:find(":", 1, true) then return reference end
    return RESOURCE .. ":" .. reference
end

--- Gets the id in a catalog key ("resource:id" to "id") when it is this resource's.
---@param key string The full key.
---@return string? id Nil when the key is another resource's.
local function getLocalId(key)
    local resource, id = key:match("^(.-):(.*)$")
    if resource == RESOURCE then return id end
end

--- Drops every handler whose slot starts with a prefix.
---@param prefix string The start of the slots to drop, such as "book|".
local function releaseSlots(prefix)
    for slot in pairs(handlers) do
        if slot:sub(1, #prefix) == prefix then
            handlers[slot] = nil
        end
    end
end

--- Keeps a handler function under a slot name.
---@param slot string The name native-catalog calls the handler by.
---@param handler function The handler.
---@return string slot The slot, to send in the handler's place.
local function registerHandler(slot, handler)
    handlers[slot] = handler
    return slot
end

--- Copies a value so it can be sent to native-catalog: handles become their keys (a
--- shop menu's too, for `opens` and `customize`), and functions are dropped with a
--- warning.
---@param value any The value to copy.
---@param where table Detail lines that say where the value is, for the warning.
---@return any copy
local function convert(value, where)
    local valueType = type(value)
    if valueType == "function" then
        printWarning("A function is only allowed as a handler. Ignoring it.", where)
        return nil
    end

    if valueType ~= "table" then return value end
    if value.__nativeCatalog or value.__nativeShopMenu then return value.key end
    if value.__nativeCatalogItem or value.__nativeCatalogSection then return value.id end

    local copy = {}
    for key, field in pairs(value) do
        copy[key] = convert(field, where)
    end

    return copy
end

--- Copies a table, one level deep.
---@param source table The table to copy.
---@return table copy
local function copyTable(source)
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = value
    end

    return copy
end

-- ===================================================================
-- Catalogs
-- ===================================================================

local Catalog = {}
local CatalogItem = {}
local CatalogSection = {}
local CatalogMetatable = { __index = createDynamicIndex(Catalog) }
local CatalogItemMetatable = { __index = createDynamicIndex(CatalogItem) }
local CatalogSectionMetatable = { __index = createDynamicIndex(CatalogSection) }

--- Gets the handle for a catalog key, making each handle once.
---@param key string? The catalog's full key.
---@return table? catalog Nil for a nil key.
local function getCatalogHandle(key)
    if not key then return nil end

    local handle = bookHandles[key]
    if not handle then
        handle = setmetatable({
            __nativeCatalog = true,
            key = key,
            id = getLocalId(key) or key,
        }, CatalogMetatable)
        bookHandles[key] = handle
    end

    return handle
end

--- Gets a handle for an item of a catalog.
---@param catalog table The catalog's handle.
---@param id any The item's id.
---@return table item
local function getCatalogItemHandle(catalog, id)
    return setmetatable({
        __nativeCatalogItem = true,
        catalog = catalog,
        id = id,
    }, CatalogItemMetatable)
end

--- Gets a handle for a section of a catalog.
---@param catalog table The catalog's handle.
---@param id any The section's id.
---@return table section
local function getCatalogSectionHandle(catalog, id)
    return setmetatable({
        __nativeCatalogSection = true,
        catalog = catalog,
        id = id,
    }, CatalogSectionMetatable)
end

--- Copies one catalog item. Handlers become slots, and its data stays here.
---@param catalogId string The catalog's local id.
---@param definition table The item's definition.
---@param id any The item's id.
---@return table copy The item as native-catalog takes it.
local function copyCatalogItem(catalogId, definition, id)
    local copy = {}
    for key, value in pairs(definition) do
        if type(value) == "function" then
            copy[key] = registerHandler(("%s|%s|%s"):format(catalogId, tostring(id), key), value)
        elseif key ~= "data" then
            copy[key] = convert(value, {
                { "Catalog", catalogId },
                { "Item", id },
                { "Key", key },
            })
        end
    end

    copy.id = id
    bookData[catalogId][id] = definition.data
    return copy
end

--- Copies a catalog's sections with their items, or the items of hand-made pages,
--- and their sub-sections.
---@param catalogId string The catalog's local id.
---@param sections table[] The section definitions.
---@param prefix string? The id prefix of sub-sections without an id.
---@param counter table? Shared count of items without an id, and the prefix of
--- their ids ("_" by default).
---@return table[] copies The sections as native-catalog takes them.
local function copySections(catalogId, sections, prefix, counter)
    local copies = {}
    counter = counter or { count = 0 }

    --- Copies one item, giving it an id when it has none.
    ---@param definition any The item's definition; anything but a table is skipped.
    ---@return table? copy Nil when definition is not a table.
    local function copyNextItem(definition)
        if type(definition) ~= "table" then return nil end

        counter.count = counter.count + 1
        return copyCatalogItem(catalogId, definition, definition.id == nil and ((counter.prefix or "_") .. counter.count) or definition.id)
    end

    for position, section in ipairs(sections) do
        if type(section) == "table" then
            local sectionId = section.id == nil and ((prefix or "_s") .. position) or section.id
            local copy = {}
            for key, value in pairs(section) do
                if type(value) == "function" then
                    copy[key] = registerHandler(("%s/%s#%s"):format(catalogId, tostring(sectionId), key), value)
                elseif key == "sections" and type(value) == "table" then
                    copy.sections = copySections(catalogId, value, tostring(sectionId) .. "_s", counter)
                elseif key == "items" and type(value) == "table" then
                    copy.items = {}
                    for index, definition in ipairs(value) do
                        copy.items[index] = copyNextItem(definition)
                    end
                elseif key == "pages" and type(value) == "table" then
                    -- Copy hand-made pages, with the item in each of their slots
                    copy.pages = {}
                    for index, page in ipairs(value) do
                        local pageCopy = convert({
                            layout = page.layout,
                            image = page.image,
                            advert = page.advert,
                        }, {
                            { "Catalog", catalogId },
                            { "Page", index },
                        })
                        if type(page.items) == "table" then
                            pageCopy.items = {}
                            for slot = 1, #page.items do
                                pageCopy.items[slot] = copyNextItem(page.items[slot])
                            end
                        elseif page.item then
                            pageCopy.item = copyNextItem(page.item)
                        end

                        copy.pages[index] = pageCopy
                    end
                else
                    copy[key] = convert(value, {
                        { "Catalog", catalogId },
                        { "Section", sectionId },
                        { "Key", key },
                    })
                end
            end

            copy.id = sectionId
            copies[#copies + 1] = copy
        end
    end

    return copies
end

--- Converts a catalog definition or patch into what native-catalog takes. New
--- sections replace the catalog's item handlers and data.
---@param catalogId string The catalog's local id.
---@param definition table The definition or patch.
---@return table converted
local function convertCatalogPatch(catalogId, definition)
    local converted = {}
    for key, value in pairs(definition) do
        if key == "sections" and type(value) == "table" then
            releaseSlots(catalogId .. "|")
            releaseSlots(catalogId .. "/")
            bookData[catalogId] = {}
            converted.sections = copySections(catalogId, value)
        elseif type(value) == "function" then
            converted[key] = registerHandler(catalogId .. "#" .. key, value)
        else
            converted[key] = convert(value, {
                { "Catalog", catalogId },
                { "Key", key },
            })
        end
    end

    return converted
end

--- Opens the book. From a thread, it returns once the book starts opening.
---@param options table? { mode = "handheld"|"counter", section, item, page,
--- at, shopkeeper, context, quiet, interrupts }; see Opening & the Counter.
---@return boolean ok Whether the book started opening.
---@return string? reason Why not: "busy", "blocked", "disabled", "no book",
--- "bad mode", "no such catalog" or "stopped".
function Catalog:Open(options)
    if not isRunning() then return false, "stopped" end

    local copied = options and convert(options, {
        { "Catalog", self.id },
        { "Call", "catalog:Open" },
    }) or nil
    local result = getCore():Open(self.key, copied) or {}
    return result.ok == true, result.err
end

--- Closes the book with its closing animation.
function Catalog:Close()
    if isRunning() then
        getCore():Close(self.key)
    end
end

--- Turns the open book to a section, an item or a page. Does nothing when this
--- catalog's book isn't open; a target that doesn't exist prints a warning.
---@param target any A section id, an item id or a page number.
function Catalog:TurnTo(target)
    if isRunning() then
        getCore():TurnTo(self.key, target)
    end
end

--- Sets one key of the catalog. Same as catalog:Set<Key>(value).
---@param key string|table A catalog key, such as "title", or a key -> value table.
---@param value any Its new value.
function Catalog:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    self:Update({ [key] = value })
end

--- Changes several keys of the catalog at once. Only your own catalogs can be
--- changed.
---@param patch table Key -> new value; NativeCatalog.unset clears a key. A new
--- `sections` list replaces the old one, with its item handlers and data.
function Catalog:Update(patch)
    local id = getLocalId(self.key)
    if not id then
        printWarning("Only your own catalogs can be changed. Ignoring it.", {
            { "Catalog", self.key },
        })
        return
    end

    getCore():Update(self.key, convertCatalogPatch(id, patch))
end

--- Gets one key of the catalog. Same as catalog:Get<Key>().
---@param key string The catalog key, such as "title".
---@return any value A copy of the key's value; nil when it isn't set.
function Catalog:Get(key)
    return getCore():Get(self.key, key)
end

--- Gets a handle for one of the catalog's sections.
---@param id any The section's id.
---@return table section A handle; the section isn't checked to exist.
function Catalog:GetSection(id)
    return getCatalogSectionHandle(self, id)
end

--- Gets a handle for one of the catalog's items.
---@param id any The item's id.
---@return table item A handle; the item isn't checked to exist.
function Catalog:GetItem(id)
    return getCatalogItemHandle(self, id)
end

--- Checks whether the book is on screen.
---@return boolean open
function Catalog:IsOpen()
    return isRunning() and getCore():IsOpen(self.key) == true
end

--- Removes the catalog, with its handlers and data, closing it if it is open.
function Catalog:Remove()
    if isRunning() then
        getCore():Remove(self.key)
    end

    local id = getLocalId(self.key)
    if id then
        releaseSlots(id .. "#")
        releaseSlots(id .. "|")
        releaseSlots(id .. "/")
        bookData[id] = nil
    end

    bookHandles[self.key] = nil
end

--- Sets one key of the item. Same as item:Set<Key>(value).
---@param key string|table The item key, such as "price", or a key -> value table.
---@param value any Its new value.
function CatalogItem:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    self:Update({ [key] = value })
end

--- Changes several keys of the item at once. Its data stays in this resource.
---@param patch table Key -> new value.
function CatalogItem:Update(patch)
    local catalogId = getLocalId(self.catalog.key) or self.catalog.key
    local converted = {}
    for key, value in pairs(patch) do
        if type(value) == "function" then
            converted[key] = registerHandler(("%s|%s|%s"):format(catalogId, tostring(self.id), key), value)
        elseif key == "data" then
            bookData[catalogId] = bookData[catalogId] or {}
            bookData[catalogId][self.id] = value
        else
            converted[key] = convert(value, {
                { "Catalog", catalogId },
                { "Item", self.id },
                { "Key", key },
            })
        end
    end

    getCore():UpdateItem(self.catalog.key, self.id, converted)
end

--- Gets one key of the item, and "data" reads the item's data. Same as
--- item:Get<Key>().
---@param key string The item key, such as "price".
---@return any value The key's value; nil when it isn't set.
function CatalogItem:Get(key)
    if key == "data" then
        local catalogId = getLocalId(self.catalog.key) or self.catalog.key
        return bookData[catalogId] and bookData[catalogId][self.id]
    end

    return getCore():GetItem(self.catalog.key, self.id, key)
end

--- Sets one key of the section. Same as section:Set<Key>(value).
---@param key string|table A section key, such as "title", or a key -> value table.
---@param value any Its new value.
function CatalogSection:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    self:Update({ [key] = value })
end

--- Changes several keys of the section at once. New items, pages or sub-sections
--- lay the book out again.
---@param patch table Key -> new value.
function CatalogSection:Update(patch)
    local catalogId = getLocalId(self.catalog.key)
    if not catalogId then
        printWarning("Only your own catalogs can be changed. Ignoring it.", {
            { "Catalog", self.catalog.key },
            { "Section", self.id },
        })
        return
    end

    bookData[catalogId] = bookData[catalogId] or {}
    local converted = {}
    for key, value in pairs(patch) do
        if type(value) == "function" then
            converted[key] = registerHandler(("%s/%s#%s"):format(catalogId, tostring(self.id), key), value)
        elseif (key == "items" or key == "pages" or key == "sections") and type(value) == "table" then
            local counter = { count = 0, prefix = "_" .. tostring(self.id) .. "_new" }
            converted[key] = copySections(catalogId, {
                { id = self.id, [key] = value },
            }, tostring(self.id) .. "_s", counter)[1][key]
        else
            converted[key] = convert(value, {
                { "Catalog", catalogId },
                { "Section", self.id },
                { "Key", key },
            })
        end
    end

    getCore():UpdateSection(self.catalog.key, self.id, converted)
end

--- Gets one key of the section. Same as section:Get<Key>().
---@param key string The section key, such as "title".
---@return any value A copy of the key's value; nil when it isn't set.
function CatalogSection:Get(key)
    return getCore():GetSection(self.catalog.key, self.id, key)
end

-- ===================================================================
-- The Dispatcher
-- ===================================================================

-- native-catalog calls it for handlers and events

-- Our event listeners, by "own" or "all" and then event name: a set of handler
-- functions each
local listeners = { own = {}, all = {} }

--- Completes an event from native-catalog with handles and data.
---@param event table The event.
---@return table completed The event the handler gets.
local function completeEvent(event)
    local completed = copyTable(event)
    local catalog = getCatalogHandle(event.catalog)
    local catalogId = event.catalog and (getLocalId(event.catalog) or event.catalog)
    completed.catalog = catalog
    if event.item ~= nil and catalog then
        completed.item = getCatalogItemHandle(catalog, event.item)
        completed.data = bookData[catalogId] and bookData[catalogId][event.item]
    end

    return completed
end

--- Gets the accurate network time, the one clock that advances within a frame.
--- Only differences between two readings mean anything.
---@return integer milliseconds
local function getClockMs()
    if type(GetNetworkTimeAccurate) == "function" then return GetNetworkTimeAccurate() end
    return Citizen.InvokeNative(0x89023FBBF9200E9F, Citizen.ResultAsInteger()) -- GET_NETWORK_TIME_ACCURATE
end

--- Runs a handler in its own thread, printing any error it raises. When asked, it
--- is timed up to its first Wait, for native-catalog's slow warning in debug mode.
---@param handler function The handler.
---@param event table The completed event.
---@param details table|string Detail lines that name the handler, or its slot to
--- get them from.
---@param busy integer? native-catalog's busy token, handed back when the handler
--- returns.
---@param timed boolean? Whether to time it.
---@param what string What runs, for the slow warning.
local function runInThread(handler, event, details, busy, timed, what)
    --- Runs the handler, hands the busy token back and prints a failure.
    local function body()
        local ok, reason = pcall(handler, event)
        if busy and isRunning() then
            getCore():FinishHandler(busy)
        end

        if not ok then
            printError(type(details) == "string" and getSlotDetails(details) or details, reason)
        end
    end

    if not timed then
        CreateThread(body)
        return
    end

    CreateThread(function()
        local startMs = getClockMs()
        Citizen.CreateThreadNow(body)
        local elapsedMs = getClockMs() - startMs
        if elapsedMs >= 1 and isRunning() then
            getCore():WarnIfSlow(what, elapsedMs, type(details) == "string" and getSlotDetails(details) or details)
        end
    end)
end

--- Handles one call from native-catalog: runs a handler, or tells our listeners of
--- an event.
---@param request table { call, slot, event, busy, name, all, timed }
---@return any result True for a handler it started.
local function dispatch(request)
    -- Happens when a handler of a catalog, section or item runs
    if request.call == "handler" then
        local handler = handlers[request.slot]
        if not handler then return nil end

        runInThread(handler, completeEvent(request.event), request.slot, request.busy, request.timed, "A handler")
        return true

    -- Happens when an event fires, for the listeners of NativeCatalog.AddEventHandler
    -- Another resource's events only reach the listeners of every resource's catalogs
    elseif request.call == "event" then
        local own = not request.all and listeners.own[request.name] or NOTHING
        local all = listeners.all[request.name] or NOTHING
        if next(own) or next(all) then
            local event = completeEvent(request.event)
            local details = {
                { "Handler", "AddEventHandler" },
                { "Event", request.name },
            }
            for handler in pairs(own) do
                runInThread(handler, event, details, nil, request.timed, "An event handler")
            end

            for handler in pairs(all) do
                runInThread(handler, event, details, nil, request.timed, "An event handler")
            end
        end
    end

    return nil
end

-- Whether native-catalog has our dispatcher
local registered = false

--- Registers the dispatcher with native-catalog unless it already is, then tells it
--- what this resource listens to.
local function ensureRegistered()
    if registered or not isRunning() then return end

    local ok, accepted = pcall(function()
        return getCore():Register(dispatch)
    end)
    registered = ok and accepted == true
    if registered then
        for scope, byName in pairs(listeners) do
            for name in pairs(byName) do
                getCore():SetListening(name, "after", scope == "all", true)
            end
        end
    end
end

-- Register again when native-catalog restarts, since it has forgotten the
-- dispatcher
AddEventHandler("onClientResourceStart", function(name)
    if name == CORE then
        registered = false
        ensureRegistered()
    end
end)

-- ===================================================================
-- The Module
-- ===================================================================

--- Creates a catalog book and returns its handle. Reusing an id replaces that
--- catalog.
---@param definition table The catalog's definition (see Book Overview).
---@return table? catalog Nil for a bad definition or when native-catalog is off.
function NativeCatalog.Create(definition)
    ensureRegistered()
    if type(definition) ~= "table" then
        printWarning("NativeCatalog.Create needs a definition table. Not creating the catalog.")
        return nil
    end

    local id = definition.id
    if id == nil then
        autoCatalogCount = autoCatalogCount + 1
        id = "_catalog" .. autoCatalogCount
    end

    if type(id) ~= "string" or id == "" or id:find("[:|#/^]") then
        printWarning("Catalog ids must be strings without ':', '|', '#', '/' or '^'. Not creating the catalog.", {
            { "Catalog", tostring(id) },
        })
        return nil
    end

    if not isRunning() then
        printWarning("native-catalog is not running. Not creating the catalog.", {
            { "Catalog", id },
        })
        return nil
    end

    releaseSlots(id .. "#")
    bookData[id] = {}
    local converted = convertCatalogPatch(id, definition)
    converted.id = id
    converted.sections = converted.sections or {}
    local key = getCore():Define(converted)
    if not key then return nil end
    return getCatalogHandle(key)
end

--- Gets the handle of an existing catalog.
---@param reference any A catalog id, key or handle.
---@return table? catalog Nil when there is no such catalog.
function NativeCatalog.Get(reference)
    local key = getKey(reference)
    if key and isRunning() and getCore():Has(key) then return getCatalogHandle(key) end
    return nil
end

--- Checks whether a catalog's book is open: any catalog's, or one of them.
---@param reference any? A catalog id, key or handle; any catalog when nil.
---@return boolean open
function NativeCatalog.IsOpen(reference)
    if not isRunning() then return false end
    return getCore():IsOpen(reference ~= nil and getKey(reference) or nil) == true
end

--- Closes the open book, whichever catalog's it is, with its closing animation.
function NativeCatalog.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Listens to a catalog event, running the listener in its own thread after the
--- matching handler. With allResources it hears every resource's catalogs.
---@param name string The event's name: "open", "close", "turn", "focus",
--- "blur", "select", "buy", "view", "customize" or "prompt" (see Events). An
--- unknown name prints a warning and listens to nothing.
---@param handler fun(event: table) Gets the event; anything else prints a
--- warning and listens to nothing.
---@param options table? { allResources = boolean }, false by default.
---@return fun() off Stops listening.
function NativeCatalog.AddEventHandler(name, handler, options)
    ensureRegistered()
    options = type(options) == "table" and options or {}
    local details = {
        { "Handler", "AddEventHandler" },
        { "Event", tostring(name) },
    }
    if not EVENTS[name] then
        printWarning("Catalogs have no event by this name. Not listening.", details)
        return function() end
    end

    if type(handler) ~= "function" then
        printWarning("NativeCatalog.AddEventHandler needs a handler function. Not listening.", details)
        return function() end
    end

    -- Keep the handler, telling native-catalog when it is the first of its kind
    local all = options.allResources == true
    local byName = listeners[all and "all" or "own"]
    local first = byName[name] == nil
    byName[name] = byName[name] or {}
    byName[name][handler] = true
    if first and registered then
        getCore():SetListening(name, "after", all, true)
    end

    return function()
        if not byName[name] then return end

        byName[name][handler] = nil
        if not next(byName[name]) then
            byName[name] = nil
            if registered and isRunning() then
                getCore():SetListening(name, "after", all, false)
            end
        end
    end
end

--- Gets an item database item's catalog picture for each book layout it has one.
---@param item string|integer The item's name or hash.
---@return table? pictures { dict, texture } by layout name, such as grid4; nil
--- when the item isn't in the item database.
function NativeCatalog.GetItemPictures(item)
    if not isRunning() then return nil end
    return getCore():GetItemPictures(item)
end

--- Turns native-catalog's debug warnings for this resource's catalogs on or off, as
--- the native_catalog_debug convar does for every resource.
---@param on boolean True to print the warnings.
function NativeCatalog.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

ensureRegistered()
