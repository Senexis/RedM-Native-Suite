-- The paged list of the menu on screen. The UI asks for rows a window at a time
-- (PAGED_COLLECTION_REQUEST); indexes are the game's, 0-based in the visible list

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Databinding <const> = NativeLib.Natives.Databinding
local Scenes <const> = NativeShop.Scenes
local State <const> = NativeShop.State
local Search <const> = NativeShop.Search
local Filter <const> = NativeShop.Filter
local Sort <const> = NativeShop.Sort
local ListStates <const> = NativeShop.ListStates
local Styles <const> = NativeShop.Styles

---@class List
---@field menu table? The menu shown.
---@field entries table<integer, table> The visible items of a list that is not
--- lazy, by 0-based index.
---@field top table[] The core's rows above a lazy list's items: Search, Filter,
--- Sort or Empty.
---@field count integer How many rows the list has.
---@field collection integer The id of the UI's collection; -1 before the UI makes
--- one.
---@field rows table<integer, string> The container path of each row in the current
--- window, by 0-based index.
---@field lazy table<integer, table|false> The items the menu's item handler built
--- for the rows in the window, by 0-based index; false when one could not be built.
---@field fresh table<integer, true> The rows built since the last request, by
--- 0-based index.
---@field window table? The last request, { start, range }.
---@field templates table<integer, string> The template of each row in the window,
--- by 0-based index.
---@field awaiting integer? The game time the collection was made or reset with
--- rows, until the UI asks for them.
---@field stalls integer How many times in a row the UI has not asked for rows in
--- time.
---@field requests integer How many row requests were answered since the shop
--- opened.
---@field requestedAt integer? The game time of the last row request.
local List = {
    menu = nil,
    entries = {},
    count = 0,
    collection = -1,
    rows = {},
    top = {},
    lazy = {},
    fresh = {},
    window = nil,
    templates = {},
    awaiting = nil,
    stalls = 0,
    requests = 0,
    requestedAt = nil,
}
NativeShop.List = List

local ENTRIES <const> = "GenericShop.ItemListEntries"

-- How long the UI may take to ask for rows after the collection is made or reset
local REQUEST_TIMEOUT_MS <const> = 3000

-- How many times the collection is reset again when the UI does not ask for rows
local STALL_RETRIES <const> = 2

