-- Opening and closing the game's satchel app, and what happens while it is open:
-- one loop each frame reads its UI events (a new tab, an item focused, a prompt
-- used), fills the lists once the flow has streamed them in, redraws what changed,
-- keeps the controls the game's satchel blocks from acting, notices when the
-- player closed it, and closes it on the suite's interrupts. While it is shut, a
-- watch opens it on the satchel key

local Util <const> = NativeLib.Util
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Databinding <const> = NativeLib.Natives.Databinding
local Text <const> = NativeLib.Text
local Translations <const> = NativeLib.Translations
local Bind <const> = NativeLib.Bind
local App <const> = NativeLib.App
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local Watches <const> = NativeLib.Watches
local AppSession <const> = NativeLib.AppSession
local Prompts <const> = NativeLib.Prompts
local Extras <const> = NativeLib.ExtraPrompts
local Render <const> = NativeSatchel.Render
local View <const> = NativeSatchel.View
local Config <const> = NativeSatchel.Config
local Store <const> = NativeSatchel.Store
local Fill <const> = NativeSatchel.Fill

---@class Satchel
---@field session table? The open satchel; nil while it is shut.
---@field opening boolean Whether an open is loading the texts and pictures.
local Satchel = {
    session = nil,
    opening = false,
}
NativeSatchel.Satchel = Satchel

-- How long the open prompt gets before its progress is read
local PROMPT_SETTLE_MS <const> = 100

-- The UI app, and the channel its events come on
local APP <const> = "satchel"
local CHANNEL <const> = `SATCHEL_MENU`

-- The folder page's link back to the grid, which the flow takes while
-- Satchel.FolderEmpty is set (satchel_menu_flow: check_folder_empty_flag)
local FOLDER_EMPTY_LINK <const> = `check_folder_empty_flag`

-- The UI events, and the prompt each ITEM_SELECTED carries
local ITEM_FOCUSED <const> = Util.GetHash("ITEM_FOCUSED")
local ITEM_UNFOCUSED <const> = Util.GetHash("ITEM_UNFOCUSED")
local ITEM_SELECTED <const> = Util.GetHash("ITEM_SELECTED")
local TAB_PAGE_INCREMENT <const> = Util.GetHash("TAB_PAGE_INCREMENT")
local TAB_PAGE_DECREMENT <const> = Util.GetHash("TAB_PAGE_DECREMENT")
local FOLDER_ITEM <const> = Util.GetHash("FOLDER_ITEM")
local ACTIONS <const> = {
    [Util.GetHash("USABLE_ITEM")] = "use",
    [Util.GetHash("BREAKABLE_ITEM")] = "hold",
    [Util.GetHash("DROP_ITEM")] = "drop",
    [Util.GetHash("DISCARD_ALL")] = "discard",
    [Util.GetHash("SEND_ALL")] = "send",
}

-- The game's texts for the use and hold kinds
local USE_LABELS <const> = {
    use = "SATCHEL_PROMPT_USE",
    eat = "SATCHEL_PROMPT_EAT",
    drink = "SATCHEL_PROMPT_DRINK",
    read = "READ",
    equip = "SATCHEL_PROMPT_EQUIP",
}
local HOLD_LABELS <const> = {
    breakdown = "SATCHEL_PROMPT_BREAKDOWN",
    cook = "SATCHEL_PROMPT_COOK",
}

-- The extra prompt slots, as script prompts on the two keys the Satchel and
-- SatchelFolder control contexts leave free: neither lists them, so they reach
-- through the on-foot, mounted and vehicle contexts under them, which do
local EXTRA_SLOTS <const> = {
    { name = "extra1", control = "INPUT_GAME_MENU_TAB_LEFT_SECONDARY" },
    { name = "extra2", control = "INPUT_GAME_MENU_TAB_RIGHT_SECONDARY" },
}

-- In an open folder's list the game never draws a prompt on extra2's control
-- (X / RT), while extra1's draws: extra2 takes extra1's control there when
-- extra1 is free
local LIST_FREE_CONTROL <const> = EXTRA_SLOTS[1].control

-- The sound an extra prompt's press plays, the one the satchel's list items play
-- when selected (Widgets/satchel/list_item)
local PRESS_SOUND <const> = "AFFIRM_ACCEPT"
local SOUNDSET <const> = "HUD_SATCHEL_SOUNDSET"

-- The game's text blocks and texture dictionaries the satchel reads
local TEXT_BLOCKS <const> = { "satch", "shop" }
local DICTS <const> = { "satchel_textures", "inventory_items", "inventory_items_mp" }

-- How long opening waits for the texts and pictures
local LOAD_WAIT_MS <const> = 3000

-- The inventories an open shows when it doesn't say which
local DEFAULT_INVENTORIES <const> = { "player" }

-- The counter shows once a grid has more rows than fit (16), or a folder more than
-- 8
local GRID_FITS <const> = 16
local LIST_FITS <const> = 8

-- How many frames an extra prompt that should show may stay undrawn before debug
-- mode warns
local UNDRAWN_WARN_FRAMES <const> = 30

