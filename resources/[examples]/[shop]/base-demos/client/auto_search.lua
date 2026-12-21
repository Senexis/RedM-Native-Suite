-- An automatic search (search = "auto"): the Search row shows only once the rows
-- are more than the list shows at once, about eight short rows, and stays while
-- something is searched. Add and remove rows to watch it come and go

local count = 4

--- Gets the menu's rows: the two that change how many there are, then the goods.
---@return table[] rows
local function getRows()
    local rows = {
        {
            id = "add",
            label = "Add a Row",
            search = false,
            description = "Adds a row. The Search row shows once the rows no longer fit on screen",
            tooltip = NativeShop.GetText("lists.goods", { count = count }),
            prompts = { select = "Add" },
            onSelect = function(event)
                count = count + 1
                event.menu:Refresh()
            end,
        },
        {
            id = "remove",
            label = "Remove a Row",
            search = false,
            enabled = count > 0,
            description = "Removes a row. The Search row goes once they fit again, unless something is searched",
            tooltip = NativeShop.GetText("lists.goods", { count = count }),
            prompts = { select = "Remove" },
            onSelect = function(event)
                count = math.max(count - 1, 0)
                event.menu:Refresh()
            end,
        },
    }

    for index = 1, count do
        rows[#rows + 1] = {
            id = "good_" .. index,
            label = ("Crate %d"):format(index),
            description = "A good to search for",
            tooltip = ("Row %d of %d"):format(index, count),
        }
    end

    return rows
end

NativeShop.CreateMenu({
    id = "auto_search",
    title = "AUTO SEARCH",
    subtitle = "General Store",
    scene = "description",
    parent = "goods",
    search = "auto",
    items = getRows,
})
