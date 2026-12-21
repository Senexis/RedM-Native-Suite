-- The catalog book: the catalogs resources define, and the one open book
--
-- Opening loads the game's catalog flow and assets, then starts the handheld
-- item interaction or, at a counter, the counter's scene (counter.lua), and plays
-- the book's animations. Page turns follow the game's sheet model (sheets.lua)
-- and animations (anims.lua). One book can be open at a time, and never together
-- with a shop menu (native-shop)
--
-- States of the open book, after the game's book states:
-- - loading: flows, state machine, lightrig, textures and text blocks
-- - opening: the open anim plays and turns are off
-- - base: reading, where input turns pages, moves focus and runs handlers; while
--   the game's translation overlay is open (Read) the book takes no input
-- - turning: a turn's anim plays, and the target spread is shifted onto its
--   sheet, then mirrored
-- - viewing: at the counter, an item lies off the book under its own camera (the
--   weapon view); while a weapon is customized, its shop menu shows over the
--   counter and the book takes no input
-- - closing: the close anim plays, then everything is released

local Util <const> = NativeLib.Util
local Watches <const> = NativeLib.Watches
local Bind <const> = NativeLib.Bind
local UiFeed <const> = NativeLib.Natives.UiFeed
local UiStateMachine <const> = NativeLib.Natives.UiStateMachine
local Extras <const> = NativeLib.ExtraPrompts
local Stamps <const> = NativeCatalog.Stamps
local Pages <const> = NativeCatalog.Pages
local BookFocus <const> = NativeCatalog.BookFocus
local Sheets <const> = NativeCatalog.Sheets
local Busy <const> = NativeCatalog.Busy
local Counter <const> = NativeCatalog.Counter
local Shop <const> = NativeCatalog.Shop
local BookInput <const> = NativeCatalog.BookInput
local Anims <const> = NativeCatalog.Anims
local ItemDatabase <const> = NativeCatalog.ItemDatabase
local Panel <const> = NativeCatalog.Panel
local WeaponCameras <const> = NativeCatalog.WeaponCameras
local Interrupts <const> = NativeCatalog.Interrupts

---@class Book
---@field catalogs table<string, table> The defined catalogs, by full key.
---@field session table? The open book.
---@field handheld string? The key of the catalog the game's catalog item opens.
local Book = {
    catalogs = {},
    session = nil,
    handheld = nil,
}
NativeCatalog.Book = Book

local FLOW <const> = "catalog/catalog_preloader_flow"
local HANDHELD_ENTRY <const> = "HANDHELD_CATALOG"
local COUNTER_ENTRY <const> = "DEFAULT_MP_CATALOG"
local HANDHELD_MODEL <const> = `MP001_S_MP_CATALOGUE01X`
local MACHINE <const> = 0xF9E9025D
local LIGHTRIG <const> = "lightrig@player_journal"
local TASK <const> = "KIT_HANDHELD_CATALOG"
local CONTROL_CONTEXT <const> = `HANDHELDCATALOGUE`
local HUD_CONTEXTS <const> = { "HUD_CTX_IN_CATALOGUE_SHOP_MENU", "HUD_CTX_HACK_RADAR_FORCE_HIDE" }
local TEXT_BLOCKS <const> = { "shop", "satch" }

-- The satchel control, which the catalog keeps from opening the satchel over it
local SATCHEL <const> = Util.GetHash("INPUT_OPEN_SATCHEL_MENU")

-- The texture dictionaries the game's book requests before it opens
local DICTS <const> = {
    "default_index",
    "catalog_index_double",
    "default_note_page",
    "catalog_interior",
    "default_grid_of_3",
    "default_grid_of_3_type_2",
    "default_grid_of_4",
    "elements",
}

