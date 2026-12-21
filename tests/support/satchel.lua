-- Helpers for the tests of the satchel: its fields and the rows of its streamed
-- lists, opening it from a resource, the player's input as the UI sends it, and
-- the player closing it

local SatchelMenu = {}

-- The lists the satchel writes
SatchelMenu.TABS = "satchel_category_items"
SatchelMenu.GRID = "satchel_menu_items"
SatchelMenu.LIST = "satchel_list_items"

-- The frames an open may take before it counts as stuck
local OPEN_FRAMES <const> = 50

--- Reads a field of the satchel's datastore.
---@param Mock table The mock.
---@param path string The path under Satchel.
---@return any
function SatchelMenu.Read(Mock, path)
    return Mock.get("Satchel." .. path)
end

--- Gets the text a label or hash field of the datastore shows.
---@param Mock table The mock.
---@param path string The path under Satchel.
---@return string?
function SatchelMenu.ReadText(Mock, path)
    return Mock.text(SatchelMenu.Read(Mock, path))
end

--- Reads a field of a row of a streamed list.
---@param Mock table The mock.
---@param list string The list's path.
---@param index integer The row's 0-based index.
---@param name string The field.
---@return any
function SatchelMenu.ReadRow(Mock, list, index, name)
    return Mock.get(("%s.%d.%s"):format(list, index, name))
end

--- Gets the size the satchel gave a streamed list.
---@param game table The game table of tests/mocks/satchel.lua.
---@param list string The list's path.
---@return integer?
function SatchelMenu.GetSize(game, list)
    return game.sizes[game.streamed[list]]
end

--- Gets the template the satchel gave a row of a streamed list.
---@param game table The game table of tests/mocks/satchel.lua.
---@param list string The list's path.
---@param index integer The row's 0-based index.
---@return string?
function SatchelMenu.GetTemplate(game, list, index)
    return game.templates[game.streamed[list]][index]
end

--- Gets the grid's rows' uiItemIDs, in order, up to its size.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/satchel.lua.
---@return string[] ids
function SatchelMenu.GetGridIds(Mock, game)
    local ids = {}
    for index = 0, (SatchelMenu.GetSize(game, SatchelMenu.GRID) or 0) - 1 do
        ids[#ids + 1] = SatchelMenu.ReadRow(Mock, SatchelMenu.GRID, index, "uiItemID")
    end

    return ids
end

--- Finds the first row of a list whose field has a value.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/satchel.lua.
---@param list string The list's path.
---@param name string The field, such as "item" or "ItemTexture".
---@param value any
---@return integer? index The row's 0-based index.
function SatchelMenu.FindRow(Mock, game, list, name, value)
    for index = 0, (SatchelMenu.GetSize(game, list) or 0) - 1 do
        if SatchelMenu.ReadRow(Mock, list, index, name) == value then return index end
    end

    return nil
end

--- Finds the row of an item by its item database name, which rows name it by.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/satchel.lua.
---@param list string The list's path.
---@param item string Such as "CONSUMABLE_BREAD_CHUNK".
---@return integer? index The row's 0-based index.
function SatchelMenu.FindItemRow(Mock, game, list, item)
    return SatchelMenu.FindRow(Mock, game, list, "item", Mock.joaat(item))
end

--- Finds the grid row of a folder's tile.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/satchel.lua.
---@param id string The folder's id.
---@return integer? index The row's 0-based index.
function SatchelMenu.FindFolderRow(Mock, game, id)
    return SatchelMenu.FindRow(Mock, game, SatchelMenu.GRID, "uiItemID", "folder:" .. id)
end

--- Posts a UI event to the satchel's channel, then runs four frames.
---@param Mock table The mock.
---@param event string The event type.
---@param options table? hash (the prompt), datastore, intParam.
function SatchelMenu.Send(Mock, event, options)
    options = options or {}
    Mock.PostUiEvent("SATCHEL_MENU", {
        event = event,
        hash = options.hash,
        datastore = options.datastore,
        intParam = options.intParam,
    })
    Mock.ticks(4)
end

--- Focuses a row, as the UI does when the player moves onto it.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/satchel.lua.
---@param list string The list's path.
---@param index integer The row's 0-based index.
function SatchelMenu.Focus(Mock, game, list, index)
    local row = Mock.globals.DatabindingGetDataContainerFromChildIndex(game.streamed[list], index)
    SatchelMenu.Send(Mock, "ITEM_FOCUSED", { datastore = row, intParam = index })
end

--- Uses a prompt on a row.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/satchel.lua.
---@param list string The list's path.
---@param index integer The row's 0-based index.
---@param prompt string USABLE_ITEM, BREAKABLE_ITEM, DROP_ITEM, DISCARD_ALL,
--- SEND_ALL or FOLDER_ITEM.
function SatchelMenu.Select(Mock, game, list, index, prompt)
    local row = Mock.globals.DatabindingGetDataContainerFromChildIndex(game.streamed[list], index)
    SatchelMenu.Send(Mock, "ITEM_SELECTED", { datastore = row, intParam = index, hash = prompt })
end

--- Moves to a tab, as the player does with the tab keys.
---@param Mock table The mock.
---@param index integer The tab, 1-based.
function SatchelMenu.GoToTab(Mock, index)
    Mock.set("Satchel.Selected.CategoryIndex", index - 1)
    SatchelMenu.Send(Mock, "TAB_PAGE_INCREMENT")
end

--- Moves through the tabs until the satchel says a tab took the focus.
---@param Mock table The mock.
---@param id string The tab's id.
---@param heard table[] The category events a listener heard, in order.
---@return integer? index The tab, 1-based; nil when no tab has the id.
function SatchelMenu.GoToTabById(Mock, id, heard)
    for index = 1, SatchelMenu.Read(Mock, "Selected.CategoryCount") or 0 do
        SatchelMenu.GoToTab(Mock, index)
        if heard[#heard] and heard[#heard].category == id then return index end
    end

    return nil
end

--- Opens the satchel from a thread of a resource with NativeSatchel, and
--- streams the lists in when it opened.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/satchel.lua.
---@param resource string The resource that opens it.
---@param options table? Open's options.
---@return boolean ok
---@return string? reason
function SatchelMenu.Open(Mock, game, resource, options)
    local results
    Mock.spawn(resource, function()
        results = table.pack(Mock.resources[resource].env.NativeSatchel.Open(options))
    end)

    for _ = 1, OPEN_FRAMES do
        Mock.tick()
        if results then
            break
        end
    end

    if results and results[1] then
        game.Stream()
        Mock.ticks(3)
    end

    return table.unpack(results or { false, "timeout" })
end

--- Closes the satchel as the player does, and lets its loop notice.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/satchel.lua.
function SatchelMenu.CloseByPlayer(Mock, game)
    Mock.GetApp("satchel").running = false
    game.Unstream()
    Mock.ticks(2)
end

return SatchelMenu