--- Recomputes the visible list of a menu and clears the lazy cache and the row
--- window. A lazy menu's size is its count; a menu on a scene without a list has
--- none.
---@param menu table? The menu to show; nil for none.
function List.Prepare(menu)
    if menu ~= List.menu then
        List.awaiting = nil
        List.stalls = 0
    end

    List.menu = menu
    List.entries = {}
    List.top = {}
    List.lazy = {}
    List.fresh = {}
    List.rows = {}
    List.templates = {}

    if not menu or not Scenes.Get(menu.values.scene).list then
        List.count = 0
        return
    end

    -- A lazy list's items come after the search's, the filter's and the sort's rows
    if menu.lazy then
        local count = State.GetLazyCount(menu)
        List.top = Search.GetLazyRows(menu, count)
        List.count = #List.top + count
        return
    end

    -- Take the visible items on the current tab, none while the builder waits, then
    -- let the search and the filter leave some out and the sort order them
    local visible = {}
    local tab = State.GetCurrentTabEntry(menu)
    for _, item in ipairs(menu.items) do
        if not menu.loading and item.values.visible ~= false and State.IsOnTab(menu, item, tab) then
            visible[#visible + 1] = item
        end
    end

    -- Count the results: the matches while searched or filtered, else every row, the
    -- Search row too, but never the pinned rows
    local top = 0
    local narrowed = false
    local found
    if Search.GetOptions(menu) or Filter.IsShown(menu) or Sort.IsShown(menu) then
        visible, found, top, narrowed = Search.Apply(menu, visible)
    end

    local pinned, first = List.Pin(visible, top)
    top = top + first
    local results = narrowed and found or #visible - pinned

    -- Put Loading or Empty right under the search's rows and the rows pinned on top
    local stateRow = ListStates.GetRow(menu, results)
    if stateRow then
        table.insert(visible, top + 1, stateRow)
    end

    -- Number them from 0
    for index, item in ipairs(visible) do
        List.entries[index - 1] = item
    end

    List.count = #visible
    List.CheckHeights(menu)
end

--- Moves the pinned rows of a list first or last, after the core's rows on top,
--- keeping their order and the order of the rows between them.
---@param rows table[] The rows, moved in place.
---@param top integer How many rows on top are the core's, which stay first.
---@return integer pinned How many rows are pinned.
---@return integer first How many of them went first.
function List.Pin(rows, top)
    local first = {}
    local middle = {}
    local last = {}
    for index = top + 1, #rows do
        local item = rows[index]
        local pin = item.values.pin
        if pin == "top" then
            first[#first + 1] = item
        elseif pin == "bottom" then
            last[#last + 1] = item
        else
            middle[#middle + 1] = item
        end
    end

    if #first + #last == 0 then return 0, 0 end

    table.move(first, 1, #first, top + 1, rows)
    table.move(middle, 1, #middle, top + #first + 1, rows)
    table.move(last, 1, #last, top + #first + #middle + 1, rows)
    return #first + #last, #first
end

--- Checks whether an item is one of the core's own rows: Search, Filter, Sort,
--- Loading or Empty.
---@param item table? The item.
---@return boolean
function List.IsCoreRow(item)
    return item ~= nil and item.coreRow ~= nil
end

--- Warns when a list mixes short and tall rows, which makes the UI jump to the top.
---@param menu table The menu the items are on.
---@param items table? The items to check; the visible list by default.
function List.CheckHeights(menu, items)
    local short, tall
    for _, item in pairs(items or List.entries) do
        local height = Styles.Get(State.GetStyle(menu, item)).height
        if height == "short" then
            short = item.id
        elseif height == "tall" then
            tall = item.id
        end
    end

    if short ~= nil and tall ~= nil then
        local details = Util.GetWhere(menu.key)
        details[#details + 1] = { "Short Row", tostring(short) }
        details[#details + 1] = { "Tall Row", tostring(tall) }
        Util.Warn("The list mixes short rows and tall rows. It jumps to the top when the height changes.", details)
    end
end

--- Gets the item at a 0-based index, building lazy items on demand.
---@param index integer? A 0-based index.
---@return table? item Nil when out of range, or when a lazy item could not be
--- built.
function List.GetEntry(index)
    local menu = List.menu
    if not menu or index == nil or index < 0 or index >= List.count then return nil end
    if not menu.lazy then return List.entries[index] end
    if index < #List.top then return List.top[index + 1] end

    local item = List.lazy[index]
    if item == nil then
        item = NativeShop.Bridge.BuildLazyItem(menu, index - #List.top + 1) or false
        List.lazy[index] = item
        List.fresh[index] = true
    end

    return item or nil
end

--- Gets the 0-based index of an item id, or of a 1-based position.
---@param ref any An item id or a 1-based position (on a lazy list, of its items).
---@return integer? index Nil when the list has no such item or position.
function List.GetIndex(ref)
    if ref == nil then return nil end

    local menu = List.menu
    if menu and not menu.lazy then
        for index = 0, List.count - 1 do
            if List.entries[index].id == ref then return index end
        end
    end

    -- On a lazy list a number is an item's, under the Search, Filter and Sort rows
    if type(ref) == "number" then
        local index = math.floor(ref) - 1 + (menu and menu.lazy and #List.top or 0)
        if ref >= 1 and index < List.count then return index end
    end

    if menu and menu.lazy and type(ref) == "string" then
        for index, item in ipairs(List.top) do
            if item.id == ref then return index - 1 end
        end

        for index, item in pairs(List.lazy) do
            if item and item.id == ref then return index end
        end
    end

    return nil
end

--- Gets the 0-based index of the first item that is not disabled. 0 when none is,
--- and on lazy lists, whose items are not built yet.
---@return integer
function List.GetFirstAvailable()
    local menu = List.menu
    if not menu or menu.lazy then return 0 end

    for index = 0, List.count - 1 do
        if not State.IsDisabled(menu, List.entries[index]) then return index end
    end

    return 0
end

--- Gets the id a focus is remembered by, as List.GetIndex takes it back. On a lazy
--- list that is a core row's id or the item's 1-based number under the core rows.
---@param index integer? A 0-based index.
---@return any?
function List.GetFocusRef(index)
    local menu = List.menu
    if not menu or index == nil then return nil end
    if menu.lazy then
        local top = List.top[index + 1]
        if top then return top.id end

        return index - #List.top + 1
    end

    local item = List.entries[index]
    return item and item.id
end

-- ===================================================================
-- The Collection
-- ===================================================================

--- Takes the collection the UI made (or reset): sizes it and points it at the
--- focus.
---@param id integer The collection id.
---@param focus integer? A 0-based index, clamped to the list.
function List.TakeCollection(id, focus)
    local exists = Databinding.HasVirtualCollection(id)
    Util.Trace("The UI made or reset its collection:", {
        { "Collection", Util.ToHex(id) },
        { "Exists", tostring(exists) },
        { "Rows", List.count },
        { "Focus", focus },
        { "Menu", List.menu and List.menu.key or "none" },
    })

    List.collection = id
    List.window = nil
    focus = Util.Clamp(focus or 0, 0, math.max(List.count - 1, 0))
    if exists then
        Databinding.SetVirtualCollectionSize(id, List.count)
        Databinding.SetVirtualCollectionInterestIndex(id, focus)
        List.Await()
        return
    end

    Bind.ForceSet("GenericShop.ItemListEntryIndex", "int", focus)
end

--- Starts waiting for the UI to ask for rows, when the list has any.
function List.Await()
    List.awaiting = List.count > 0 and GetGameTimer() or nil
end

--- Resets the collection again when the UI has not asked for rows in time, which
--- leaves the list blank or frozen. Gives up after STALL_RETRIES tries.
---@param transitioning boolean Whether the UI app is in a transition, which pauses
--- the wait.
function List.CheckStalled(transitioning)
    if not List.awaiting then return end

    local now = GetGameTimer()
    if transitioning then
        List.awaiting = now
        return
    end

    if now - List.awaiting < REQUEST_TIMEOUT_MS then return end

    List.awaiting = nil
    List.stalls = List.stalls + 1
    local retrying = List.stalls <= STALL_RETRIES
    local details = Util.GetWhere(List.menu and List.menu.key)
    details[#details + 1] = { "Collection", Util.ToHex(List.collection) }
    details[#details + 1] = {
        "Exists",
        tostring(Databinding.HasVirtualCollection(List.collection)),
    }
    details[#details + 1] = { "Rows", List.count }
    details[#details + 1] = { "Try", ("%d of %d"):format(List.stalls, STALL_RETRIES) }
    Util.Error(("The UI did not ask for the list's rows within %d ms. %s"):format(REQUEST_TIMEOUT_MS, retrying and "Resetting the list again." or "Giving up."), details)
    if retrying then
        List.Reset()
    end
end

--- Moves the UI's focus: the collection's interest index once it exists, else the
--- list entry index. Never write both, or a refresh moves focus to another row.
---@param index integer A 0-based index.
function List.Focus(index)
    if Databinding.HasVirtualCollection(List.collection) then
        Databinding.SetVirtualCollectionInterestIndex(List.collection, index)
        return
    end

    Bind.ForceSet("GenericShop.ItemListEntryIndex", "int", index)
end

--- Throws the rows away; the UI answers with PAGED_COLLECTION_RESET and asks for
--- them again.
function List.Reset()
    List.lazy = {}
    List.fresh = {}
    if Databinding.HasVirtualCollection(List.collection) then
        Databinding.ResetVirtualCollection(List.collection)
        List.Await()
    end
end

-- The values of a row with no item, never written to
local NO_VALUES <const> = {}

--- Gets the container path and name of a row.
---@param rowIndex integer The row's 0-based index.
---@return string path
---@return string name
local function getRowPath(rowIndex)
    local name = "row_" .. rowIndex
    return ENTRIES .. "." .. name, name
end

--- Writes an item's row into its container.
---@param item table The item.
---@param path string The row's container path.
---@param fresh integer? The container's handle, when it was just made.
---@return table style The row's style.
local function writeRow(item, path, fresh)
    local style = Styles.Get(State.GetStyle(List.menu, item))
    Styles.Write(style, path, State.GetRowValues(List.menu, item), fresh)
    return style
end

--- Writes one row of the window the UI asked for and adds it to the collection.
---@param entries integer The entries container.
---@param rowIndex integer The row's 0-based index.
---@param exists boolean Whether the list's collection exists.
---@return table? item The row's item; nil for an empty row.
local function addWindowRow(entries, rowIndex, exists)
    local item = List.GetEntry(rowIndex)
    local path, name = getRowPath(rowIndex)
    local entry = Bind.AddContainer(entries, path, name)
    Databinding.AddDataInt(entry, "ItemIndex", rowIndex + 1)
    local template = "GSUI_TEXT_LIST_ITEM"
    if item then
        template = writeRow(item, path, entry).template
    else
        Styles.Write(Styles.Get("text"), path, NO_VALUES, entry)
    end

    if exists then
        Databinding.AddVirtualCollectionItem(List.collection, rowIndex, template, entry)
    end

    List.rows[rowIndex] = path
    List.templates[rowIndex] = template
    return item
end

--- Checks the heights of the lazy rows just built, and drops the builds of rows
--- that left the window, so a long list keeps only the rows in view.
---@param built table[] The items of the rows just built.
local function keepLazyWindow(built)
    List.CheckHeights(List.menu, built)
    for index in pairs(List.lazy) do
        if not List.rows[index] then
            List.lazy[index] = nil
        end
    end

    for index in pairs(List.fresh) do
        List.fresh[index] = nil
    end
end

--- Writes the rows the UI asked for: range + 1 rows from start, wrapping.
---@param start integer A 0-based index.
---@param range integer One less than the number of rows.
function List.WriteRows(start, range)
    List.awaiting = nil
    List.stalls = 0
    List.requests = List.requests + 1
    List.requestedAt = GetGameTimer()
    local exists = Databinding.HasVirtualCollection(List.collection)
    if Util.IsTracing() then
        Util.Trace("The UI asked for rows:", {
            { "Start", start },
            { "Range", range },
            { "Rows", List.count },
            {
                "Collection",
                ("%s (exists: %s)"):format(Util.ToHex(List.collection), tostring(exists)),
            },
        })
    end

    local total = List.count
    if total <= 0 or not List.menu then return end

    if not exists then
        local details = Util.GetWhere(List.menu.key)
        details[#details + 1] = { "Collection", Util.ToHex(List.collection) }
        Util.Warn("The UI asked for rows, but the list's collection does not exist. The rows are written but not shown.", details)
    end

    -- Start the entries container again, as the game's shop does on every request
    Bind.Remove(ENTRIES)
    local entries = Bind.GetContainer(ENTRIES)
    local previousRows = List.rows
    List.rows = {}

    -- Write each row and add it to the collection
    List.window = { start = start, range = range }
    local rowIndex = start % total
    local rowCount = math.min(range, total - 1) + 1
    local built = {}
    for _ = 1, rowCount do
        -- Build lazy rows again each time they come into view: rows that were in the last
        -- window or were built since it keep their build
        if List.menu.lazy and not previousRows[rowIndex] and not List.fresh[rowIndex] then
            List.lazy[rowIndex] = nil
        end

        local item = addWindowRow(entries, rowIndex, exists)
        if item then
            built[#built + 1] = item
        end

        rowIndex = (rowIndex + 1) % total
    end

    if List.menu.lazy then
        keepLazyWindow(built)
    end
end

--- Updates the list after it changed shape while shown, after List.Prepare(menu).
--- Rewrites the window's rows in place when the size, focus and templates are
--- unchanged, else resets the collection.
---@param focus integer The 0-based index to focus.
---@param oldTemplates table<integer, string>? The window's templates before, by
--- 0-based index.
---@param oldCount integer? The list's size before.
---@param oldFocus integer? The 0-based index focused before.
function List.Update(focus, oldTemplates, oldCount, oldFocus)
    local id = List.collection
    if List.count ~= oldCount or focus ~= oldFocus or not oldTemplates or not Databinding.HasVirtualCollection(id) or not List.window or List.count == 0 then
        List.Reset()
        return
    end

    -- The UI keeps a row's template, so a changed template needs a reset
    local total = List.count
    local rowIndex = List.window.start % total
    local rowCount = math.min(List.window.range, total - 1) + 1
    local window = {}
    for position = 1, rowCount do
        if List.menu.lazy then
            List.lazy[rowIndex] = nil
        end

        local item = List.GetEntry(rowIndex)
        local style = item and Styles.Get(State.GetStyle(List.menu, item)) or Styles.Get("text")
        if oldTemplates[rowIndex] ~= style.template then
            List.Reset()
            return
        end

        window[position] = { index = rowIndex, item = item, style = style }
        rowIndex = (rowIndex + 1) % total
    end

    -- Rewrite each row in the window in its container
    List.rows = {}
    for _, row in ipairs(window) do
        local path = getRowPath(row.index)
        Bind.GetContainer(path)
        Bind.Set(path .. ".ItemIndex", "int", row.index + 1)
        Styles.Write(row.style, path, row.item and State.GetRowValues(List.menu, row.item) or {})
        List.rows[row.index] = path
        List.templates[row.index] = row.style.template
    end

    -- Don't set the interest index here: while the UI scrolls, it desyncs the UI's
    -- focus from the collection's rows
end

--- Rewrites an item's row if it is in the window on screen.
---@param item table The item.
---@return boolean shown Whether the row was in the window.
function List.UpdateRow(item)
    for rowIndex, path in pairs(List.rows) do
        if List.GetEntry(rowIndex) == item then
            -- The UI keeps a row's template, so a changed template needs a reset
            if Styles.Get(State.GetStyle(List.menu, item)).template ~= List.templates[rowIndex] then
                List.Reset()
                return true
            end

            writeRow(item, path)
            return true
        end
    end

    return false
end