-- The controls the game's satchel keeps from acting while it is open
local BLOCKED_CONTROLS <const> = {
    `INPUT_NEXT_CAMERA`,
    `INPUT_HORSE_SPRINT`,
    `INPUT_JUMP`,
    `INPUT_SPRINT`,
    `INPUT_ENTER`,
    `INPUT_MELEE_ATTACK`,
    `INPUT_PHONE`,
    `INPUT_RADIAL_MENU_SLOT_NAV_NEXT`,
    `INPUT_RADIAL_MENU_SLOT_NAV_PREV`,
    `INPUT_COVER`,
    `INPUT_OPEN_WHEEL_MENU`,
}

-- The open key's hold prompt attributes: 10 takes a key already held, 17 shows
-- it in any prompt group
local OPEN_PROMPT_ATTRIBUTES <const> = { 2, 4, 9, 10, 17 }

-- The satchel title the game had before an open changed it
local gameTitle = nil

--- Makes an item reference for an event: the resource whose item it is and its id.
---@param record SatchelRecord
---@return table item { resource, id }
local function itemRef(record)
    return { record.resource, record.id }
end

--- Gets the open's current tab.
---@param session table
---@return table? category
local function getCategory(session)
    return session.categories[session.current]
end

-- ===================================================================
-- The selected item's panel and prompts
-- ===================================================================

--- Gets the footer tip of an item: its own, or how many the player has of how many.
---@param item table
---@return string tip
local function getTip(item)
    if item.tip then return Text.ToString(item.tip) end
    if item.count <= 0 then return "" end

    local max = tonumber(item.max)
    if not max then
        return Text.FillNumbered(Text.GetGameString("SATCHEL_TIP_INFINITE", "~1~"), item.count)
    end
    if max == 1 then return Text.GetGameString("SATCHEL_TIP_UNIQUE", "") end
    if item.count < max then
        return Text.FillNumbered(Text.GetGameString("SATCHEL_TIP_CAPACITY", "~1~/~2~"), item.count, max)
    end
    return Text.FillNumbered(Text.GetGameString("SATCHEL_TIP_CAPACITY_FULL", "~1~/~2~"), item.count, max)
end

--- Gets the footer tip of a folder tile: its own, or how many items it holds.
---@param entry table The folder's entry.
---@return string tip
local function getFolderTip(entry)
    if entry.folder.tip then return Text.ToString(entry.folder.tip) end
    if (entry.count or 0) <= 0 then return "" end
    return Text.FillNumbered(Text.GetGameString("SATCHEL_TIP_INFINITE", "~1~"), entry.count)
end

--- Checks whether the value panel shows in this open by default: in shop mode, as
--- the game's shops show prices. An item's valueVisible wins.
---@param session table
---@return boolean
local function showsValue(session)
    return session.mode == "shop"
end

--- Gets the label and kind of a use or hold prompt.
---@param value any The item's use or hold key.
---@param labels table The game's text of each kind.
---@return any label The text key, or nil for none.
---@return string? kind The kind, or "custom" for a text of the item's own.
local function getPromptLabel(value, labels)
    if value == nil or value == false then return nil, nil end
    if type(value) == "string" and labels[value] then return labels[value], value end
    return Bind.GetLabel(value), "custom"
end

--- Gets an item with the prompt keys the open gives its inventory. The item's own
--- keys win, and the open's win over the item database's.
---@param session table
---@param entry table The item's entry.
---@return table item
local function getPromptItem(session, entry)
    local keys = session.prompts[entry.record.inventory]
    if not keys then return entry.item end

    local item = {}
    for key, value in pairs(entry.item) do
        item[key] = value
    end

    local own = entry.record.definition
    for key, value in pairs(keys) do
        if own[key] == nil then
            item[key] = value
        end
    end

    return item
end

--- Gets the prompts an item shows.
---@param item table As getPromptItem gives it.
---@return table prompts As Render.Prompts takes them.
local function getItemPrompts(item)
    local useLabel = getPromptLabel(item.use, USE_LABELS)
    local holdLabel = getPromptLabel(item.hold, HOLD_LABELS)
    local useOn = useLabel ~= nil
    local holdOn = holdLabel ~= nil

    -- The game draws one of the two: an item with both shows the hold
    if useOn and holdOn then
        useOn = false
    end

    local discard = nil
    if item.discard then
        discard = item.discard == true and Text.GetGameString("SATCHEL_PROMPT_DISCARD_ALL", "") or Text.ToString(item.discard)
    end

    -- A state the item sets itself wins over the game's rules above
    if item.useEnabled ~= nil then
        useOn = item.useEnabled
    end

    if item.holdEnabled ~= nil then
        holdOn = item.holdEnabled
    end

    return {
        use = { label = useLabel, enabled = useOn, visible = item.useVisible },
        hold = { label = holdLabel, enabled = holdOn, visible = item.holdVisible },
        drop = item.drop == true,
        discard = discard,
        discardEnabled = item.discardEnabled,
        discardVisible = item.discardVisible,
        send = item.send == true,
    }
end