--- Gets the texture dictionaries of an opening book: the game's own, and the
--- stamps' in the game's language.
---@return string[] dicts The dictionary names.
local function getDictsToLoad()
    local dicts = Util.Copy(DICTS)
    for _, dict in pairs(Stamps.GetDicts()) do
        dicts[#dicts + 1] = dict
    end

    return dicts
end

local LOAD_TIMEOUT_MS <const> = 5000
local CLOSE_TIMEOUT_MS <const> = 6000
local SPREAD_TIMEOUT_MS <const> = 1000

-- How many text lines Read shows under the brand, name and price rows, as the
-- game's catalog page of the translation overlay (native-translate) has room for
local READ_LINES <const> = 22

-- The book's sound for each move direction, as the game's handheld book plays them
local MOVE_SOUNDS <const> = {
    up = "NAV_UP",
    down = "NAV_DOWN",
    left = "NAV_LEFT",
    right = "NAV_RIGHT",
}

--- Checks whether Select is refused for the focused item: its Select, or its Buy
--- where it has no Select, is showing but disabled.
---@param state table The prompt state, from getPromptState.
---@return boolean
local function isRefused(state)
    if state.select then return state.select.enabled == false end
    return state.buy ~= nil and state.buy.enabled == false
end

--- Gets the sound the game plays when Select is pressed on an item that can't be
--- chosen.
---@param item table The focused item.
---@return string sound LOCKED for a locked item, MAXED_OUT for one the player
--- owns, UNAFFORDABLE otherwise.
local function getRefusalSound(item)
    local price = type(item.price) == "table" and item.price or {}
    if item.locked == true or price.locked == true or NativeLib.Details.ReadRank(price.rank) then
        return "LOCKED"
    end
    if item.owned == true then return "MAXED_OUT" end
    return "UNAFFORDABLE"
end

--- Checks whether an item can be chosen: not when `enabled` is false, nor when it
--- is locked or rank-locked and does not set `enabled` itself.
---@param item table The item.
---@return boolean
local function isEnabled(item)
    if item.enabled ~= nil then return item.enabled ~= false end

    local price = type(item.price) == "table" and item.price or {}
    return item.locked ~= true and price.locked ~= true and NativeLib.Details.ReadRank(price.rank) == nil
end

-- ===================================================================
-- Catalogs
-- ===================================================================

--- Warns that an id is used by two sections or two items of a catalog.
---@param catalog table The catalog.
---@param kind string "Section" or "Item".
---@param id any The id used twice.
local function warnDuplicateId(catalog, kind, id)
    Util.Warn(("%s id '%s' is used twice. Using the last one for lookups."):format(kind, tostring(id)), {
        { "Catalog", catalog.key },
    })
end

--- Gets the lists of items a section shows: one per page when it has pages, or
--- its item list.
---@param section table The section.
---@return table[] lists
local function getItemLists(section)
    if type(section.pages) ~= "table" then return { section.items or {} } end

    local lists = {}
    for _, page in ipairs(section.pages) do
        lists[#lists + 1] = page.items or { page.item }
    end

    return lists
end

--- Gives the items of a section an id when they have none, and indexes them.
---@param catalog table The catalog.
---@param section table The section.
local function indexItems(catalog, section)
    local count = 0
    for _, list in ipairs(getItemLists(section)) do
        for _, item in pairs(list) do
            if type(item) == "table" then
                count = count + 1
                item.id = item.id or ("_" .. section.id .. "_" .. count)
                if catalog.items[item.id] then
                    warnDuplicateId(catalog, "Item", item.id)
                end

                catalog.items[item.id] = { item = item, section = section }
            end
        end
    end
end

local indexSection

--- Indexes the sub-sections of a section, which take the place of its items. A
--- sub-section can't have sections of its own.
---@param catalog table The catalog.
---@param section table The section.
---@param parent table? The section it is a sub-section of.
---@return boolean indexed False when the section has no sub-sections to index.
local function indexSubSections(catalog, section, parent)
    if type(section.sections) ~= "table" then return false end

    if parent then
        Util.Warn(("Section '%s' is a sub-section, so it can't have sections. Leaving them out."):format(tostring(section.id)), {
            { "Catalog", catalog.key },
        })
        return false
    end

    for position, child in ipairs(section.sections) do
        indexSection(catalog, child, section.id .. "_" .. position, section)
    end

    return true
end

--- Indexes one section and its items.
---@param catalog table The catalog.
---@param section table The section.
---@param id string The id it gets when it has none.
---@param parent table? The section it is a sub-section of.
function indexSection(catalog, section, id, parent)
    -- Index the section
    section.id = section.id or id
    section.parent = parent
    if catalog.sectionsById[section.id] then
        warnDuplicateId(catalog, "Section", section.id)
    end

    catalog.sectionsById[section.id] = section
    table.insert(catalog.order, section)

    -- Index its sub-sections, or else its items
    if not indexSubSections(catalog, section, parent) then
        indexItems(catalog, section)
    end
end

--- Gives every section and item an id, and indexes the items: catalog.items[id] = {
--- item, section }. Sub-sections get their section as parent; catalog.order lists
--- every section in book order, sub-sections after their section.
---@param catalog table The catalog to index.
local function indexCatalog(catalog)
    catalog.items = {}
    catalog.sectionsById = {}
    catalog.order = {}
    catalog.sections = type(catalog.sections) == "table" and catalog.sections or {}

    for sectionIndex, section in ipairs(catalog.sections) do
        indexSection(catalog, section, "_" .. sectionIndex)
    end
end

--- Copies a patch's fields into a catalog, section or item, leaving out its
--- protected keys; NativeCatalog.unset clears a field.
---@param target table The catalog, section or item.
---@param patch table The fields to copy.
---@param protected table<string, true> The keys to leave out.
local function applyPatch(target, patch, protected)
    for field, value in pairs(patch) do
        if not protected[field] then
            if Util.IsUnset(value) then
                value = nil
            end

            target[field] = value
        end
    end
end

--- Defines a catalog, replacing one with the same key.
---@param owner string The resource that defines it.
---@param definition table The catalog's definition.
---@return string key The catalog's full key.
function Book.Define(owner, definition)
    local key = owner .. ":" .. definition.id
    local catalog = definition
    catalog.key = key
    catalog.owner = owner
    catalog.prompts = type(catalog.prompts) == "table" and catalog.prompts or {}
    indexCatalog(catalog)

    -- Store it, then move the open book onto it when it replaces the open catalog
    local previous = Book.catalogs[key]
    Book.catalogs[key] = catalog
    Book.ClaimHandheld(catalog)
    local session = Book.session
    if previous and session and session.catalog == previous then
        session.catalog = catalog
        catalog.pages = previous.pages
        catalog.where = previous.where
        Book.Relayout(catalog)
    end

    return key
end

-- The game's catalog item: taking the catalog out of the satchel starts the item
-- interaction with the open anim, and the handheld catalog opens on it. A book
-- that ends while the interaction still runs, or one taken out while a book or
-- shop was open, opens again only once the interaction has ended. The watch
-- (watches.lua) runs only while a catalog is handheld and no book or shop is open
local OPEN_STATE <const> = Util.ToUnsigned(`MP_CATALOGUE_UNHOLSTER_S1`)

-- Whether the item interaction that runs has to end before the catalog opens
-- again, and the game time of the last check
local waitForTaskEnd = false
local itemCheckedAt = nil

--- Opens the handheld catalog once the item interaction starts its open anim.
local function checkItem()
    -- After a pause, an interaction that already runs has to end first
    local now = GetGameTimer()
    if itemCheckedAt == nil or now - itemCheckedAt > NativeLib.GetWatchIntervalMs() * 3 then
        waitForTaskEnd = true
    end

    itemCheckedAt = now
    local ped = PlayerPedId()
    if not Util.IsTrue(IsPedRunningInspectionTask(ped)) then
        waitForTaskEnd = false
    elseif not waitForTaskEnd and Util.ToUnsigned(GetItemInteractionState(ped)) == OPEN_STATE then
        waitForTaskEnd = true
        Util.Trace(("The catalog item is in use. Opening catalog '%s'."):format(Book.handheld))
        local ok, failure = Book.Open(Book.handheld, { fromItem = true })
        if failure == "disabled" or failure == "busy" then
            ClearPedSecondaryTask(ped)
        end

        if not ok then
            Util.Trace("The catalog item's catalog could not open:", {
                { "Reason", tostring(failure) },
            })
        end
    end
end

Watches.Add("catalog item", function()
    return Book.handheld ~= nil and Book.session == nil and not Util.IsShopShown()
end, checkItem)

--- Makes a catalog the one the game's catalog item opens when it says handheld =
--- true, or lets go of the item when it no longer does.
---@param catalog table The catalog.
function Book.ClaimHandheld(catalog)
    if catalog.handheld == true then
        if Book.handheld and Book.handheld ~= catalog.key and Book.catalogs[Book.handheld] then
            Util.Warn(("The catalog item now opens this catalog instead of '%s'."):format(Book.handheld), {
                { "Catalog", catalog.key },
            })
        end

        Book.handheld = catalog.key
        Watches.Start()
    elseif Book.handheld == catalog.key then
        Book.handheld = nil
    end
end

--- Gets the catalog with a key.
---@param key string The catalog's full key.
---@return table? catalog Nil when there is none.
function Book.Get(key)
    return Book.catalogs[key]
end

--- Forgets a catalog, and the handheld book when it is the one.
---@param key string The catalog's full key.
local function forgetCatalog(key)
    Book.catalogs[key] = nil
    if Book.handheld == key then
        Book.handheld = nil
    end
end

--- Removes a catalog, closing it if it is open.
---@param key string The catalog's full key.
function Book.Remove(key)
    local session = Book.session
    if session and session.catalog.key == key then
        Book.Finish(session, "script")
    end

    forgetCatalog(key)
end

--- Removes every catalog of a resource.
---@param owner string The resource's name.
function Book.RemoveOwner(owner)
    for key, catalog in pairs(Book.catalogs) do
        if catalog.owner == owner then
            local session = Book.session
            if session and session.catalog == catalog then
                Book.Finish(session, "stop")
            end

            forgetCatalog(key)
        end
    end
end

--- Checks whether a book is open.
---@return boolean
function Book.IsOpen()
    return Book.session ~= nil
end

-- ===================================================================
-- Writing the Spread
-- ===================================================================

--- Writes both pages of the spread on screen, with the focus.
---@param session table The open book.
local function writeSpread(session)
    local left = session.page - session.page % 2
    local focus = session.focus
    for number = left, left + 1 do
        Pages.Write(session.catalog, number, focus and focus.page == number and focus.slot or nil)
    end
end

--- Writes the Catalog container: the book prop and how the mouse on a page maps
--- onto the page list's layers.
---@param session table The open book.
local function writeCatalog(session)
    local writer = Bind.CreateWriter("Catalog")
    writer:WriteInt("CatalogEntityIndex", session.entity or 0)
    -- y = offset + scale * height on the page; the top sheet's layers fill 0 to
    -- 0.5, the bottom sheet's 0.5 to 1. The mouse is read from the bottom sheet, so
    -- every page maps onto it. The game's -0.5 and 0.75 for item pages split a
    -- page across both sheets
    writer:WriteFloat("CatalogPageLayoutScaleY", 0.5)
    writer:WriteFloat("CatalogPageLayoutOffsetY", 0.5)
end

--- Requests the textures of a spread's pages.
---@param catalog table The open catalog.
---@param page integer Any page of the spread.
---@return boolean loaded Whether all of them have loaded.
local function requestSpread(catalog, page)
    local left = page - page % 2
    local loaded = true
    for number = left, left + 1 do
        for dict in pairs(Pages.RequestTextures(catalog, number)) do
            if not Util.IsTrue(HasStreamedTextureDictLoaded(dict)) then
                loaded = false
            end
        end
    end

    return loaded
end

--- Lays a catalog's pages out again after a change, keeping the open book on the
--- same item.
---@param catalog table The catalog that changed.
function Book.Relayout(catalog)
    indexCatalog(catalog)

    -- Drop the pages of a closed catalog, and wait for an open one to be at rest
    local session = Book.session
    if not session or session.catalog ~= catalog then
        catalog.pages = nil
        return
    end

    if session.state ~= "base" or not catalog.pages then
        session.relayout = true
        return
    end

    -- Lay the pages out again
    session.relayout = false
    local item = BookFocus.GetItem(catalog, session.focus)
    catalog.pages = Pages.LayOut(catalog)
    catalog.indexBuilt = nil

    -- Find the focused item again, else keep the focus or the spread's first slot
    local focus = item and BookFocus.GetItemFocus(catalog, item.id)
    local page = focus and focus.page or math.min(session.page, catalog.pages.n - 1)
    session.page = page
    if focus then
        session.focus = focus
    elseif not BookFocus.IsValid(catalog, session.focus, page) then
        session.focus = BookFocus.GetFirst(catalog, page)
    end

    -- Put the spread on both sheets
    requestSpread(catalog, page)
    Sheets.Clear(catalog)
    Sheets.Shift(catalog, page, true, session.focus)
    Sheets.Shift(catalog, page, false, session.focus)
    writeCatalog(session)
end

--- Changes a catalog's keys. Sections and anything else that moves pages lay the
--- book out again; the title, index title and prompts only repaint.
---@param key string The catalog's full key.
---@param patch table The keys to change.
function Book.Update(key, patch)
    local catalog = Book.catalogs[key]
    if not catalog then return end

    applyPatch(catalog, patch, { key = true, owner = true, id = true })

    catalog.prompts = type(catalog.prompts) == "table" and catalog.prompts or {}
    Book.ClaimHandheld(catalog)
    if patch.sections ~= nil or patch.cover ~= nil then
        Book.Relayout(catalog)
    elseif Book.session and Book.session.catalog == catalog and catalog.pages and Book.session.state ~= "loading" then
        writeSpread(Book.session)
    end
end

--- Changes an item's keys and repaints it when it is on screen.
---@param key string The catalog's full key.
---@param id any The item's id.
---@param patch table The keys to change.
function Book.UpdateItem(key, id, patch)
    local catalog = Book.catalogs[key]
    local entry = catalog and catalog.items[id]
    if not entry then
        Util.Warn(("Item '%s' does not exist. Ignoring the update."):format(tostring(id)), {
            { "Catalog", tostring(key) },
        })
        return
    end

    applyPatch(entry.item, patch, { id = true })

    Book.RepaintItem(catalog, id)
end

--- Changes a section's keys and lays the book out again, keeping the open book on
--- the same item.
---@param key string The catalog's full key.
---@param id any The section's id.
---@param patch table The keys to change.
function Book.UpdateSection(key, id, patch)
    local catalog = Book.catalogs[key]
    local section = catalog and catalog.sectionsById[id]
    if not section then
        Util.Warn(("Section '%s' does not exist. Ignoring the update."):format(tostring(id)), {
            { "Catalog", tostring(key) },
        })
        return
    end

    applyPatch(section, patch, { id = true, parent = true })

    Book.Relayout(catalog)
end

--- Repaints an item when its page is on screen.
---@param catalog table The catalog.
---@param itemId any The item's id.
function Book.RepaintItem(catalog, itemId)
    local session = Book.session
    if not session or session.catalog ~= catalog or not catalog.where then return end

    local where = catalog.where[itemId]
    if not where or where.page - where.page % 2 ~= session.page - session.page % 2 then return end

    Pages.RequestTextures(catalog, where.page)
    local focus = session.focus
    Pages.Write(catalog, where.page, focus and focus.page == where.page and focus.slot or nil)
end

-- ===================================================================
-- Handlers
-- ===================================================================

--- Creates the event a handler gets.
---@param session table The open book.
---@param item table? The item the event is about.
---@param section table? The section the event is about.
---@param extra table? More fields to put on the event.
---@return table event The event.
local function createEvent(session, item, section, extra)
    local event = {
        catalog = session.catalog.key,
        section = section and section.id or nil,
        item = item and item.id or nil,
        page = session.page,
        context = session.context,
    }

    return Util.Assign(event, extra or {})
end

--- Gets where an item's keys are looked up, nearest first: the item, its section,
--- the section's parent and the catalog.
---@param catalog table The catalog.
---@param item table? The item.
---@param section table? The item's section.
---@return table[] owners The owners, with false for the ones it does not have.
local function getOwners(catalog, item, section)
    return {
        item or false,
        section or false,
        section and section.parent or false,
        catalog,
    }
end

--- Gets the focused item and its section. Without a focused item, the section is
--- the one of the page on screen when onPage is set, else nil.
---@param session table The open book.
---@param onPage boolean? Whether to fall back to the section of the page on
--- screen.
---@return table? item The focused item.
---@return table? section Its section.
local function getFocused(session, onPage)
    local catalog = session.catalog
    local item = BookFocus.GetItem(catalog, session.focus)
    local entry = item and catalog.items[item.id]
    local section = entry and entry.section
    if not section and onPage then
        section = Pages.GetSection(catalog, session.page)
    end

    return item, section
end

--- Gets the handler slot for a key: the item's, else its section's, else the
--- catalog's.
---@param catalog table The catalog.
---@param item table? The item.
---@param section table? The item's section.
---@param key string The handler key, such as "onSelect".
---@return string? slot Nil when none of them has the handler.
local function getHandlerSlot(catalog, item, section, key)
    for _, owner in ipairs(getOwners(catalog, item, section)) do
        if owner and type(owner[key]) == "string" then return owner[key] end
    end

    return nil
end

--- Runs a handler, making the book busy while it runs when busy is set, and sends
--- the matching event.
---@param session table The open book.
---@param key string The handler key, such as "onSelect".
---@param item table? The item the event is about.
---@param section table? The section the event is about.
---@param extra table? More fields to put on the event.
---@param busy boolean? Whether the book is busy while the handler runs.
---@return boolean ran Whether a handler was found.
local function runHandler(session, key, item, section, extra, busy)
    local catalog = session.catalog
    local event = createEvent(session, item, section, extra)
    NativeCatalog.Bridge.Emit(catalog.owner, key:sub(3, 3):lower() .. key:sub(4), event)

    local slot = getHandlerSlot(catalog, item, section, key)
    if not slot then return false end

    NativeCatalog.Bridge.RunHandler(catalog.owner, slot, event, busy and Busy.Start(catalog.owner) or nil)
    return true
end

-- ===================================================================
-- Prompts
-- ===================================================================

--- Gets a prompt's setting, from the item, else its section, else the catalog.
---@param catalog table The catalog.
---@param item table? The item.
---@param section table? The item's section.
---@param name string The prompt's name.
---@return any setting False, a label, or { label, enabled, visible }.
local function getPromptSetting(catalog, item, section, name)
    for _, owner in ipairs(getOwners(catalog, item, section)) do
        local prompts = owner and owner.prompts
        if type(prompts) == "table" and prompts[name] ~= nil then return prompts[name] end
    end

    return nil
end

--- Reads a prompt setting into { label, enabled, hold }.
---@param value any The prompt's setting.
---@param default boolean Whether the prompt shows when it is not set.
---@return table? prompt Nil when the prompt is off.
local function readPrompt(value, default)
    if value == nil then return default and {} or nil end
    if value == false then return nil end
    if value == true then return {} end
    if type(value) == "table" and not Util.IsTextValue(value) then
        if value.visible == false then return nil end
        return {
            label = value.label ~= nil and Util.GetTextString(value.label) or nil,
            enabled = value.enabled,
            hold = value.hold == true,
        }
    end

    return { label = Util.GetTextString(value) }
end

-- The book's own prompt names; any other name in `prompts` is an extra prompt
local BOOK_PROMPTS <const> = { select = true, buy = true, back = true, view = true, read = true }

--- Gets the extra prompts for the focus, in order: every other name in the item's,
--- its section's or the catalog's prompts that is shown, as menus have them. An
--- extra's control, order and hold come from the first of those that gives one.
---@param session table The open book.
---@return table[] extras Each with name, control, label, enabled, hold and order.
local function getExtraPrompts(session)
    local catalog = session.catalog
    local item, section = getFocused(session, true)
    local sources = {}
    for _, owner in ipairs(getOwners(catalog, item, section)) do
        if owner and type(owner.prompts) == "table" then
            sources[#sources + 1] = owner.prompts
        end
    end

    return Extras.Collect(sources, function(name)
        return not BOOK_PROMPTS[name]
    end, function(name)
        local shown = readPrompt(getPromptSetting(catalog, item, section, name), false)
        if not shown then return nil end
        return { label = shown.label or name, enabled = shown.enabled ~= false }
    end, function(name)
        Util.DebugWarn(catalog.owner, ("Extra prompt '%s' has no control. Not showing it."):format(tostring(name)), {
            { "Catalog", catalog.key },
        })
    end)
end

--- Checks whether an item's View can lay it on the counter: at the counter, unless
--- the item, its section or the catalog sets `weaponView = false`.
---@param session table The open book.
---@param item table? The item.
---@param section table? The item's section.
---@return boolean
local function canView(session, item, section)
    if session.mode ~= "counter" or not item then return false end
    for _, owner in ipairs(getOwners(session.catalog, item, section)) do
        if owner and owner.weaponView == false then return false end
    end

    return true
end

--- Gets the weapon an item's View lays on the counter, for a viewable item with a
--- weapon.
---@param session table The open book.
---@param item table? The item.
---@param section table? The item's section.
---@return integer? weapon The weapon's hash.
local function getWeapon(session, item, section)
    if not canView(session, item, section) then return nil end
    return Counter.GetWeapon(item)
end

--- Gets what an item shows in the counter's view, by the same rules as getWeapon: a
--- weapon, or another item with a model (Counter.GetSubject).
---@param session table The open book.
---@param item table? The item.
---@param section table? The item's section.
---@return table? subject What the view shows.
local function getSubject(session, item, section)
    if not canView(session, item, section) then return nil end
    return Counter.GetSubject(item)
end

--- Gets the shop menu key a catalog item names (`opens`, `customize`).
---@param catalog table The catalog.
---@param ref any A menu's key, or an id of one of the catalog owner's menus.
---@return string? key The menu's full key.
local function getMenuKey(catalog, ref)
    return Shop.GetMenuKey(catalog.owner, ref)
end

--- Lists the items of a section that lie on the counter (weapons, and other items
--- with a model), in book order.
---@param session table The open book.
---@param section table The section.
---@return table[] items
local function getCounterItems(session, section)
    local catalog = session.catalog
    local list = {}
    for number = 0, catalog.pages.n - 1 do
        local page = catalog.pages[number]
        local slots = page and page.kind == "items" and Pages.GetFocusSlots(catalog, number) or {}
        for _, slot in ipairs(slots) do
            local other = page.items[slot.slot]
            local entry = catalog.items[other.id]
            if entry and entry.section == section and getSubject(session, other, section) then
                list[#list + 1] = other
            end
        end
    end

    return list
end

--- Gets the items before and after an item in the weapon view: the items of its
--- section that lie on the counter (weapons, and other items with a model), in book
--- order.
---@param session table The open book.
---@param item table The item in the view.
---@return table? previous The item before it.
---@return table? next The item after it.
local function getWeaponNeighbors(session, item)
    local list = getCounterItems(session, session.catalog.items[item.id].section)
    for position = #list, 1, -1 do
        if list[position].id == item.id then return list[position - 1], list[position + 1] end
    end

    return nil, nil
end

--- Sets the prompts an item shows, grayed out for an item that can't be chosen.
---@param state table The prompt state being built.
---@param catalog table The catalog.
---@param item table The focused item.
---@param section table The item's section.
local function setItemPrompts(state, catalog, item, section)
    local hasSelect = item.opens ~= nil or item.customize ~= nil or getHandlerSlot(catalog, item, section, "onSelect") ~= nil
    state.select = readPrompt(getPromptSetting(catalog, item, section, "select"), hasSelect)
    state.buy = readPrompt(getPromptSetting(catalog, item, section, "buy"), false)
    state.view = readPrompt(getPromptSetting(catalog, item, section, "view"), true)
    if item.read ~= false and item.advert == nil then
        state.read = readPrompt(getPromptSetting(catalog, item, section, "read"), true)
    end

    if isEnabled(item) then return end

    for _, name in ipairs({ "select", "buy" }) do
        if state[name] then
            state[name].enabled = false
        end
    end
end

--- Gets what the prompts show for the focus.
---@param session table The open book.
---@return table state The prompt state for BookInput.ShowPrompts.
local function getPromptState(session)
    local catalog = session.catalog
    local focus = session.focus
    local page = focus and catalog.pages[focus.page]
    local onIndex = page ~= nil and page.kind == "index"
    local item, section = getFocused(session)
    local left = session.page - session.page % 2

    -- Set the turns and Back
    local state = {
        canPrevious = left >= 2,
        canNext = left + 2 < catalog.pages.n,
        onIndex = left == 0,
        busy = Busy.IsBusy(),
        closing = BookInput.closing,
        back = readPrompt(getPromptSetting(catalog, item, section, "back"), true),
        zoom = session.mode == "counter",
    }

    -- Set the item prompts
    if onIndex then
        state.select = {}
    elseif item then
        setItemPrompts(state, catalog, item, section)
    end

    -- Keep the pages from turning on a weapon, since the item prompts move between the
    -- section's weapons
    local viewing = session.viewing
    if viewing then
        state.canPrevious = false
        state.canNext = false
        state.onIndex = false
        state.zoom = false
        state.viewing = true
        state.items = { previous = viewing.previous ~= nil, next = viewing.next ~= nil }
    end

    return state
end

-- ===================================================================
-- Focus & Turns
-- ===================================================================

--- Moves focus, repainting the pages it leaves and enters, and runs onBlur and
--- onFocus.
---@param session table The open book.
---@param focus table? The focus to move to.
local function setFocus(session, focus)
    local catalog = session.catalog
    local previous = session.focus
    if previous and focus and previous.page == focus.page and previous.slot == focus.slot then
        return
    end

    -- Repaint the pages on screen that focus leaves or enters
    session.focus = focus
    local left = session.page - session.page % 2
    for _, changed in ipairs({ previous or false, focus or false }) do
        if changed and changed.page - changed.page % 2 == left then
            Pages.Write(catalog, changed.page, focus and focus.page == changed.page and focus.slot or nil)
        end
    end

    -- Mark an unseen item as seen once focus leaves it
    local before = BookFocus.GetItem(catalog, previous)
    local after = BookFocus.GetItem(catalog, focus)
    if before and before ~= after and before.new == "unseen" then
        session.seen[before.id] = true
    end

    -- Run onBlur and onFocus
    if before and before ~= after then
        runHandler(session, "onBlur", before, catalog.items[before.id].section)
    end

    if after and after ~= before then
        runHandler(session, "onFocus", after, catalog.items[after.id].section)
    end
end

-- How long a counter turn waits for its scene before it plays anyway
local TURN_WAIT_MS <const> = 4000

--- Starts a turn to a page. Within the spread on screen only focus moves.
---@param session table The open book.
---@param target integer The page to turn to.
---@param focus table? Where focus lands; the spread's first slot by default.
function Book.Turn(session, target, focus)
    local catalog = session.catalog
    target = Util.Clamp(target, 0, catalog.pages.n - 1)
    if target - target % 2 == session.page - session.page % 2 then
        setFocus(session, focus or session.focus or BookFocus.GetFirst(catalog, target))
        return
    end

    -- Wait for the target spread's images, and at the counter for the scene to be back
    -- at rest with the turn's playlist loaded, as the game does
    local name = Anims.GetTurnAnim(session.page, target)
    local spreadLoaded = requestSpread(catalog, target)
    local waited = session.waitedFor == target and GetGameTimer() - session.waitedSince > TURN_WAIT_MS
    if not waited and (not spreadLoaded or not Anims.IsAtRest() or not Anims.IsReady(name)) then
        if session.waitedFor ~= target then
            Util.Trace(("Turn to page %d waits for its images, the scene to rest or its playlist."):format(target))
            session.waitedSince = GetGameTimer()
        end

        session.waitedFor = target
        session.pendingTurn = { page = target, focus = focus }
        return
    end

    -- Start the turn
    session.waitedFor = nil
    local anim = Anims.list[name]
    local ped = PlayerPedId()
    session.turn = {
        target = target,
        name = name,
        anim = anim,
        focus = focus,
        shifted = false,
        frames = 0,
    }

    -- Write the target spread's pages now on backward turns on the handheld, since
    -- they wait for the page under the turning one before shifting
    -- At the counter the sheet changes the frame after the anim starts, as in the
    -- game, once the scene has left its rest
    if anim.backward or session.mode == "counter" then
        Sheets.Shift(catalog, target, Anims.IsTopTurn(anim), focus, false)
    else
        Sheets.Shift(catalog, target, Anims.IsTopTurn(anim), focus)
        session.turn.shifted = true
    end

    -- Play the turn's anim
    Anims.Play(ped, name)
    session.state = "turning"
    BookInput.Reset()
end

--- Gets the first page of the next or previous section from the spread on screen,
--- or the index.
---@param session table The open book.
---@param step integer 1 for the next section, -1 for the previous one.
---@return integer? page Nil when there is no section that way.
local function getSectionJump(session, step)
    local catalog = session.catalog
    local spread = session.page // 2
    local starts = {}
    for _, section in ipairs(catalog.order) do
        if section.firstPage then
            starts[#starts + 1] = section.firstPage
        end
    end

    -- Find the first section after the spread
    if step > 0 then
        for _, first in ipairs(starts) do
            if first // 2 > spread then return first end
        end

        return nil
    end

    -- Find the last section before the spread, else the index
    for position = #starts, 1, -1 do
        if starts[position] // 2 < spread then return starts[position] end
    end

    return spread > 0 and 1 or nil
end

--- Gets where Back goes from the spread on screen, one level up as in the game:
--- from a sub-section to its section's sub-index, from anything else to the main
--- index, with the row of where it came from focused.
---@param session table The open book.
---@return integer page The index page.
---@return table focus The row to focus.
local function getUpTarget(session)
    local catalog = session.catalog
    local section = Pages.GetSection(catalog, session.page)
    local parent = section and section.parent
    local page = parent and parent.indexPage or 1
    for row, entry in ipairs(Pages.GetIndexRows(catalog, page)) do
        if entry == section then return page, { page = page, slot = row } end
    end

    return page, { page = page, slot = 1 }
end

-- ===================================================================
-- Opening & Closing
-- ===================================================================

--- Gets where the book opens: a page and the focus there.
---@param catalog table The catalog that opens.
---@param options table The open options: item, section or page.
---@return integer page The page to open at.
---@return table? focus The focus on that page.
local function getStart(catalog, options)
    -- Open at the item, when it is laid out
    if options.item ~= nil then
        local focus = BookFocus.GetItemFocus(catalog, options.item)
        if focus then return focus.page, focus end
        Util.Warn(("Item '%s' to open at does not exist. Ignoring it."):format(tostring(options.item)), {
            { "Catalog", catalog.key },
        })
    end

    -- Open at the section, when it has pages
    if options.section ~= nil then
        local section = catalog.sectionsById[options.section]
        if section and section.firstPage then
            return section.firstPage, BookFocus.GetFirst(catalog, section.firstPage)
        end
        Util.Warn(("Section '%s' to open at does not exist. Ignoring it."):format(tostring(options.section)), {
            { "Catalog", catalog.key },
        })
    end

    -- Open at the page, else at the index
    if type(options.page) == "number" then
        local page = Util.Clamp(math.floor(options.page), 0, catalog.pages.n - 1)
        return page, BookFocus.GetFirst(catalog, page)
    end

    return 1, BookFocus.GetFirst(catalog, 1)
end

--- Loads the flow, state machine, lightrig, textures and text blocks.
---@param session table The opening book.
---@return boolean ok Whether everything the book needs loaded and the book is
--- still opening.
local function loadAssets(session)
    -- Request the counter's scene or the lightrig, the textures and the text
    if session.mode == "counter" then
        Counter.Request(session, PlayerPedId())
    else
        session.lightrig = CreateAnimScene(LIGHTRIG, 0, "plMain", false, true)
        LoadAnimScene(session.lightrig)
    end

    session.dicts = getDictsToLoad()
    for _, dict in ipairs(session.dicts) do
        RequestStreamedTextureDict(dict, false)
    end

    Stamps.RequestCustom(session.catalog)

    Util.RequestTextBlocks(TEXT_BLOCKS)

    -- Load the flow, then enter it and create the state machine
    session.block = Util.RequestFlow(FLOW)
    if not Util.WaitFor(function()
        return Book.session ~= session or Util.IsFlowLoaded(session.block)
    end, LOAD_TIMEOUT_MS) then
        Util.Warn("The catalog's flow block did not load. Closing the book.", {
            { "Flow", FLOW },
        })
        return false
    end

    if Book.session ~= session then return false end

    local entry = session.mode == "counter" and COUNTER_ENTRY or HANDHELD_ENTRY
    UiStateMachine.EnterFlowBlock(session.block, entry)
    if not UiStateMachine.IsStateMachineCreated(MACHINE) then
        UiStateMachine.CreateStateMachine(MACHINE, session.block)
    end

    session.machine = true
    SetScriptGfxDrawOrder(4)

    -- Clear the book's own databinding: the page list and the Catalog container
    Bind.Remove(Pages.ROOT)
    Bind.Remove("Catalog")
    Bind.MarkList(Pages.LIST)
    Sheets.Reset()

    -- Wait for the counter's scene and book, since the counter can't open without them
    if session.mode == "counter" then
        if not Util.WaitFor(function()
            return Book.session ~= session or Counter.IsLoaded(session)
        end, LOAD_TIMEOUT_MS) then
            Util.Warn("The counter's scene, playlists or book did not load. Closing the book.")
            return false
        end
    end

    -- Wait for the lightrig, textures and text, opening anyway when they are late
    local loaded = Util.WaitFor(function()
        if Book.session ~= session then return true end
        if session.lightrig and not Util.IsTrue(IsAnimSceneLoaded(session.lightrig, true, false)) then
            return false
        end
        for _, dict in ipairs(session.dicts) do
            if not Util.IsTrue(HasStreamedTextureDictLoaded(dict)) then return false end
        end

        return Util.AreTextBlocksLoaded(TEXT_BLOCKS)
    end, LOAD_TIMEOUT_MS)
    if not loaded then
        Util.Warn("The book's textures, text or lightrig did not load in time. Opening anyway.")
    end

    return Book.session == session
end

--- Sets the player up for reading, as the game does when its book opens.
---@param session table The opening book.
---@param ped integer The player's ped.
local function setUpPlayer(session, ped)
    -- Start the lightrig on the player
    if session.lightrig and Util.IsTrue(IsAnimSceneLoaded(session.lightrig, true, false)) then
        local position = GetEntityCoords(ped, true, false)
        local rotation = GetEntityRotation(ped, 2)
        SetAnimSceneOrigin(session.lightrig, position.x, position.y, position.z, rotation.x, rotation.y, rotation.z, 2)
        AttachAnimSceneToEntityPreservingLocation(session.lightrig, ped, -1)
        if not Util.IsTrue(IsAnimSceneRunning(session.lightrig, false)) then
            StartAnimScene(session.lightrig)
        end
    end

    -- Holster the player's weapon, and at the counter leave them unarmed at once, as
    -- the game does, so the scene's hands are free for the book
    local counter = session.mode == "counter"
    HidePedWeapons(ped, 2, counter)
    if counter then
        local _, held = GetCurrentPedWeapon(ped, true, 0, false)
        if Util.ToUnsigned(held) ~= Util.ToUnsigned(`WEAPON_UNARMED`) then
            SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true, 0, false, false)
        end
    end

    if Util.IsTrue(GetPedCrouchMovement(ped)) then
        SetPedCrouchMovement(ped, false, 0, false)
    end

    -- Clear the feed and hide the HUD
    UiFeed.ClearChannel(1, true, false)
    UiFeed.ClearChannel(3, true, false)
    for _, context in ipairs(HUD_CONTEXTS) do
        EnableHudContext(joaat(context))
    end

    DisplayRadar(false)
    Citizen.InvokeNative(0x1A9F09AB458D49C6, 1) -- _0x1A9F09AB458D49C6
    BookInput.Start(session.mode == "counter")
end

--- Releases the texture dictionaries the book's pictures streamed in: those of item
--- images and the item database's. The next request streams them in again.
local function releaseDicts()
    local dicts = {}
    for _, requested in ipairs({ Bind.dicts.requested, ItemDatabase.dicts }) do
        for dict in pairs(requested) do
            dicts[dict] = true
        end
    end

    for dict in pairs(dicts) do
        SetStreamedTxdAsNoLongerNeeded(dict)
    end

    Bind.dicts = { requested = {}, pending = {} }
end

--- Releases everything the book holds and ends the session.
---@param session table The open book.
---@param reason string Why it closed: "player", "script", "damage", "stop" or
--- "error".
function Book.Finish(session, reason)
    if Book.session ~= session then return end

    Book.session = nil
    Watches.Start()
    local catalog = session.catalog
    local ped = PlayerPedId()
    if session.opened then
        Util.PlaySound("QUIT")
    end

    -- End the item interaction, unless the player closed the book with it
    if session.mode == "handheld" and reason ~= "player" and Util.IsTrue(IsPedRunningInspectionTask(ped)) then
        ClearPedSecondaryTask(ped)
    end

    -- Close a menu open over the book
    if session.customizing or session.menu then
        session.customizing = nil
        session.menu = nil
        Shop.Close()
    end

    -- Stop the input, prompts, anims, panel, counter and overlay
    BookInput.Stop()
    Extras.Clear()
    Anims.Stop()
    Panel.Release()
    Counter.Release(session)
    if session.reading then
        NativeTranslate.Close()
    end

    -- Clear the databinding and release the flow
    Sheets.Clear(catalog)
    Bind.Remove(Pages.ROOT)
    Bind.Remove("Catalog")
    catalog.indexBuilt = nil

    Util.ReleaseFlow(session, MACHINE)

    -- Release the lightrig, textures and stamps
    if session.lightrig and Util.IsTrue(DoesAnimSceneExist(session.lightrig)) then
        DeleteAnimScene(session.lightrig)
    end

    for _, dict in ipairs(session.dicts or {}) do
        SetStreamedTextureDictAsNoLongerNeeded(dict)
    end

    Stamps.Release()

    -- Release the text blocks unless a shop menu or an info card still reads them, and
    -- the textures the book's pictures streamed in
    if not Util.IsShopShown() then
        for _, block in ipairs(TEXT_BLOCKS) do
            TextBlockDelete(block)
        end
    end

    releaseDicts()

    -- Show the HUD again
    Citizen.InvokeNative(0x1A9F09AB458D49C6, 0) -- _0x1A9F09AB458D49C6
    for _, context in ipairs(HUD_CONTEXTS) do
        DisableHudContext(joaat(context))
    end

    DisplayRadar(true)
    Busy.EndAll()

    Util.Trace(("Catalog closed (%s)."):format(reason))
    if session.opened then
        runHandler(session, "onClose", nil, nil, { reason = reason })
    end
end

--- Starts closing the book with its close anim.
---@param session table The open book.
---@param reason string Why it closes, as Book.Finish takes it.
function Book.Close(session, reason)
    if session.state == "closing" then return end

    if reason == "player" then
        Util.PlaySound("BACK")
    end

    -- Finish a loading book at once; otherwise close once the book is back at rest
    if session.state ~= "base" then
        if session.state == "loading" then
            Book.Finish(session, reason)
        else
            session.closeReason = session.closeReason or reason
            if session.customizing then
                Shop.Close()
            end

            if session.state == "viewing" then
                Counter.LeaveView(session)
            end
        end

        return
    end

    -- Play the close anim
    session.state = "closing"
    session.closeReason = reason
    BookInput.ShowPrompts(nil)
    Anims.Play(PlayerPedId(), session.page < 2 and "close" or "closeFromSection")
end

--- Opens the shop menu an item names in `opens` over the open book. The book takes
--- no input until the menu closes: Back from it goes back to reading at the item,
--- and holding Back closes the book too.
---@param session table The open book.
---@param item table The item that opens the menu.
---@param ref any? The menu: the item's `opens` by default.
function Book.OpenMenu(session, item, ref)
    ref = ref or item.opens
    local menuKey = getMenuKey(session.catalog, ref)
    if not Shop.HasMenu(menuKey) then
        Util.Warn(("Item '%s' opens a menu that does not exist, or native-shop is not running. Ignoring it."):format(tostring(item.id)), {
            { "Catalog", session.catalog.key },
            { "Menu", tostring(ref) },
        })
        return
    end

    session.menu = { item = item.id, key = menuKey }
    BookInput.Reset()
    BookInput.ShowPrompts(nil)
    local ok, failure = Shop.OpenMenu(menuKey, {
        overBook = true,
        context = session.options.context,
    }, function(_, held)
        if Book.session ~= session or not session.menu then return end

        session.menu = nil
        BookInput.Reset()
        if held then
            session.closeReason = session.closeReason or "player"
        end
    end)
    if not ok then
        Util.Warn("A catalog's menu could not open:", {
            { "Catalog", session.catalog.key },
            { "Menu", menuKey },
            { "Reason", tostring(failure) },
        })
        session.menu = nil
    end
end

-- ===================================================================
-- The Counter's Weapon View & Customization
-- ===================================================================

-- What the view does once the item is lifted, besides showing it: open its
-- customization menu, or run its Buy
local AFTER_CUSTOMIZE <const> = "customize"
local AFTER_BUY <const> = "buy"

-- A customization menu's item with `component = false` shows no component
local NO_COMPONENT <const> = "none"

local ZOOM_CONTROL <const> = "INPUT_INSPECT_ZOOM"

--- Lays an item on the counter: the scene lifts it from the book and the camera
--- moves onto it, as the game's View on a weapon does. Then, as `after` says, its
--- customization menu opens or its Buy runs.
---@param session table The open book.
---@param item table The item to lay on the counter.
---@param subject table What the view shows, from getSubject.
---@param after string? AFTER_CUSTOMIZE or AFTER_BUY.
function Book.ViewWeapon(session, item, subject, after)
    local section = session.catalog.items[item.id].section
    local previous, following = getWeaponNeighbors(session, item)
    session.state = "viewing"
    session.viewing = { previous = previous, next = following, after = after }
    Counter.EnterView(session, item, subject)
    BookInput.Reset()
    BookInput.ShowPrompts(nil)
    if after == nil then
        Util.PlaySound("SELECT")
    end

    runHandler(session, "onView", item, section, { weapon = true })
end

--- Moves the weapon view to the section's previous or next item. Focus moves with
--- it; when the item is on another spread the book, out of the camera's view, goes
--- there without turning.
---@param session table The open book.
---@param step integer -1 or 1.
local function swapWeapon(session, step)
    local target = session.viewing.next
    if step < 0 then
        target = session.viewing.previous
    end

    if not target then
        Util.PlaySound("NAV_ERROR")
        return
    end

    local catalog = session.catalog
    local focus = BookFocus.GetItemFocus(catalog, target.id)
    if not focus then return end

    -- Put the item's spread on both sheets when it is on another one, keeping the old
    -- focus so setFocus still sees where focus was
    if focus.page - focus.page % 2 ~= session.page - session.page % 2 then
        local before = session.focus
        session.page = focus.page
        requestSpread(catalog, focus.page)
        Sheets.Clear(catalog)
        Sheets.Shift(catalog, focus.page, true, focus)
        Sheets.Shift(catalog, focus.page, false, focus)
        writeCatalog(session)
        session.focus = before
    end

    -- Move focus, then swap the item on the counter
    setFocus(session, focus)
    Util.PlaySound(MOVE_SOUNDS[step < 0 and "left" or "right"])
    local section = catalog.items[target.id].section
    session.viewing.previous, session.viewing.next = getWeaponNeighbors(session, target)
    Counter.SwapView(session, target, getSubject(session, target, section))
end

--- Gets a component name or hash from a menu row as a signed hash.
---@param value any A component name, a hash, or false for none.
---@return any component The signed hash, NO_COMPONENT for false, or nil.
local function getComponent(value)
    if value == false then return NO_COMPONENT end
    if type(value) == "string" then
        value = joaat(value)
    end

    if type(value) ~= "number" then return nil end
    return Util.ToSigned(value)
end

--- Gets the component a customization menu shows on the weapon when focus is
--- elsewhere: its equipped row's (`equipped = true` with a `component`).
---@param menu table? The customization menu: { key, cameraPage, items }.
---@return any component Nil when no row is equipped, leaving the weapon as is.
local function getEquippedComponent(menu)
    if not menu then return nil end

    for _, row in ipairs(menu.items or {}) do
        if row.equipped == true and row.component ~= nil then return getComponent(row.component) end
    end

    return nil
end

--- Takes the components of a menu out of a list of components.
---@param wanted integer[] The component hashes, changed in place.
---@param group table<integer, true> The menu's components, by hash.
local function removeGroup(wanted, group)
    for position = #wanted, 1, -1 do
        if group[wanted[position]] then
            table.remove(wanted, position)
        end
    end
end

--- Puts the customization's components on the weapon: the item's own `components`,
--- then for each menu the player looked through, in order, its shown component in
--- place of the menu's others.
---@param session table The open book.
local function applyCustomization(session)
    local custom = session.customizing
    local entry = session.catalog.items[custom.item]
    local wanted = Counter.GetComponentHashes(entry and entry.item.components)

    for _, key in ipairs(custom.order) do
        local shown = custom.shown[key]
        if shown ~= nil then
            removeGroup(wanted, custom.groups[key])
            if shown ~= NO_COMPONENT then
                wanted[#wanted + 1] = shown
            end
        end
    end

    Counter.SetComponents(session, wanted)
end

--- Follows the focus in a customization menu: the focused row's `component`
--- replaces the menu's others and the camera moves to it. A menu left for another
--- shows its equipped component again.
---@param session table The open book.
---@param menu table The menu on screen: { key, cameraPage, items }, each row
--- { component, equipped, cameraPage }.
---@param row table? The focused row.
local function followCustomizeFocus(session, menu, row)
    local custom = session.customizing
    if not custom or Book.session ~= session then return end

    -- Show the equipped component again on the menu the player left
    if custom.menu ~= menu.key then
        if custom.menu then
            custom.shown[custom.menu] = getEquippedComponent(custom.menus[custom.menu])
        end

        custom.menu = menu.key
    end

    custom.menus[menu.key] = menu

    -- Collect the menu's components, so the shown one replaces the others
    local group = custom.groups[menu.key]
    if not group then
        group = {}
        custom.groups[menu.key] = group
        table.insert(custom.order, menu.key)
    end

    for _, other in ipairs(menu.items or {}) do
        local component = getComponent(other.component)
        if component and component ~= NO_COMPONENT then
            group[component] = true
        end
    end

    -- Show the focused row's component
    local values = row or {}
    local component = getComponent(values.component)
    if component ~= nil then
        if component ~= NO_COMPONENT then
            group[component] = true
        end

        custom.shown[menu.key] = component
    end

    -- Aim the camera at the component, on the row's camera page or else the menu's
    custom.component = (component ~= nil and component ~= NO_COMPONENT) and component or 0
    local page = values.cameraPage
    if page == nil then
        page = menu.cameraPage
    end

    custom.page = type(page) == "string" and joaat(page) or page
    applyCustomization(session)
end

--- Ends a customization once its menu has closed: the weapon goes back on the book,
--- as the game shifts it back. When holding Back closed the whole shop, the book
--- closes too.
---@param session table The open book.
---@param held boolean Whether the menu closed because Back was held.
local function endCustomization(session, held)
    local custom = session.customizing
    if not custom or Book.session ~= session then return end

    session.customizing = nil
    Counter.Aim(session, nil)
    if held then
        session.closeReason = session.closeReason or "player"
    end

    local entry = session.catalog.items[custom.item]
    runHandler(session, "onCustomize", entry and entry.item, entry and entry.section, {
        open = false,
    })
    Counter.LeaveView(session)
end

--- Opens an item's customization menu over the counter, with the weapon lifted. The
--- book takes no input until the menu closes.
---@param session table The open book.
---@param item table The item to customize.
local function customize(session, item)
    local key = getMenuKey(session.catalog, item.customize)
    if not Shop.HasMenu(key) then
        Util.Warn(("Item '%s' customizes with a menu that does not exist, or native-shop is not running. Ignoring it."):format(tostring(item.id)), {
            { "Catalog", session.catalog.key },
            { "Menu", tostring(item.customize) },
        })
        return
    end

    -- Start the customization and follow the menu's focus
    session.customizing = {
        item = item.id,
        groups = {},
        order = {},
        shown = {},
        menus = {},
        component = 0,
    }
    BookInput.Reset()
    BookInput.ShowPrompts(nil)

    -- Open the menu over the book, following its focus
    local ok, failure = Shop.OpenMenu(key, {
        overBook = true,
        context = session.options.context,
    }, function(_, held)
        endCustomization(session, held)
    end, function(menu, focused)
        followCustomizeFocus(session, menu, focused)
    end)
    if not ok then
        Util.Warn("The customization menu could not open:", {
            { "Catalog", session.catalog.key },
            { "Item", tostring(item.id) },
            { "Reason", tostring(failure) },
        })
        session.customizing = nil
        return
    end

    local section = session.catalog.items[item.id].section
    runHandler(session, "onCustomize", item, section, { open = true })
end

--- Runs a frame of a customization: the camera follows the focused attachment, and
--- Zoom (shown as Zoom Out, or as Zoom on the pages where it zooms in) takes it
--- back to the whole weapon.
---@param session table The open book.
---@param phase string The view's phase.
local function runCustomizeFrame(session, phase)
    if phase ~= "shown" then
        BookInput.ShowPrompts(nil)
        return
    end

    local custom = session.customizing
    local weapon = Counter.GetViewedWeapon(session)
    if not weapon then return end

    local zoomHeld = Util.IsTrue(IsControlPressed(2, Util.GetHash(ZOOM_CONTROL)))
    local camera, canZoom, zoomsIn = WeaponCameras.Pick(weapon, custom.page, custom.component, zoomHeld)
    Counter.Aim(session, camera)
    BookInput.ShowPrompts({
        zoom = canZoom and {
            label = zoomsIn and Util.GetGameString("SHOP_ZOOM", "Zoom") or Util.GetGameString("SHOP_ZOOM_OUT", "Zoom Out"),
        } or nil,
    })
end

-- ===================================================================
-- Every Frame
-- ===================================================================

--- Splits a text into its lines at line breaks (`~n~` or a newline), leaving out
--- empty ones.
---@param text string The text to split.
---@return string[] lines The lines that are not empty.
local function splitLines(text)
    local lines = {}
    for line in (text:gsub("~n~", "\n") .. "\n"):gmatch("(.-)\n") do
        if line ~= "" then
            lines[#lines + 1] = line
        end
    end

    return lines
end

--- Gets the lines an item reads as: its `read` list, its description, the game's
--- Read lines for an itemDatabase item, else its catalog description.
---@param item table The item to read.
---@return string[] lines The lines of text.
---@return integer[]? keys The lines' game text keys, for the game's lines.
local function getReadLines(item)
    if type(item.read) == "table" then
        local lines = {}
        for _, line in ipairs(item.read) do
            lines[#lines + 1] = Util.GetTextString(line)
        end

        return lines
    end

    if item.description == nil then
        local info = Pages.GetGameInfo(item)
        if info and info.readLines and #info.readLines > 0 then
            return Util.Copy(info.readLines), info.readLineKeys
        end
    end

    return splitLines(Util.GetTextString(Pages.GetValue(item, "catalogDescription")))
end

--- Gets the rows Read shows for an item, numbered as the game numbers them: the
--- brand, the name and the price when there are some, then the text lines. Rows
--- left out stay empty, so each keeps its place, as in the game.
---@param item table The item to read.
---@return table rows The rows of a "catalog" page of native-translate.
local function getReadRows(item)
    local rows = { false, false, false }

    -- The brand and the name, with a divider under the name
    local brand = Util.GetTextString(Pages.GetValue(item, "brand"))
    if brand ~= "" then
        rows[1] = { text = brand, style = "subHeader" }
    end

    local label = Util.GetTextString(Pages.GetValue(item, "label"))
    if label ~= "" then
        rows[2] = { text = label, style = "header", divider = true }
    end

    -- The price, except on section header items, as in the game
    local info = Pages.GetGameInfo(item)
    local price = Pages.FormatPrice(Pages.GetValue(item, "price"))
    if price.text ~= "" and not (info and info.header and item.price == nil) then
        rows[3] = { text = price.text, style = "subHeader", divider = true }
    end

    -- The text lines, by the game's text key where it has one
    local lines, keys = getReadLines(item)
    for line = 1, READ_LINES do
        local key = keys and keys[line]
        if key and key ~= 0 then
            rows[line + 3] = { text = NativeTranslate.GetGameText(key) }
        elseif lines[line] ~= nil then
            rows[line + 3] = { text = lines[line] }
        else
            rows[line + 3] = false
        end
    end

    return rows
end

--- Opens the translation overlay (native-translate) for an item. The book's own
--- checks close it, so the overlay's are off.
---@param session table The open book.
---@param item table The item to read.
function Book.Read(session, item)
    if session.reading or NativeTranslate.IsOpen() then return end

    Util.PlaySound("READ")
    local reading = {}
    local ok, failure = NativeTranslate.Open({ layout = "catalog", rows = getReadRows(item) }, {
        interrupts = false,
        onClose = function(event)
            reading.ended = event
        end,
    })
    if not ok then
        Util.Warn("The translation overlay did not open. Not reading the item.", {
            { "Reason", tostring(failure) },
        })
        return
    end

    session.reading = reading
    BookInput.Reset()
end

--- Keeps the book quiet while the overlay is open. Back must stay enabled, since
--- the overlay closes on it.
---@param session table The open book.
---@return boolean reading Whether the overlay is still open.
local function runReadingFrame(session)
    local reading = session.reading
    if not reading then return false end

    -- End the reading once the overlay has closed
    if reading.ended then
        if reading.ended.shown then
            Util.PlaySound("BACK")
        end

        session.reading = nil
        BookInput.Reset()
        return false
    end

    BookInput.ShowPrompts(nil)
    return true
end

--- Goes back on Back: to the index, or closes the book from the first spread.
---@param session table The open book.
local function goBack(session)
    if session.page - session.page % 2 == 0 then
        Book.Close(session, "player")
        return
    end

    local page, focus = getUpTarget(session)
    Book.Turn(session, page, focus)
end

--- Moves focus in a direction, or plays the error sound when it can't move.
---@param session table The open book.
---@param direction string "up", "down", "left" or "right".
local function moveFocusIn(session, direction)
    local catalog = session.catalog
    local focus
    if session.focus then
        focus = BookFocus.Move(catalog, session.focus, direction)
    else
        focus = BookFocus.GetFirst(catalog, session.page)
    end

    if focus then
        setFocus(session, focus)
        Util.PlaySound(MOVE_SOUNDS[direction])
    else
        Util.PlaySound("NAV_ERROR")
    end
end

--- Turns to the section of the index row in focus when the player selects it.
---@param session table The open book.
---@param action table The action: { kind, focus }.
local function selectIndexRow(session, action)
    if action.kind ~= "select" then return end

    local focus = session.focus
    local section = Pages.GetIndexRows(session.catalog, focus.page)[focus.slot]
    if section then
        Util.PlaySound("SELECT")
        Book.Turn(session, section.firstPage)
    end
end

--- Acts on the focused item as its prompts say, for Select, Buy or View.
---@param session table The open book.
---@param action table The action: { kind, focus }.
---@param item table The focused item.
local function actOnItem(session, action, item)
    local section = session.catalog.items[item.id].section
    local state = getPromptState(session)
    local weapon = getWeapon(session, item, section)
    if action.kind == "select" and state.select and state.select.enabled ~= false then
        Util.PlaySound("SELECT")
        if item.customize ~= nil and weapon and session.state == "viewing" then
            customize(session, item)
        elseif item.customize ~= nil and weapon then
            Book.ViewWeapon(session, item, { weapon = weapon }, AFTER_CUSTOMIZE)
        elseif item.opens ~= nil or item.customize ~= nil then
            Book.OpenMenu(session, item, item.opens or item.customize)
        else
            runHandler(session, "onSelect", item, section, nil, true)
        end
    elseif action.kind == "buy" and state.buy and state.buy.enabled ~= false then
        Util.PlaySound("SELECT")
        if weapon and session.state == "base" then
            Book.ViewWeapon(session, item, { weapon = weapon }, AFTER_BUY)
        else
            runHandler(session, "onBuy", item, section, nil, true)
        end
    elseif action.kind == "view" and state.view and session.state == "base" and weapon then
        Book.ViewWeapon(session, item, { weapon = weapon })
    elseif action.kind == "view" and state.view then
        Panel.hidden = not Panel.hidden
        Util.PlaySound(Panel.hidden and "INFO_HIDE" or "INFO")
        runHandler(session, "onView", item, section, { shown = not Panel.hidden })
    elseif action.kind == "select" and not state.busy and isRefused(state) then
        Util.PlaySound(getRefusalSound(item))
    end
end

--- Handles Select, Buy or View: an index row turns to its section, an item acts as
--- its prompts say.
---@param session table The open book.
---@param action table The action: { kind, focus }.
local function pressSelectBuyView(session, action)
    if action.focus then
        setFocus(session, action.focus)
    end

    local focus = session.focus
    local page = focus and session.catalog.pages[focus.page]
    if not page then return end

    if page.kind == "index" then
        selectIndexRow(session, action)
        return
    end

    local item = BookFocus.GetItem(session.catalog, focus)
    if item then
        actOnItem(session, action, item)
    end
end

--- Handles Read: shows the focused item's text when its prompt allows it.
---@param session table The open book.
local function pressRead(session)
    local item = BookFocus.GetItem(session.catalog, session.focus)
    local state = getPromptState(session)
    if item and state.read and state.read.enabled ~= false then
        Book.Read(session, item)
    end
end

--- Handles one input action in the base state.
---@param session table The open book.
---@param action table The action BookInput.RunFrame returned.
local function handleAction(session, action)
    local left = session.page - session.page % 2

    -- Happens when the player turns a page
    if action.kind == "turn" then
        local target = left + 2 * action.step
        if target >= 0 and target < session.catalog.pages.n then
            Book.Turn(session, target)
        end

    -- Happens when the player jumps to the next or previous section
    elseif action.kind == "jump" then
        local target = getSectionJump(session, action.step)
        if target then
            Book.Turn(session, target)
        end

    -- Happens when the player presses Back
    elseif action.kind == "back" then
        goBack(session)

    -- Happens when the player holds Back
    elseif action.kind == "close" then
        Book.Close(session, "player")

    -- Happens when the player moves focus in a direction
    elseif action.kind == "move" then
        moveFocusIn(session, action.direction)

    -- Happens when the player points at a slot
    elseif action.kind == "focus" then
        setFocus(session, action.focus)

    -- Happens when the player presses Select, Buy or View
    elseif action.kind == "select" or action.kind == "buy" or action.kind == "view" then
        pressSelectBuyView(session, action)

    -- Happens when the player presses Read
    elseif action.kind == "read" then
        pressRead(session)
    end
end

--- Finishes a turn once its anim has passed the safezone, mirroring the spread
--- into the other sheet. The counter then waits for its scene to rest, as a
--- playlist set during another cuts it short.
---@param session table The open book.
---@param ped integer The player's ped.
local function runTurnFrame(session, ped)
    local catalog = session.catalog
    local turn = session.turn
    BookInput.BlockTurns()
    BookInput.ShowPrompts(nil)

    if not turn.mirrored then
        -- Shift the target spread onto its sheet once the anim allows it
        if not turn.shifted and Anims.HasReachedPrevious() then
            Sheets.Shift(catalog, turn.target, Anims.IsTopTurn(turn.anim), turn.focus)
            turn.shifted = true
        end

        if not turn.shifted then return end
        if not Anims.HasPassedSafezone() and Anims.IsPlaying(ped) then return end

        -- Mirror the spread into the other sheet and drop the pages turned away
        local left = session.page - session.page % 2
        turn.before = BookFocus.GetItem(catalog, session.focus)
        session.page = turn.target
        session.focus = BookFocus.IsValid(catalog, turn.focus, turn.target) and turn.focus or BookFocus.GetFirst(catalog, turn.target)
        Sheets.Shift(catalog, turn.target, not Anims.IsTopTurn(turn.anim), session.focus)
        Sheets.Prune(catalog, { left, left + 1 })
        writeSpread(session)
        writeCatalog(session)
        turn.mirrored = true
    end

    -- Wait for the counter's scene to come to rest
    if session.mode == "counter" and Anims.IsPlaying(ped) then return end

    session.turn = nil
    session.state = "base"
    Anims.Stop()

    -- Blur the item on the turned-away spread, and mark an unseen one as seen
    local before = turn.before
    local item = BookFocus.GetItem(catalog, session.focus)
    if before and before ~= item and catalog.items[before.id] then
        if before.new == "unseen" then
            session.seen[before.id] = true
        end

        runHandler(session, "onBlur", before, catalog.items[before.id].section)
    end

    -- Run onTurn, then onFocus on the new spread's item
    local section = Pages.GetSection(catalog, session.page)
    runHandler(session, "onTurn", nil, section, { page = session.page })
    if item and item ~= before then
        runHandler(session, "onFocus", item, catalog.items[item.id].section)
    end
end

--- Shows the prompts and reads the player's input for one frame.
---@param session table The open book.
---@param viewing boolean Whether an item lies on the counter, in the weapon view.
---@return table? action The action BookInput.RunFrame returned.
local function readInput(session, viewing)
    local catalog = session.catalog
    local state = getPromptState(session)
    BookInput.ShowPrompts(state)
    return BookInput.RunFrame(catalog, {
        viewing = viewing,
        page = session.page,
        focus = session.focus,
        hasSelect = state.select ~= nil,
        hasBuy = state.buy ~= nil,
        refused = isRefused(state),
        busy = state.busy,
        dimmed = function(focus)
            local item = BookFocus.GetItem(catalog, focus)
            return item ~= nil and not isEnabled(item)
        end,
    })
end

--- Goes back to reading once the item lies on the book again.
---@param session table The open book.
local function leaveView(session)
    if session.customizing then
        Shop.Close()
    end

    session.state = "base"
    session.viewing = nil
    Anims.rest = nil
    BookInput.Reset()
    BookInput.ShowPrompts(nil)
end

--- Opens the item's customization menu, or runs its Buy, when that is what lifted
--- it.
---@param session table The open book.
---@return boolean opened Whether the customization menu opened.
local function runAfterView(session)
    local after = session.viewing.after
    if not after then return false end

    session.viewing.after = nil
    local item = BookFocus.GetItem(session.catalog, session.focus)
    if item and after == AFTER_CUSTOMIZE then
        customize(session, item)
        return true
    elseif item and after == AFTER_BUY then
        runHandler(session, "onBuy", item, session.catalog.items[item.id].section, nil, true)
    end

    return false
end

--- Handles one input action in the weapon view.
---@param session table The open book.
---@param action table The action BookInput.RunFrame returned.
local function handleViewAction(session, action)
    if action.kind == "back" then
        Util.PlaySound("BACK")
        Counter.LeaveView(session)
    elseif action.kind == "close" then
        Book.Close(session, "player")
    elseif action.kind == "item" then
        swapWeapon(session, action.step)
    else
        handleAction(session, action)
    end
end

--- Runs a frame of the weapon view: the player can act on the weapon once it is
--- lifted; once it lies on the book again, the book takes input again.
---@param session table The open book.
local function runViewFrame(session)
    local phase = Counter.RunViewFrame(session)
    if phase == "left" then
        leaveView(session)
        return
    end

    if session.customizing then
        runCustomizeFrame(session, phase)
        return
    end

    -- Take no input until the item is lifted, or once the book is closing
    if phase ~= "shown" or session.closeReason then
        BookInput.BlockTurns()
        BookInput.ShowPrompts(nil)
        return
    end

    if runReadingFrame(session) or runAfterView(session) then return end

    -- Show the prompts and handle the player's input
    local action = readInput(session, true)
    if action then
        handleViewAction(session, action)
    end
end

--- Takes the use of an extra prompt: runs `onPrompt` (the item's, else its
--- section's, else the catalog's) with `e.prompt`, making the book busy, as Select
--- does. Nothing happens while the book is busy.
---@param session table The open book.
---@param name string The extra prompt's name.
local function pressExtra(session, name)
    if Busy.IsBusy() then return end

    local item, section = getFocused(session, true)
    for _, extra in ipairs(Extras.shown) do
        if extra.name == name and extra.enabled then
            runHandler(session, "onPrompt", item, section, { prompt = name }, true)
            return
        end
    end
end

--- Gets why the handheld book's item interaction ended unasked. The game puts the
--- book away itself when the player is hurt, burnt or knocked over, often before
--- the damage event arrives.
---@param session table The open book.
---@param ped integer The player's ped.
---@return string reason "damage", another interrupt's reason, or "player".
local function getPutAwayReason(session, ped)
    -- Check the player's state now rather than after the check interval
    session.watch.checkedAt = nil
    local interrupt = Interrupts.Check(session.watch)
    if interrupt == "damage" then return interrupt end

    local damage = session.watch.enabled.damage
    local onFire = type(_G.IsEntityOnFire) == "function" and Util.IsTrue(_G.IsEntityOnFire(ped))
    if (damage == true or damage == "close") and onFire then return "damage" end

    return interrupt or "player"
end

--- Sets the book's control context and shows the pointer, as the game does every
--- frame from opening until closing (also under the shop menu while a weapon is
--- customized). A menu opened over the book (Book.OpenMenu) gets neither: the
--- book's contexts take Select and Back from it.
---@param session table The open book.
---@param ped integer The player's ped.
---@param handheld boolean Whether it is the handheld book.
local function setControls(session, ped, handheld)
    if not session.menu then
        SetControlContext(4, `SHOPCATALOGUE`)
        if session.state ~= "closing" and session.state ~= "viewing" then
            SetMouseCursorThisFrame()
        end

        -- Only the handheld book also sets the handheld's context (shop_handheld)
        if handheld then
            SetControlContext(4, CONTROL_CONTEXT)
        end
    end

    DisableControlAction(0, SATCHEL, false)
    DisableCinematicModeThisFrame()
    if handheld then
        SetPedBlackboardBool(ped, "MP_CATALOGUE_BLOCK_PAGE_PREV", true, 1)
        SetPedBlackboardBool(ped, "MP_CATALOGUE_BLOCK_PAGE_NEXT", true, 1)
    end
end

--- Checks whether the extra prompts show: while the book is read, or while an
--- item lies on the counter and is shown.
---@param session table The open book.
---@return boolean
local function areExtrasShown(session)
    if session.reading or session.customizing or session.menu or session.closeReason or BookInput.closing then
        return false
    end

    if session.state == "base" then return true end

    local viewed = session.counter and session.counter.viewing
    return session.state == "viewing" and viewed ~= nil and viewed.phase == "shown"
end

--- Checks whether the item panel shows the focused item: while the book is read,
--- turning or viewing, unless an overlay or menu covers it.
---@param session table The open book.
---@return boolean
local function isPanelShown(session)
    if session.reading or session.customizing or session.menu then return false end

    return session.state == "base" or session.state == "turning" or session.state == "viewing"
end

--- Checks whether the ped bumped into something, where the game has the native.
---@param ped integer The player's ped.
---@return boolean
local function hasCollided(ped)
    if type(_G.HasEntityCollidedWithAnything) ~= "function" then return false end

    return Util.IsTrue(_G.HasEntityCollidedWithAnything(ped))
end

--- Follows the handheld book's anim events and finds its prop once it exists.
---@param session table The open book.
---@param ped integer The player's ped.
local function followHandheld(session, ped)
    Anims.Poll(ped)
    if session.entity == nil or not Util.IsTrue(DoesEntityExist(session.entity)) then
        local entity = GetItemInteractionEntityFromPed(ped, 0)
        if entity and entity ~= 0 then
            session.entity = entity
            writeCatalog(session)
        end
    end

    if Anims.Consume("resetVelocity") and session.entity then
        ResetObjectVelocity(session.entity)
    end
end

--- Shows the extra prompts while the book is read, as its own prompts are, and
--- runs their presses.
---@param session table The open book.
local function runExtrasFrame(session)
    local extrasShown = areExtrasShown(session)
    if extrasShown then
        Extras.Show(getExtraPrompts(session))
    end

    Extras.RunFrame(extrasShown, function(name)
        pressExtra(session, name)
    end)
end

--- Finishes the book when the item interaction ends, or the counter's scene or
--- book is gone; an end nothing asked for tells the player why, as an interrupt
--- does.
---@param session table The open book.
---@param ped integer The player's ped.
---@param handheld boolean Whether the book is the handheld one.
---@return boolean finished Whether the book was finished.
local function finishWhenGone(session, ped, handheld)
    if handheld and session.state ~= "opening" and not Util.IsTrue(IsPedRunningInspectionTask(ped)) then
        local reason = session.closeReason
        if not reason then
            reason = getPutAwayReason(session, ped)
            if reason ~= "player" and reason ~= "fade" then
                Interrupts.ShowReason(reason)
            end
        end

        Book.Finish(session, reason)
        return true
    end

    if not handheld and not Counter.IsAlive(session) then
        Book.Finish(session, "error")
        return true
    end

    return false
end

--- Closes the book when the player is hurt or interrupted, telling them why once,
--- and at once on a black screen, since nobody sees it close.
---@param session table The open book.
---@return boolean finished Whether the book was finished at once.
local function closeOnInterrupt(session)
    local interrupt = session.state ~= "closing" and Interrupts.Check(session.watch)
    if interrupt == "fade" then
        Util.Trace("The screen went black. Closing the book.")
        Book.Finish(session, "fade")
        return true
    end

    if interrupt then
        if not session.closeReason then
            Interrupts.ShowReason(interrupt)
        end

        Book.Close(session, interrupt)
    end

    return false
end

--- Closes the handheld book when the player bumps into something while reading,
--- as the game does.
---@param session table The open book.
---@param ped integer The player's ped.
local function closeOnCollision(session, ped)
    if session.mode == "handheld" and session.state == "base" and session.watch.enabled.damage and hasCollided(ped) then
        Util.Trace("The player collided with something. Closing the book.")
        Book.Close(session, "damage")
    end
end

--- Draws the stamps and shows the focused item in the item panel while the book
--- is read, but not while Read's overlay covers it.
---@param session table The open book.
local function drawFrame(session)
    local catalog = session.catalog
    local flip = session.mode ~= "handheld" and Counter.ShouldFlipStamps(session)
    Stamps.Draw(Stamps.Collect(catalog, Sheets.layers, session.seen, flip))

    local panelItem = nil
    if isPanelShown(session) then
        panelItem = BookFocus.GetItem(catalog, session.focus)
    end

    Panel.RunFrame(panelItem)
end

--- Runs one frame while the open anim plays, and starts reading once it has
--- passed its safezone.
---@param session table The open book.
---@param ped integer The player's ped.
local function runOpeningFrame(session, ped)
    BookInput.BlockTurns()
    BookInput.ShowPrompts(nil)
    if not Anims.HasPassedSafezone() and Anims.IsPlaying(ped) then return end

    Anims.Stop()
    session.state = "base"
    session.opened = true
    writeSpread(session)
    runHandler(session, "onOpen")
    local item = BookFocus.GetItem(session.catalog, session.focus)
    if item then
        runHandler(session, "onFocus", item, session.catalog.items[item.id].section)
    end
end

--- Runs one frame while the player reads the book: the close, relayout and turn
--- that were asked for, then the prompts and the player's input.
---@param session table The open book.
local function runBaseFrame(session)
    local catalog = session.catalog
    if session.closeReason then
        Book.Close(session, session.closeReason)
        return
    end

    if session.relayout then
        Book.Relayout(catalog)
    end

    if session.pendingTurn then
        local pending = session.pendingTurn
        session.pendingTurn = nil
        Book.Turn(session, pending.page, pending.focus)
        return
    end

    if runReadingFrame(session) then return end

    -- Take no input while a menu is open over the book, and leave the menu
    -- controls (Back, the tabs) to it: the handheld book's page turns are
    -- blocked by the blackboard, the counter's turn only on our input
    if session.menu then
        BookInput.ShowPrompts(nil)
        return
    end

    local action = readInput(session, false)
    if action then
        handleAction(session, action)
    end
end

--- Runs one frame while the close anim plays, and finishes the book once the anim
--- is done or has taken too long.
---@param session table The open book.
---@param ped integer The player's ped.
---@param handheld boolean Whether the book is the handheld one.
local function runClosingFrame(session, ped, handheld)
    BookInput.BlockTurns()
    if not session.released and (Anims.HasPassedSafezone() or not Anims.IsPlaying(ped)) then
        session.released = true
        Sheets.Clear(session.catalog)

        -- Let the counter go once the close anim passes its safezone, as the game does
        if not handheld then
            Book.Finish(session, session.closeReason or "player")
            return
        end
    end

    -- Stop waiting for the item interaction to end with the close anim after a while
    if GetGameTimer() - Anims.startedAt > CLOSE_TIMEOUT_MS then
        if handheld then
            ClearPedSecondaryTask(ped)
        end

        Book.Finish(session, session.closeReason or "player")
    end
end

--- Runs one frame of the open book.
---@param session table The open book.
local function runFrame(session)
    local ped = PlayerPedId()
    local handheld = session.mode == "handheld"
    if session.turn then
        session.turn.frames = session.turn.frames + 1
    end

    -- Follow the anim and the controls, and keep the counter and the spread current
    if handheld then
        followHandheld(session, ped)
    end

    setControls(session, ped, handheld)
    if not handheld then
        Counter.RunFrame(session, session.state == "base" and not session.reading and not session.menu)
    end

    if Bind.HasDictLoaded() or Pages.HasCatalogTimedOut() then
        writeSpread(session)
    end

    runExtrasFrame(session)

    -- Close for an end nothing asked for, an interrupt or a collision
    if finishWhenGone(session, ped, handheld) or closeOnInterrupt(session) then return end

    closeOnCollision(session, ped)
    drawFrame(session)

    -- Run the state's frame
    local state = session.state
    if state == "opening" then
        runOpeningFrame(session, ped)
    elseif state == "turning" then
        runTurnFrame(session, ped)
    elseif state == "base" then
        runBaseFrame(session)
    elseif state == "viewing" then
        runViewFrame(session)
    elseif state == "closing" then
        runClosingFrame(session, ped, handheld)
    end
end

--- Checks that the player can open a book now, unless the catalog item opened it,
--- telling them why not for a handheld book. The player carries the handheld book
--- itself, so carrying never counts.
---@param mode string "handheld" or "counter".
---@param options table The open's options.
---@return table? interrupts The checks that are on.
---@return string? reason "disabled" or "blocked".
local function checkMayOpen(mode, options)
    local interrupts = Interrupts.GetEnabled(options.interrupts)
    interrupts.carrying = false
    local reason = Interrupts.IsDisabled() and "disabled" or not options.fromItem and Interrupts.GetReason(PlayerPedId(), interrupts)
    if not reason then return interrupts, nil end

    Util.Trace(("The book cannot open (%s)."):format(reason))
    if mode == "handheld" and not options.quiet then
        Interrupts.ShowReason(reason)
    end

    return nil, reason == "disabled" and "disabled" or "blocked"
end

--- Lays the pages out and waits for the first spread's textures, taking the
--- catalog again, since it may have been defined again while loading.
---@param session table The book being opened.
---@return integer page The page the book opens at.
---@return table? focus The focus it opens with.
local function layOutSpread(session)
    local catalog = session.catalog
    catalog.pages = Pages.LayOut(catalog)
    catalog.indexBuilt = nil
    local page, focus = getStart(catalog, session.options)
    session.page = page
    session.focus = focus
    requestSpread(catalog, page)
    Util.WaitFor(function()
        return next(Bind.dicts.pending) == nil
    end, SPREAD_TIMEOUT_MS)

    return page, focus
end

--- Plays the open anim: the counter's, or the handheld book's item interaction
--- unless the catalog item already started it.
---@param session table The book being opened.
---@param ped integer The player's ped.
---@param name string The anim: "open" or "openToSection".
local function playOpenAnim(session, ped, name)
    if session.counter then
        Counter.PrepareReading(session)
        Anims.Play(ped, name)
        return
    end

    if not session.options.fromItem then
        StartTaskItemInteraction(ped, TASK, Anims.list[name].state, 1, 0, -1.0)
    end

    Anims.Play(ped, name, true)
end

--- Runs the open book every frame until it closes, closing it when a frame fails.
---@param session table The open book.
local function runFrames(session)
    while Book.session == session do
        local ok, failure = pcall(runFrame, session)
        if not ok then
            Util.Error("A frame of the open book failed. Closing the book:", {
                { "Catalog", session.catalog.key },
                tostring(failure),
            })
            Book.Finish(session, "error")
            return
        end

        Wait(0)
    end
end

--- Opens a book that was started: loads its assets, lays the pages and the
--- counter's book, plays the open anim and runs the book. Runs in its own thread.
---@param session table The book being opened.
local function runSession(session)
    if not loadAssets(session) then
        Book.Finish(session, "error")
        return
    end

    local page, focus = layOutSpread(session)
    if Book.session ~= session then return end

    -- Lay the counter's book on the counter
    local catalog = session.catalog
    local ped = PlayerPedId()
    if session.counter then
        session.entity = Counter.Place(session, ped)
        if not session.entity then
            Util.Warn("The counter's book could not be laid. Closing the book.")
            Book.Finish(session, "error")
            return
        end
    end

    -- Put the spread on both sheets
    Sheets.Shift(catalog, page, true, focus)
    Sheets.Shift(catalog, page, false, focus)
    writeCatalog(session)

    -- Set the player up, then play the open anim
    setUpPlayer(session, ped)
    playOpenAnim(session, ped, page < 2 and "open" or "openToSection")
    session.state = "opening"
    Util.Trace(("Opening catalog '%s' at page %d."):format(catalog.key, page))

    runFrames(session)
end

--- Opens a catalog's book.
---@param key string The catalog's full key.
---@param options table? mode, section, item, page, context, at, shopkeeper,
--- quiet (no notice on failure) and interrupts (checks on/off, or false).
---@return boolean ok Whether the book started opening.
---@return string? reason "no such catalog", "busy", "disabled", "blocked", "bad
--- mode" or "no book".
function Book.Open(key, options)
    options = options or {}

    -- Exit if the catalog does not exist, or something else is open
    local catalog = Book.catalogs[key]
    if not catalog then return false, "no such catalog" end

    local mode = options.mode or "handheld"
    if mode ~= "handheld" and mode ~= "counter" then return false, "bad mode" end

    if Book.session or Util.IsShopShown() then
        if mode == "handheld" and not options.quiet then
            Interrupts.ShowReason("notReady")
        end

        return false, "busy"
    end

    -- Check shops are on and the player can open a book now
    local interrupts, reason = checkMayOpen(mode, options)
    if not interrupts then return false, reason end

    -- Find the counter to open at
    local counter = nil
    if mode == "counter" then
        local place, failure = Counter.Resolve(options)
        if not place then return false, failure end
        counter = { place = place }
    end

    -- Start the session
    Panel.failed = false
    Stamps.model = mode == "counter" and Counter.MODEL or HANDHELD_MODEL
    local session = {
        catalog = catalog,
        context = options.context,
        mode = mode,
        options = options,
        counter = counter,
        state = "loading",
        page = 1,
        watch = Interrupts.Watch(interrupts),
        -- The ids of "unseen" items the player focused and left
        seen = {},
    }
    Book.session = session
    ItemDatabase.DumpCatalog(catalog)

    CreateThread(function()
        runSession(session)
    end)

    return true
end

--- Turns the open book to a section id, an item id or a page number.
---@param key string The catalog's full key.
---@param target any A section id, an item id or a page number.
function Book.TurnTo(key, target)
    local session = Book.session
    if not session or session.catalog.key ~= key or not session.catalog.pages then return end

    -- Find the page, and the focus for an item
    local catalog = session.catalog
    local page, focus
    if type(target) == "number" then
        page = math.floor(target)
    elseif catalog.sectionsById[target] and catalog.sectionsById[target].firstPage then
        page = catalog.sectionsById[target].firstPage
    else
        focus = BookFocus.GetItemFocus(catalog, target)
        page = focus and focus.page
    end

    if not page then
        Util.Warn(("There is nothing to turn to at '%s'. Ignoring it."):format(tostring(target)), {
            { "Catalog", key },
        })
        return
    end

    -- Turn now when the book is at rest, else once it is
    if session.state == "base" then
        Book.Turn(session, page, focus)
    else
        session.pendingTurn = { page = page, focus = focus }
    end
end

-- Close the book on the spot when the core stops
AddEventHandler("onResourceStop", function(name)
    if name == Util.RESOURCE and Book.session then
        Book.Finish(Book.session, "stop")
    end
end)

-- Close the book when any resource turns the suite's UIs off
Interrupts.OnDisable = function()
    local session = Book.session
    if session then
        Book.Finish(session, "disabled")
    end

    return session ~= nil
end
