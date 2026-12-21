-- The rows the core shows in place of a menu's items: Loading while an items
-- builder waits, as for an answer from a server, and Empty once a menu on screen
-- has no rows left. A builder that answers quickly shows no Loading row, and a
-- menu with no rows does not open at all

-- How long each slow builder takes, in ms, as a server would
local SLOW_MS <const> = 2000
local QUICK_MS <const> = 100

-- How many times the slow builder has answered
local answers = 0

--- Gets the rows of the stall the slow builders list.
---@return table[] rows
local function getStallRows()
    answers = answers + 1
    return {
        {
            id = "beans",
            label = "Beans",
            price = { cash = 0.75 },
            description = ("Answer %d of the builder"):format(answers),
            tooltip = "Arrived after the wait",
        },
        {
            id = "bread",
            label = "Bread",
            price = { cash = 0.5 },
            description = ("Answer %d of the builder"):format(answers),
            tooltip = "Arrived after the wait",
        },
        {
            id = "reload",
            label = "Reload",
            description = "Runs the builder again with menu:Refresh(): Loading shows until it answers, then focus comes back here",
            tooltip = "Loading again",
            prompts = { select = "Reload" },
            onSelect = function(event)
                event.menu:Refresh()
            end,
        },
    }
end

NativeShop.CreateMenu({
    id = "list_states_slow",
    title = "LIST STATES",
    subtitle = "Slow Builder",
    parent = "list_states",
    items = function()
        Wait(SLOW_MS)
        return getStallRows()
    end,
})

NativeShop.CreateMenu({
    id = "list_states_quick",
    title = "LIST STATES",
    subtitle = "Quick Builder",
    parent = "list_states",
    items = function()
        Wait(QUICK_MS)
        return getStallRows()
    end,
})

NativeShop.CreateMenu({
    id = "list_states_nothing",
    title = "LIST STATES",
    subtitle = "Nothing to Show",
    parent = "list_states",
    empty = {
        label = "Sold Out",
        description = "The builder waited, then had nothing to list, so the menu shows its own empty row",
        tooltip = "Come back tomorrow",
    },
    items = function()
        Wait(SLOW_MS)
        return {}
    end,
})

NativeShop.CreateMenu({
    id = "list_states_failing",
    title = "LIST STATES",
    subtitle = "Failing Builder",
    parent = "list_states",
    items = function()
        Wait(SLOW_MS)
        error("The stall's server did not answer.")
    end,
})

NativeShop.CreateMenu({
    id = "list_states_search",
    title = "LIST STATES",
    subtitle = "Search While Loading",
    parent = "list_states",
    search = { name = "goods" },
    items = function(event)
        Wait(event.search and QUICK_MS * 5 or SLOW_MS)
        return getStallRows()
    end,
})

-- The basket's goods, taken one by one until it is empty, and filled again on
-- leaving
local BASKET <const> = { "Apple", "Pear", "Plum" }

--- Gets the basket's rows, each taken on Select.
---@return table[] rows
local function getBasketRows()
    local rows = {}
    for _, fruit in ipairs(BASKET) do
        rows[#rows + 1] = {
            id = fruit:lower(),
            label = fruit,
            description = "Takes it out of the basket with menu:RemoveItem(); once the last one is gone, the Empty row shows",
            tooltip = "Select to take it",
            prompts = { select = "Take" },
            onSelect = function(event)
                event.menu:RemoveItem(event.item.id)
            end,
        }
    end

    return rows
end

NativeShop.CreateMenu({
    id = "list_states_basket",
    title = "LIST STATES",
    subtitle = "Basket",
    parent = "list_states",
    items = getBasketRows(),
    onLeave = function(event)
        event.menu:SetItems(getBasketRows())
    end,
})

NativeShop.CreateMenu({
    id = "list_states",
    title = "LIST STATES",
    subtitle = "Loading & Empty",
    parent = "built_lists",
    items = {
        {
            label = "Slow Builder",
            opens = "list_states_slow",
            sale = false,
            description = "Its builder waits 2 seconds, as for a server: the menu opens with a Loading row, then shows its rows",
            tooltip = "Loading, then rows",
        },
        {
            label = "Quick Builder",
            opens = "list_states_quick",
            sale = false,
            description = "Its builder waits a tenth of a second: it answers before Loading would show, so the menu opens with its rows",
            tooltip = "No Loading row",
        },
        {
            label = "Nothing to Show",
            opens = "list_states_nothing",
            sale = false,
            description = "Its builder waits 2 seconds, then lists nothing: Loading turns into the menu's own empty row",
            tooltip = "Loading, then Sold Out",
        },
        {
            label = "Failing Builder",
            opens = "list_states_failing",
            sale = false,
            description = "Its builder waits 2 seconds, then raises an error: the shop goes back here and marks this row",
            tooltip = "Loading, then back",
        },
        {
            label = "Search While Loading",
            opens = "list_states_search",
            sale = false,
            description = "A builder that waits on every search: Loading shows under the Search row, and No Results when nothing matches",
            tooltip = "Search stays on top",
        },
        {
            label = "Basket",
            opens = "list_states_basket",
            sale = false,
            description = "Take every fruit out: once the last row is gone, the open menu shows Empty",
            tooltip = "Empty once emptied",
        },
    },
})