--- Starts or stops the game's preview of how a focused item changes the cores.
---@param session table
---@param item table? The focused item; nil stops it.
local function setPreview(session, item)
    if session.previewing then
        StopItemPreview()
        session.previewing = false
    end

    if not item or item.preview == false or session.mode == "shop" then return end

    local name = item.itemDatabase
    local hash = type(name) == "string" and joaat(name) or name
    if hash and Util.IsTrue(ItemdatabaseIsKeyValid(hash, 0)) then
        StartItemPreview(hash, 1)
        session.previewing = true
    end
end

--- Writes the "3 of 40" counter for the focused row.
---@param session table
---@param index integer The row's 0-based index.
---@param inList boolean Whether it is in an open folder's list.
local function writeIndex(session, index, inList)
    local focused = session.focused
    local item = focused and focused.entry.kind == "item" and focused.entry.item
    if item and item.indexText ~= nil then
        Render.SetIndex(Text.ToString(item.indexText))
        return
    end

    local total = inList and #session.listEntries or session.gridCount
    if total <= (inList and LIST_FITS or GRID_FITS) then
        Render.SetIndex(nil)
        return
    end

    Render.SetIndex(Text.FillNumbered(Text.GetGameString("ENTRY_COUNTER", "~1~/~2~"), index + 1, total))
end

