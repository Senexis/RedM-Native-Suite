-- Writes what the satchel shows to the game's satchel UI: the Satchel datastore
-- (the selected item's panel, the prompts, the tab title and counters) and the
-- three lists the satchel's flow streams in with a fixed size (the tabs, the grid
-- and an open folder's list), which are filled by child index and then given their
-- size

local Util <const> = NativeLib.Util
local Databinding <const> = NativeLib.Natives.Databinding
local Text <const> = NativeLib.Text
local Bind <const> = NativeLib.Bind
local Format <const> = NativeLib.Format
local View <const> = NativeSatchel.View

---@class Render
---@field lists table The streamed lists' handles: categories, menu and list; 0
--- until streamed.
local Render = {
    lists = { categories = 0, menu = 0, list = 0 },
}

-- The field entries added to each row so far, by the row's handle, so a row's
-- fields are added once and written in place after
local rowEntries = {}
NativeSatchel.Render = Render

-- The datastore's paths
local ROOT <const> = "Satchel"
local SELECTED <const> = "Satchel.Selected"
local EFFECTS <const> = "Satchel.Selected.effects"
local SELECTION <const> = "Satchel.SelectedItems"

-- The streamed lists, by key, and the most rows the flow makes room for in each
local LISTS <const> = {
    { key = "categories", path = "satchel_category_items" },
    { key = "menu", path = "satchel_menu_items" },
    { key = "list", path = "satchel_list_items" },
}
local MAX_ROWS <const> = { categories = 11, menu = 448, list = 130 }

-- The grid rows the flow builds in one frame
local ROWS_PER_FRAME <const> = 112

-- How many frames a row's container may take to stream in before it is left out
local ROW_WAIT_FRAMES <const> = 100

-- The effects the panel shows, and the duration categories by number
local EFFECT_NAMES <const> = {
    "health",
    "stamina",
    "deadeye",
    "healthCore",
    "staminaCore",
    "deadeyeCore",
    "healthHorse",
    "staminaHorse",
    "healthCoreHorse",
    "staminaCoreHorse",
}
local DURATIONS <const> = {
    `EFFECT_DURATION_CATEGORY_1`,
    `EFFECT_DURATION_CATEGORY_2`,
    `EFFECT_DURATION_CATEGORY_3`,
    `EFFECT_DURATION_CATEGORY_4`,
}

-- The color a row is drawn in when its item has no color of its own
local WHITE <const> = `COLOR_PURE_WHITE`

-- The writers of the datastore's containers, by the container's handle. Each field
-- is added once and written in place after, as the game's satchel script does:
-- adding a field such as CategoryCount a second time throws
local writers = {}

--- Sets a field under the datastore.
---@param path string
---@param kind string
---@param value any
local function set(path, kind, value)
    local parent, leaf = path:match("^(.*)%.([^.]+)$")
    local handle = Bind.GetContainer(parent)
    local writer = writers[handle]
    if not writer then
        writer = Bind.CreateRowWriter(handle, {})
        writers[handle] = writer
    end

    writer:Set(leaf, kind, value)
end

--- Writes a text to a label field, or 0 for none.
---@param path string
---@param text any
local function setLabel(path, text)
    set(path, "label", Bind.GetLabel(text))
end

--- Adds the datastore with every field the satchel's UI reads, empty.
function Render.Init()
    writers = {}
    set(ROOT .. ".FolderEmpty", "bool", true)
    Render.Prompts(nil)
    Render.Panel(nil)
    set(SELECTED .. ".Category", "label", 0)
    set(SELECTED .. ".DefaultCategoryIndex", "int", 0)
    set(SELECTED .. ".CategoryIndex", "int", 0)
    set(SELECTED .. ".CategoryCount", "int", 0)
    set(SELECTED .. ".IndexDescription", "raw", "")
    set(SELECTED .. ".Folder", "label", 0)
    Render.ForgetLists()
    rowEntries = {}
end

--- Removes the datastore, as the satchel closes.
function Render.Clear()
    Bind.Remove(ROOT)
    Render.ForgetLists()
    rowEntries = {}
    writers = {}
end

--- Forgets the streamed lists, so they are looked for again. Their rows keep the
--- fields they were given, which are written in place again when the same rows come
--- back; closing forgets those too.
function Render.ForgetLists()
    Render.lists = { categories = 0, menu = 0, list = 0 }
end

--- Creates a writer for a row of a streamed list.
---@param row integer The row's container.
---@return table writer
local function createRowWriter(row)
    local entries = rowEntries[row]
    if not entries then
        entries = {}
        rowEntries[row] = entries
    end

    return Bind.CreateRowWriter(row, entries)
end

--- Looks for the lists the flow streams in once the app has loaded.
---@return boolean streamed Whether all three are there.
function Render.Stream()
    local streamed = true
    for _, list in ipairs(LISTS) do
        local handle = Render.lists[list.key]
        if not Bind.IsValid(handle) then
            handle = Databinding.GetDataContainerFromPath(list.path)
            Render.lists[list.key] = Bind.IsValid(handle) and handle or 0
            streamed = streamed and Render.lists[list.key] ~= 0
        end
    end

    return streamed
end

--- Gets the container of a list's row, waiting a few frames for it to stream in.
---@param list integer The list's handle.
---@param index integer The row's 0-based index.
---@return integer? row
local function getRow(list, index)
    for _ = 1, ROW_WAIT_FRAMES do
        local row = Databinding.GetDataContainerFromChildIndex(list, index)
        if Bind.IsValid(row) then return row end

        Wait(0)
    end

    Util.Warn("A row of the satchel didn't stream in. Leaving it out.", { { "Row", index } })
    return nil
end

--- Writes the rows of a list, then its size.
---@param key string The list: "categories", "menu" or "list".
---@param entries table[] What each row shows.
---@param fill fun(writer: table, entry: table): string Writes a row and returns
--- its template.
---@param perFrame integer? How many rows to write before waiting a frame.
---@return integer count How many rows were written.
local function writeList(key, entries, fill, perFrame)
    local list = Render.lists[key]
    if not Bind.IsValid(list) then return 0 end

    local max = MAX_ROWS[key]
    if #entries > max then
        Util.Warn(("The satchel has room for %d rows here. Leaving out the rest."):format(max), {
            { "List", key },
            { "Rows", #entries },
        })
    end

    Databinding.SetTemplatedUiItemListSize(list, 0)
    local count = 0
    for index = 1, math.min(#entries, max) do
        local row = getRow(list, index - 1)
        if not row then
            break
        end

        local ok, template = pcall(fill, createRowWriter(row), entries[index])
        if not ok then
            error(("Row %d of the %s list: %s"):format(index - 1, key, tostring(template)), 0)
        end

        Databinding.SetTemplatedUiItemHashAlias(list, index - 1, template)
        count = index
        if perFrame and index % perFrame == 0 and index < #entries then
            Wait(0)
        end
    end

    Databinding.SetTemplatedUiItemListSize(list, count)
    return count
end

-- ===================================================================
-- Tabs
-- ===================================================================

--- Writes the tabs, with the current one marked.
---@param categories table[]
---@param current integer The current tab, 1-based.
function Render.Categories(categories, current)
    local rows = {}
    for index, category in ipairs(categories) do
        rows[index] = { icon = category.icon or "satchel_nav_all", current = index == current }
    end

    local count = writeList("categories", rows, function(writer, row)
        writer:WriteHash("IconTexture", row.icon)
        writer:WriteBool("CurrentCategory", row.current)
        return "category_item"
    end)

    Render.SetCategoryIndex(current)
    set(SELECTED .. ".CategoryCount", "int", count)
end

--- Writes the current tab's index (0-based in the datastore), as the tab strip
--- reads it.
---@param current integer The current tab, 1-based.
function Render.SetCategoryIndex(current)
    Bind.WriteInt(SELECTED .. ".CategoryIndex", current - 1)
    Bind.WriteInt(SELECTED .. ".DefaultCategoryIndex", current - 1)
end

--- Reads the tab the strip moved to.
---@return integer current 1-based.
function Render.GetCategoryIndex()
    return Bind.ReadInt(SELECTED .. ".CategoryIndex") + 1
end

--- Writes the tab's title.
---@param text any
function Render.SetTitle(text)
    setLabel(SELECTED .. ".Category", text)
end

--- Writes an open folder's title.
---@param text any
function Render.SetFolderTitle(text)
    setLabel(SELECTED .. ".Folder", text)
end

-- ===================================================================
-- Rows
-- ===================================================================

--- Gets an entry's uiItemID, which the UI hands back with its events.
---@param entry table
---@param inList boolean? Whether the row is in an open folder's list.
---@return string id
function Render.GetRowId(entry, inList)
    if entry.kind == "item" then return (inList and "list:" or "item:") .. entry.record.uid end
    if entry.kind == "folder" then return "folder:" .. entry.folder.id end
    return entry.kind .. ":" .. entry.slot
end

--- Gets the hash a row names its item by: its item database name, else its id.
---@param entry table
---@return integer hash
local function getRowHash(entry)
    local name = entry.kind == "item" and entry.item.itemDatabase
    if type(name) == "string" then return joaat(name) end
    if type(name) == "number" then return name end
    return joaat(Render.GetRowId(entry, false))
end

--- Gets the count a folder tile shows: its own count key (true for how many items
--- it holds), else 1, as the game's tiles show none.
---@param entry table
---@return integer count
local function getFolderCount(entry)
    local count = entry.folder.count
    if count == true then return entry.count end
    return math.tointeger(count) or 1
end

--- Writes a grid row: an item, a folder tile, or an empty or locked slot.
---@param writer table
---@param entry table
---@return string template
local function fillGridRow(writer, entry)
    local count = 1
    local image = nil
    local focusable = false
    local quality = 0
    local special = false
    local red = false
    local color = WHITE
    if entry.kind == "item" then
        local item = entry.item
        color = item.color or WHITE
        count = item.count
        image = View.GetItemImage(item)
        focusable = not item.disabled
        quality = math.floor(Util.Clamp(tonumber(item.quality) or 0, 0, 3))
        special = item.special == true
        red = item.maxCount == true
    elseif entry.kind == "folder" then
        count = getFolderCount(entry)
        image = entry.folder.image
        focusable = true
    elseif entry.kind == "locked" then
        image = entry.image
    end

    local dict, texture = Bind.ReadImage(image)
    writer:WriteHash("item", getRowHash(entry))
    writer:WriteRaw("uiItemID", Render.GetRowId(entry))
    writer:WriteRaw("uiItemType", entry.kind == "folder" and "folder_item" or "inventory_item")
    writer:WriteBool("focusable", focusable)
    writer:WriteHash("color", color)
    writer:WriteHash("ItemTXD", dict or "")
    writer:WriteHash("ItemTexture", texture or "")
    writer:WriteInt("quality", quality)
    writer:WriteBool("overpowered", special)
    writer:WriteInt("count", count)
    writer:WriteBool("maxCount", red)
    return entry.kind == "folder" and "folder_item" or "inventory_item"
end

--- Writes an open folder's row.
---@param writer table
---@param entry table
---@return string template
local function fillListRow(writer, entry)
    local item = entry.item
    writer:WriteHash("item", getRowHash(entry))
    writer:WriteRaw("uiItemID", Render.GetRowId(entry, true))
    writer:WriteRaw("uiItemType", "list_item")
    writer:WriteInt("count", item.count)
    writer:WriteBool("focusable", not item.disabled)
    writer:WriteHash("color", item.color or WHITE)
    writer:WriteBool("equipped", item.equipped == true)
    writer:WriteLabel("label", item.label or tostring(entry.record.id))
    writer:WriteRaw("label_as_string", "")
    writer:WriteBool("maxCount", item.maxCount == true)
    return "list_item"
end

--- Writes the grid. Waits a frame after every 112 rows, as the flow builds them.
---@param entries table[]
---@return integer count
function Render.Grid(entries)
    return writeList("menu", entries, fillGridRow, ROWS_PER_FRAME)
end

--- Writes an open folder's list, and whether it is empty (the folder page goes back
--- then).
---@param entries table[]
---@return integer count
function Render.List(entries)
    local count = writeList("list", entries, fillListRow)
    set(ROOT .. ".FolderEmpty", "bool", count == 0)
    return count
end

--- Rewrites one row in place, as when only its count changed.
---@param row integer The row's container.
---@param entry table
---@param inList boolean Whether the row is in an open folder's list.
function Render.Row(row, entry, inList)
    if not Bind.IsValid(row) then return end

    local writer = createRowWriter(row)
    if inList then
        fillListRow(writer, entry)
    else
        fillGridRow(writer, entry)
    end
end

-- ===================================================================
-- The selected item's panel
-- ===================================================================

--- Writes the effects, or clears them.
---@param effects table? health = level, or { level, duration }, and so on.
local function writeEffects(effects)
    effects = type(effects) == "table" and effects or {}
    for _, name in ipairs(EFFECT_NAMES) do
        local effect = effects[name]
        local level = effect
        local duration = nil
        if type(effect) == "table" then
            level = effect.level or effect.value
            duration = effect.duration
        end

        set(EFFECTS .. "." .. name, "int", math.floor(tonumber(level) or 0))
        set(EFFECTS .. "." .. name .. "DurationCategory", "hash", DURATIONS[tonumber(duration)] or 0)
    end
end

--- Writes the selected item's panel, or clears it.
---@param panel table? { name, description, valueLabel, value, totalValue,
--- selectionValue, selectionLabel, tip,
--- effects }.
function Render.Panel(panel)
    panel = panel or {}
    setLabel(SELECTED .. ".Name", panel.name)
    set(SELECTED .. ".NameAsString", "raw", "")
    setLabel(SELECTED .. ".Description", panel.description)
    set(SELECTED .. ".DescriptionAsString", "raw", "")
    setLabel(SELECTED .. ".PriceLabel", panel.value and (panel.valueLabel or Text.GetGameText("SHOP_VALUE")) or nil)
    set(SELECTED .. ".Price", "raw", panel.value or "")
    set(SELECTED .. ".Value", "raw", panel.totalValue or "")
    set(SELECTION .. ".Value", "raw", panel.selectionValue or "")
    set(SELECTION .. ".label", "raw", panel.selectionValue and (panel.selectionLabel or Text.GetGameString("SHOP_TOTAL_VALUE", "")) or "")
    set(SELECTED .. ".Tip", "raw", panel.tip or "")
    writeEffects(panel.effects)
end

--- Formats an item's value: dollars as the game writes money, or a text.
---@param value any
---@return string? text
function Render.FormatValue(value)
    if value == nil or value == false then return nil end
    if type(value) == "number" then return Format.Money(value) end
    return Text.ToString(value)
end

--- Writes the "3 of 40" counter, or clears it.
---@param text string?
function Render.SetIndex(text)
    set(SELECTED .. ".IndexDescription", "raw", text or "")
end

-- ===================================================================
-- Prompts
-- ===================================================================

--- Writes the prompts, or hides them all. The select and hold labels are always
--- written, as the UI raises no event for a prompt without one.
---@param prompts table? { use, hold = { label, enabled, visible }, drop, discard,
--- discardEnabled, discardVisible, send }; visible defaults to enabled.
function Render.Prompts(prompts)
    prompts = prompts or {}
    local use = prompts.use or {}
    local hold = prompts.hold or {}
    local discardOn = prompts.discard ~= nil
    if prompts.discardEnabled ~= nil then
        discardOn = prompts.discardEnabled
    end

    local discardShown = discardOn
    if prompts.discardVisible ~= nil then
        discardShown = prompts.discardVisible
    end

    -- A list row's select prompt also binds PromptSendLabel, so both hold its text
    set(ROOT .. ".PromptSelectLabel", "label", use.label or "SATCHEL_PROMPT_USE")
    set(ROOT .. ".PromptSendLabel", "label", use.label or "SATCHEL_PROMPT_USE")
    set(ROOT .. ".PromptSelectEnabled", "bool", use.enabled == true)
    set(ROOT .. ".PromptSelectVisible", "bool", use.visible == nil and use.enabled == true or use.visible == true)
    set(ROOT .. ".PromptHoldSelectLabel", "label", hold.label or "SATCHEL_PROMPT_BREAKDOWN")
    set(ROOT .. ".PromptHoldSelectEnabled", "bool", hold.enabled == true)
    set(ROOT .. ".PromptHoldSelectVisible", "bool", hold.visible == nil and hold.enabled == true or hold.visible == true)
    set(ROOT .. ".PromptDropVisibile", "bool", prompts.drop == true)
    set(ROOT .. ".PromptDiscardAllLabel", "raw", prompts.discard or "")
    set(ROOT .. ".PromptDiscardAllEnabled", "bool", discardOn == true)
    set(ROOT .. ".PromptDiscardAllVisible", "bool", discardShown == true)
    set(ROOT .. ".PromptSendAllVisible", "bool", prompts.send == true)
end

--- Reads a string field of a row the UI handed back with an event.
---@param datastore integer The row's container.
---@param name string The field's name.
---@return string? value
function Render.ReadRowString(datastore, name)
    if not Bind.IsValid(datastore) then return nil end
    return Databinding.ReadDataStringFromParent(datastore, name)
end