--- Fits an item's extra prompts to an open folder's list, where extra2's control
--- never draws: extra2 moves to extra1's control when the item has no extra1, and
--- is left out with a debug warning when it has.
---@param extras table[] As getExtras makes them, in slot order.
---@param entry table The item's entry.
---@return table[] extras
local function fitListExtras(extras, entry)
    local last = extras[#extras]
    if not last or last.name ~= "extra2" then return extras end

    if #extras == 1 then
        last.control = LIST_FREE_CONTROL
        return extras
    end

    Util.DebugWarn(NativeLib.RESOURCE, "An item's extra2 doesn't show in an open folder's list: the game draws no prompt on X / RT there, and the item's extra1 has Z / LT.", {
        { "Resource", entry.record.resource },
        { "Item", tostring(entry.record.id) },
    }, "listExtra2:" .. entry.record.resource .. ":" .. tostring(entry.record.id))
    extras[#extras] = nil
    return extras
end

--- Reads one extra prompt of an item, or nil when the item gives none or hides it.
--- One shows while it works, unless its Visible key says otherwise.
---@param item table As getPromptItem gives it.
---@param slot table An EXTRA_SLOTS entry.
---@return table? extra With name, control, label, enabled and hold.
local function readExtra(item, slot)
    local label = item[slot.name]
    if label == nil or label == false then return nil end

    local enabled = item[slot.name .. "Enabled"] ~= false
    local visible = item[slot.name .. "Visible"]
    if visible == nil then
        visible = enabled
    end

    if not visible then return nil end

    return {
        name = slot.name,
        control = slot.control,
        label = Text.ToString(label),
        enabled = enabled,
        hold = item[slot.name .. "Hold"] == true,
    }
end

--- Gets the extra prompts an item shows, in slot order.
---@param item table As getPromptItem gives it.
---@return table[] extras Each with name, control, label, enabled and hold.
local function getExtras(item)
    local extras = {}
    for _, slot in ipairs(EXTRA_SLOTS) do
        local extra = readExtra(item, slot)
        if extra then
            extras[#extras + 1] = extra
        end
    end

    return extras
end

--- Gets the panel of an empty slot, or of a tab with nothing to focus: the tab's
--- title and description, as the game's satchel_ui_event_handler writes for a row
--- with no item. A tab with no item or folder shows its empty texts instead.
---@param session table
---@return table panel
local function getTabPanel(session)
    local category = getCategory(session)
    if not category then return {} end

    local first = session.gridEntries[1]
    if first and (first.kind == "item" or first.kind == "folder") then
        return { name = category.title, description = category.description }
    end

    return {
        name = category.empty.label or category.title,
        description = category.empty.description or category.description,
    }
end

--- Shows an item entry in the panel, with its prompts and preview.
---@param session table
---@param entry table
local function showItemEntry(session, entry)
    local item = entry.item
    local promptItem = getPromptItem(session, entry)
    local extras = getExtras(promptItem)
    if session.focused and session.focused.inList then
        extras = fitListExtras(extras, entry)
    end

    Extras.Show(extras)
    Render.Prompts(getItemPrompts(promptItem))
    local valueShown = item.valueVisible == nil and showsValue(session) or item.valueVisible == true
    Render.Panel({
        name = item.label or tostring(entry.record.id),
        description = item.description,
        value = valueShown and Render.FormatValue(item.value) or nil,
        valueLabel = item.valueLabel,
        totalValue = valueShown and Render.FormatValue(item.totalValue) or nil,
        selectionValue = valueShown and Render.FormatValue(item.selectionValue) or nil,
        selectionLabel = item.selectionLabel and Text.ToString(item.selectionLabel) or nil,
        tip = getTip(item),
        effects = item.effects,
    })
    setPreview(session, item)
end

--- Shows a folder entry in the panel, with its open prompt and extras.
---@param entry table
local function showFolderEntry(entry)
    Extras.Show(getExtras(entry.folder))
    Render.Prompts({
        use = { label = "SATCHEL_PROMPT_OPEN", enabled = entry.folder.openEnabled ~= false },
    })
    Render.Panel({
        name = entry.folder.label,
        description = entry.folder.description,
        tip = getFolderTip(entry),
    })
end

--- Shows a locked slot's texts in the panel.
---@param session table
local function showLockedEntry(session)
    local category = getCategory(session) or {}
    local locked = category.locked or {}
    Render.Panel({
        name = locked.label or category.title,
        description = locked.description or Translations.Translate("native-lib", "slots.locked", nil, Text.ToString),
    })
end

--- Shows an entry in the panel and its prompts.
---@param session table
---@param entry table
local function showEntry(session, entry)
    if entry.kind == "item" then
        showItemEntry(session, entry)
        return
    end

    -- Only an item has a preview
    setPreview(session, nil)
    if entry.kind == "folder" then
        showFolderEntry(entry)
        return
    end

    Extras.Show({})
    Render.Prompts(nil)
    if entry.kind == "locked" then
        showLockedEntry(session)
        return
    end

    Render.Panel(getTabPanel(session))
end

--- Clears the panel and the prompts, as nothing is focused.
---@param session table
local function clearFocus(session)
    session.focused = nil
    setPreview(session, nil)
    Render.Prompts(nil)
    Extras.Show({})
    Render.Panel(nil)
    Render.SetIndex(nil)
end

-- ===================================================================
-- Drawing
-- ===================================================================

--- Asks for the pictures of entries, and notes whether any is still loading.
---@param session table
---@param entries table[]
local function requestImages(session, entries)
    for _, entry in ipairs(entries) do
        local image = nil
        if entry.kind == "item" then
            image = View.GetItemImage(entry.item)
        elseif entry.kind == "folder" then
            image = entry.folder.image
        end

        local dict = Bind.ReadImage(image)
        if dict and not Bind.IsDictReady(dict) then
            session.waitingImages = true
        end
    end
end

--- Writes an open folder's list.
---@param session table
---@param folderId string?
local function drawList(session, folderId)
    local category = getCategory(session)
    session.listFolder = folderId
    session.listEntries = (category and folderId) and View.BuildFolder(category, folderId) or {}
    session.listIndex = {}
    for index, entry in ipairs(session.listEntries) do
        session.listIndex[entry.record.uid] = index
    end

    requestImages(session, session.listEntries)
    Render.List(session.listEntries)
end

--- Writes the current tab: its title, its grid, and the empty tab's texts (its
--- description unless empty sets them) when it has nothing.
---@param session table
local function drawTab(session)
    local category = getCategory(session)
    session.gridEntries = category and View.BuildTab(category) or {}
    session.gridById = {}
    session.gridIndex = {}
    for index, entry in ipairs(session.gridEntries) do
        session.gridById[Render.GetRowId(entry)] = entry
        if entry.kind == "item" then
            session.gridIndex[entry.record.uid] = index
        end
    end

    requestImages(session, session.gridEntries)
    Render.SetTitle(category and category.title)
    session.gridCount = Render.Grid(session.gridEntries)
    if session.gridCount == 0 and category then
        Render.Panel(getTabPanel(session))
    end
end

--- Takes the folder page back to the grid once its folder holds nothing, as the
--- flow does while Satchel.FolderEmpty is set, focusing the folder tile's place.
---@param session table
---@param focused table? The focus before the redraw.
---@return table? focused The focus to show again.
local function leaveEmptyFolder(session, focused)
    Util.Trace("The open folder is empty. Going back to the grid.", {
        { "Folder", tostring(session.listFolder) },
    })
    session.listFolder = nil
    session.listEntries = {}
    session.listIndex = {}
    App.RequestTransition(APP, FOLDER_EMPTY_LINK)
    if focused and not focused.inList then return focused end
    if session.gridCount == 0 then return nil end

    local index = math.min(session.folderTile or 0, session.gridCount - 1)
    return { index = index, inList = false }
end

--- Finds the place of a tab, the first tab when none has that id.
---@param categories table[]
---@param id string? The tab's id.
---@return integer index
local function findCategoryIndex(categories, id)
    local found = 1
    for index, category in ipairs(categories) do
        if category.id == id then
            found = index
        end
    end

    return found
end

--- Checks whether the tabs now are the tabs the satchel shows.
---@param session table
---@param categories table[] The tabs now.
---@return boolean
local function hasSameTabs(session, categories)
    if #categories ~= #session.categories then return false end

    for index, category in ipairs(categories) do
        if session.categories[index] ~= category then return false end
    end

    return true
end

--- Takes new tabs and has the lists streamed in again, keeping the current tab
--- when it is still there.
---@param session table
---@param categories table[] The tabs now.
local function restartForTabs(session, categories)
    local current = getCategory(session)
    session.categories = categories
    session.current = findCategoryIndex(categories, current and current.id)

    -- The flow may stream the lists in again for other tabs, and writing to a
    -- row of the old ones crashes the game: look for the lists again and fill
    -- them all once they are there
    Util.Trace("The satchel's tabs changed. Looking for its lists again.", {
        { "Tabs", #categories },
    })
    clearFocus(session)
    Render.ForgetLists()
    session.streamed = false
end

--- Shows the row now at a focused place again, as the UI keeps its focus there.
---@param session table
---@param focused table? The focus before the redraw.
local function restoreFocus(session, focused)
    if not focused then return end

    local entries = focused.inList and session.listEntries or session.gridEntries
    local entry = entries[focused.index + 1]
    if not entry then return end

    session.focused = {
        entry = entry,
        index = focused.index,
        inList = focused.inList,
        datastore = focused.datastore,
    }
    showEntry(session, entry)
    writeIndex(session, focused.index, focused.inList)
end

--- Writes everything again after what the satchel shows changed: the tabs when they
--- changed, the current tab and an open folder's list, and the focused row's panel.
---@param session table
local function redraw(session)
    local categories = View.GetCategories(session.inventories)
    if not hasSameTabs(session, categories) then
        restartForTabs(session, categories)
        return
    end

    -- Write the tab and an open folder's list again
    local focused = session.focused
    session.waitingImages = false
    clearFocus(session)
    drawTab(session)
    if session.listFolder then
        local hadItems = #session.listEntries > 0
        drawList(session, session.listFolder)
        if hadItems and #session.listEntries == 0 then
            focused = leaveEmptyFolder(session, focused)
        end
    end

    restoreFocus(session, focused)
end

--- Rewrites the row of an item whose count or look alone changed, and the panel
--- when it is focused.
---@param session table
---@param record SatchelRecord
local function redrawCount(session, record)
    local gridIndex = session.gridIndex[record.uid]
    local listIndex = session.listIndex and session.listIndex[record.uid]
    local item = Fill.Get(record)
    if gridIndex then
        session.gridEntries[gridIndex].item = item
    end

    if listIndex then
        session.listEntries[listIndex].item = item
    end

    if gridIndex then
        Render.Row(Databinding.GetDataContainerFromChildIndex(Render.lists.menu, gridIndex - 1), session.gridEntries[gridIndex], false)
    end

    if listIndex then
        Render.Row(Databinding.GetDataContainerFromChildIndex(Render.lists.list, listIndex - 1), session.listEntries[listIndex], true)
    end

    local focused = session.focused
    if focused and focused.entry.kind == "item" and focused.entry.record == record then
        showEntry(session, focused.entry)
    end
end

--- Takes a change to the store: a count or a key that doesn't move an item only
--- rewrites its row, anything else redraws.
---@param record SatchelRecord? The item whose row alone changed.
function Satchel.OnStoreChanged(record)
    local session = Satchel.session
    if not session then return end

    if record and not session.dirty then
        session.counts[#session.counts + 1] = record
    else
        session.dirty = true
    end
end

-- ===================================================================
-- UI events
-- ===================================================================

--- Finds the entry of a row the UI handed back.
---@param session table
---@param datastore integer The row's container.
---@return table? entry
---@return boolean inList Whether it is in an open folder's list.
local function findEntry(session, datastore)
    local id = Render.ReadRowString(datastore, "uiItemID")
    if not id then return nil, false end

    local uid = tonumber(id:match("^list:(%d+)$"))
    if uid then
        local index = session.listIndex[uid]
        return index and session.listEntries[index] or nil, true
    end

    return session.gridById[id], false
end

--- Tells a resource what happened to its item.
---@param name string The event's name.
---@param entry table The item's entry.
---@param details table? More fields.
local function emitItem(name, entry, details)
    local event = details or {}
    event.item = itemRef(entry.record)
    event.inventory = entry.record.inventory
    Consumers.Emit(entry.record.resource, name, event, true)
end

--- Tells the resource that gave a folder about a prompt used on its tile, or every
--- resource for one of the game's folders.
---@param session table
---@param name string The event's name.
---@param folder table
local function emitFolder(session, name, folder)
    Consumers.Emit(folder.resource ~= "game" and folder.resource or nil, name, {
        folder = folder.id,
        inventory = getCategory(session).inventory,
    })
end

--- Handles the player moving to another tab.
---@param session table
local function onTabChanged(session)
    local current = Util.Clamp(Render.GetCategoryIndex(), 1, math.max(#session.categories, 1))
    session.current = current
    Render.SetCategoryIndex(current)
    clearFocus(session)
    session.listFolder = nil
    session.listEntries = {}
    session.listIndex = {}
    Render.List({})
    drawTab(session)

    local category = getCategory(session)
    if category then
        Consumers.Emit(category.resource ~= "game" and category.resource or nil, "category", {
            category = category.id,
            inventory = category.inventory,
        })
    end
end

--- Handles a row the player moved to.
---@param session table
---@param event table The UI event.
local function onFocused(session, event)
    local entry, inList = findEntry(session, event.datastore)
    if not entry then
        clearFocus(session)
        return
    end

    session.focused = {
        entry = entry,
        index = event.intParam,
        inList = inList,
        datastore = event.datastore,
    }
    showEntry(session, entry)
    writeIndex(session, event.intParam, inList)

    if entry.kind == "folder" then
        -- Fill the folder's list now, so it shows the moment the player opens it
        if session.listFolder ~= entry.folder.id then
            drawList(session, entry.folder.id)
        end

        Consumers.Emit(nil, "focus", {
            folder = entry.folder.id,
            inventory = getCategory(session).inventory,
        })
    elseif entry.kind == "item" then
        emitItem("focus", entry)
    end
end

--- Checks whether an item's prompts include the one of an action.
---@param prompts table As getItemPrompts gives them.
---@param action string "use", "hold", "drop", "discard" or "send".
---@return boolean
local function isPromptShown(prompts, action)
    local shown = {
        use = prompts.use.enabled,
        hold = prompts.hold.enabled,
        drop = prompts.drop,
        discard = prompts.discard ~= nil,
        send = prompts.send,
    }
    return shown[action] and true or false
end

--- Handles a prompt the player used on a row.
---@param session table
---@param event table The UI event.
local function onSelected(session, event)
    local entry = findEntry(session, event.datastore)
    if not entry then return end

    if event.hash == FOLDER_ITEM then
        if entry.kind ~= "folder" then return end

        Render.SetFolderTitle(entry.folder.title or entry.folder.label)
        session.folderTile = event.intParam
        if session.listFolder ~= entry.folder.id then
            drawList(session, entry.folder.id)
        end

        Consumers.Emit(nil, "folder", {
            folder = entry.folder.id,
            inventory = getCategory(session).inventory,
        })
        return
    end

    local action = ACTIONS[event.hash]
    if not action or entry.kind ~= "item" then
        Util.Trace("The satchel sent a prompt it has no action for:", {
            { "Prompt", Util.ToHex(event.hash) },
        })
        return
    end

    -- Only a prompt the item shows does anything
    local item = getPromptItem(session, entry)
    if not isPromptShown(getItemPrompts(item), action) then return end

    local kind = nil
    if action == "use" then
        kind = select(2, getPromptLabel(item.use, USE_LABELS))
    elseif action == "hold" then
        kind = select(2, getPromptLabel(item.hold, HOLD_LABELS))
    end

    emitItem(action, entry, { count = entry.item.count, prompt = kind })
end

--- Handles one UI event.
---@param event table The UI event, as NativeLib.UiEvents gives it.
local function handleEvent(event)
    local session = Satchel.session
    if not session or not session.streamed then return end

    if event.event == TAB_PAGE_INCREMENT or event.event == TAB_PAGE_DECREMENT then
        onTabChanged(session)
    elseif event.event == ITEM_FOCUSED then
        onFocused(session, event)
    elseif event.event == ITEM_UNFOCUSED then
        clearFocus(session)
    elseif event.event == ITEM_SELECTED then
        onSelected(session, event)
    end
end

-- ===================================================================
-- The loop while it is open
-- ===================================================================

--- Undoes what an open changed in the game: the inspect HUD of shop mode, the
--- satchel's title and the lists' data.
---@param session table
local function restoreGame(session)
    if session.mode == "shop" then
        DisableHudContext(`HUD_CTX_INSPECT_ITEM`)
    end

    if gameTitle then
        AddTextEntry("SATCHEL_TITLE", gameTitle)
        gameTitle = nil
    end

    Render.Clear()
end

--- Ends the session after the app closed, and tells everyone.
---@param reason string Why it closed.
---@param interrupt string? Which interrupt closed it, for "interrupt".
local function finish(reason, interrupt)
    local session = Satchel.session
    if not session then return end

    setPreview(session, nil)
    Extras.Clear()
    restoreGame(session)
    Satchel.session = nil
    Interrupts.ShowReason(interrupt or reason, Config.notifyDurationMs)
    Consumers.Emit(nil, "close", { reason = reason })
    TriggerEvent(NativeSatchel.NAME .. ":closed", reason)
end

--- Keeps the controls the game's satchel blocks from acting this frame.
local function blockControls()
    UiPrompt.EnablePromptTypeThisFrame(0)
    for _, control in ipairs(BLOCKED_CONTROLS) do
        DisableControlAction(0, control, false)
    end
end

--- Fills the lists the first time, once the flow has streamed them in.
---@param session table
local function fillLists(session)
    if not Render.Stream() then return end

    session.streamed = true
    session.dirty = false
    session.counts = {}
    Render.Categories(session.categories, session.current)
    drawTab(session)
    if session.listFolder then
        drawList(session, session.listFolder)
    end
end

--- Rewrites the rows of the items whose count or look alone changed.
---@param session table
local function redrawCounts(session)
    local counts = session.counts
    session.counts = {}
    for _, record in ipairs(counts) do
        redrawCount(session, record)
    end
end

--- Fills the lists once the flow has streamed them in, then redraws what changed.
---@param session table
local function draw(session)
    if not session.streamed then
        fillLists(session)
    elseif session.dirty or (session.waitingImages and Bind.HasDictLoaded()) then
        session.dirty = false
        session.counts = {}
        redraw(session)
    elseif #session.counts > 0 then
        redrawCounts(session)
    end
end

--- Traces an extra prompt when whether it shows or is drawn changed.
---@param extra table
---@param visible boolean Whether the extra prompts should show this frame.
---@param drawn boolean Whether the game draws the prompt.
local function traceExtraChange(extra, visible, drawn)
    if extra.drawn == drawn and extra.shouldShow == visible then return end

    extra.drawn = drawn
    extra.shouldShow = visible
    extra.undrawnFrames = 0
    Util.Trace("An extra prompt of the satchel changed:", {
        { "Prompt", extra.name },
        { "Control", extra.control },
        { "Should show", tostring(visible) },
        { "Drawn", tostring(drawn) },
    })
end

--- Counts the frames an extra prompt stays undrawn while it should show, and warns
--- once in debug mode when that takes too long.
---@param extra table
local function warnUndrawnExtra(extra)
    extra.undrawnFrames = (extra.undrawnFrames or 0) + 1
    if extra.undrawnFrames ~= UNDRAWN_WARN_FRAMES then return end

    Util.DebugWarn(NativeLib.RESOURCE, "An extra prompt of the satchel should show, but the game doesn't draw it. The controls the game uses now may not reach its key.", {
        { "Prompt", extra.name },
        { "Control", extra.control },
    }, "undrawn:" .. extra.name .. ":" .. extra.control)
end

--- Traces whether the game draws each extra prompt when that changes, and warns
--- in debug mode about one that stays undrawn while it should show.
---@param visible boolean Whether the extra prompts should show this frame.
local function checkExtrasDrawn(visible)
    for _, extra in ipairs(Extras.shown) do
        local drawn = UiPrompt.IsActive(extra.prompt)
        traceExtraChange(extra, visible, drawn)
        if visible and not drawn then
            warnUndrawnExtra(extra)
        end
    end
end

--- Runs every frame while the satchel is open, after the app session's checks.
---@return string? reason Why it closes, when it does.
local function tick()
    local session = Satchel.session
    if Config.blockControls then
        blockControls()
    end

    -- A failed write leaves the satchel half drawn, which can crash the game
    -- later, so it closes
    local ok, failure = pcall(draw, session)
    if not ok then
        Util.Error("The satchel couldn't be drawn, so it closes:", { tostring(failure) })
        return "script"
    end

    -- The extra slots are type 0, the type the game's satchel lets show
    local focused = session.streamed and session.focused
    local kind = focused and focused.entry.kind
    local entry = (kind == "item" or kind == "folder") and focused.entry or nil
    if #Extras.shown > 0 then
        UiPrompt.EnablePromptTypeThisFrame(0)
    end

    -- The game plays no sound for a script prompt
    Extras.RunFrame(entry ~= nil, function(name)
        Prompts.PlaySound(PRESS_SOUND, SOUNDSET)
        if entry.kind == "folder" then
            emitFolder(session, name, entry.folder)
        else
            emitItem(name, entry, { count = entry.item.count })
        end
    end)
    checkExtrasDrawn(entry ~= nil)

    return nil
end

-- The satchel's app session: its UI events, the lists and the interrupts, every
-- frame while it is open
local appSession = AppSession.Create({
    name = "satchel",
    app = APP,
    channel = CHANNEL,
    onEvent = handleEvent,
    onFrame = tick,
    onFinish = finish,
})

--- Collects the dictionaries of the pictures the satchel reads: its own, and those
--- of the items and folders it shows.
---@param inventories table<string, boolean>
---@return table<string, boolean> dicts
local function collectDicts(inventories)
    local dicts = {}
    for _, dict in ipairs(DICTS) do
        dicts[dict] = true
    end

    for inventory in pairs(inventories) do
        for _, record in ipairs(Store.GetList(inventory)) do
            local dict = Bind.ReadImage(Fill.Get(record).image)
            if dict then
                dicts[dict] = true
            end
        end
    end

    for _, folder in pairs(Store.folders) do
        local dict = Bind.ReadImage(folder.image)
        if dict then
            dicts[dict] = true
        end
    end

    return dicts
end

--- Loads the game's texts and pictures the satchel reads, and the pictures of the
--- items it shows. Only a thread can wait.
---@param inventories table<string, boolean>
local function load(inventories)
    Text.RequestBlocks(TEXT_BLOCKS)
    local dicts = collectDicts(inventories)

    Util.WaitFor(function()
        return Text.AreBlocksLoaded(TEXT_BLOCKS)
    end, LOAD_WAIT_MS)

    local missing = Bind.WaitForDicts(dicts, LOAD_WAIT_MS)
    if #missing > 0 then
        Util.DebugWarn(NativeLib.RESOURCE, "Some pictures didn't load in time and may show blank at first:", {
            { "Dictionaries", table.concat(missing, ", ") },
        })
    end
end

--- Reads an open's inventories.
---@param inventories any The option: a list of names.
---@return table<string, boolean> set
---@return string[] list
local function readInventories(inventories)
    local list = {}
    local names = DEFAULT_INVENTORIES
    if type(inventories) == "table" then
        names = inventories
    end

    for _, inventory in ipairs(names) do
        if type(inventory) == "string" then
            list[#list + 1] = inventory
        end
    end

    local set = {}
    for _, inventory in ipairs(list) do
        set[inventory] = true
    end

    return set, list
end

--- Reads an open's prompts option, leaving out an inventory without a table of
--- keys.
---@param prompts any The option: inventory to item prompt keys.
---@return table<string, table> prompts The checked keys, by inventory.
local function readPrompts(prompts)
    local read = {}
    if type(prompts) ~= "table" then return read end

    for inventory, keys in pairs(prompts) do
        if type(inventory) ~= "string" or type(keys) ~= "table" then
            Util.DebugWarn(NativeLib.RESOURCE, "An open's prompts are item prompt keys by inventory name. Leaving these out.", {
                { "Inventory", tostring(inventory) },
            })
        else
            read[inventory] = Store.CheckPromptKeys(keys, inventory)
        end
    end

    return read
end

--- Sets the satchel's title, keeping the game's to put it back when it closes.
---@param title any? The title option; nil leaves the game's.
local function applyTitle(title)
    if title == nil then return end

    gameTitle = gameTitle or GetStringFromHashKey("SATCHEL_TITLE")
    AddTextEntry("SATCHEL_TITLE", Text.ToString(title))
end

--- Builds the session of an open satchel.
---@param options table The open's options.
---@param mode string "shop" or "ingame".
---@param inventories table<string, boolean>
---@param inventoryList string[]
---@param categories table[]
---@param current integer The tab to open on.
---@return table session
local function createSession(options, mode, inventories, inventoryList, categories, current)
    return {
        mode = mode,
        inventories = inventories,
        inventoryList = inventoryList,
        categories = categories,
        current = current,
        gridEntries = {},
        gridById = {},
        gridIndex = {},
        gridCount = 0,
        listEntries = {},
        listIndex = {},
        counts = {},
        prompts = readPrompts(options.prompts),
    }
end

--- Opens the satchel. Call it from a thread: it waits for the game's texts and
--- pictures.
---@param options table? inventories (names), category (the tab to open on), mode
--- ("shop"), title, interrupts, prompts (item prompt keys by inventory).
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "empty",
--- "canceled", "busy" or an interrupt's reason.
function Satchel.Open(options)
    options = type(options) == "table" and options or {}
    if Satchel.session or Satchel.opening then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end

    local inventories, inventoryList = readInventories(options.inventories)
    local categories = View.GetCategories(inventories)
    if #categories == 0 then return false, "empty" end

    local current = findCategoryIndex(categories, options.category)
    local mode = options.mode == "shop" and "shop" or "ingame"
    local details = {
        inventories = inventoryList,
        category = categories[current].id,
        mode = mode,
    }
    if not Consumers.Check(nil, "open", details) then return false, "canceled" end

    Satchel.opening = true
    load(inventories)
    Satchel.opening = false
    if Satchel.session then return false, "open" end

    applyTitle(options.title)
    Render.Init()
    Render.SetCategoryIndex(current)
    Satchel.session = createSession(options, mode, inventories, inventoryList, categories, current)

    if mode == "shop" then
        EnableHudContext(`HUD_CTX_INSPECT_ITEM`)
    end

    if not App.Launch(APP, mode) then
        local session = Satchel.session
        Satchel.session = nil
        restoreGame(session)
        Watches.Start()
        return false, "busy"
    end

    appSession:Begin(enabled)
    Consumers.Emit(nil, "open", details)
    TriggerEvent(NativeSatchel.NAME .. ":opened", Util.Copy(details))
    return true
end

--- Closes the satchel.
---@param reason string? Why: "script" by default.
function Satchel.Close(reason)
    appSession:Close(reason)
end

--- Checks whether the satchel is open.
---@return boolean
function Satchel.IsOpen()
    return Satchel.session ~= nil
end

--- Closes the satchel at once, as when the resource stops. The app closes even when
--- this copy of the resource didn't open it, such as one left running by a copy
--- that stopped.
---@param reason string? Why: "stopped" by default.
function Satchel.CloseNow(reason)
    appSession:CloseNow(reason)
end

-- ===================================================================
-- The satchel key
-- ===================================================================

-- Whether the key's hold is being watched
local holding = false

--- Watches the satchel key's short hold, as the game's own satchel key takes it,
--- and opens the satchel when it completes. Runs in a thread.
---@param control integer The key's hash.
local function watchHold(control)
    local prompt = Prompts.Create(control, Text.GetGameText("SATCHEL_TITLE"), {
        holdMode = Config.openHoldMs or 250,
        attributes = OPEN_PROMPT_ATTRIBUTES,
    })

    Wait(PROMPT_SETTLE_MS)
    local progress = UiPrompt.GetProgress(prompt)
    while progress ~= 0.0 and progress ~= 1.0 do
        Wait(0)
        progress = UiPrompt.GetProgress(prompt)
    end

    Prompts.Delete(prompt)
    if progress == 1.0 then
        local ok, reason = Satchel.Open()
        if not ok then
            Util.Trace("The satchel key didn't open the satchel:", {
                { "Reason", tostring(reason) },
            })
            Interrupts.ShowReason(reason, Config.notifyDurationMs)
        end
    end

    holding = false
    Watches.Start()
end

Watches.Add("satchel key", function()
    return Satchel.session == nil and not holding and not Satchel.opening and Config.openControl ~= false and Config.openControl ~= nil
end, function()
    local control = joaat(Config.openControl)
    if Util.IsTrue(IsControlPressed(0, control)) and not App.IsRunning(APP) then
        holding = true
        CreateThread(function()
            watchHold(control)
        end)
    end
end)

Watches.Start()
