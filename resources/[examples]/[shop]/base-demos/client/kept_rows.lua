-- When an items builder runs: cache keeps a menu's rows for a while (or until they
-- are cleared), so going back and forth doesn't ask again; prefetch builds a menu
-- while the row that opens it has focus, so it opens with no wait; and count shows
-- on a row how many rows the menu it opens has, here or however deep

-- How long each builder takes, in ms, as a server would
local SLOW_MS <const> = 2000

-- How many times each builder has answered
local answers = {}

--- Gets an items builder that waits as for a server, then lists three goods that
--- say which answer of the builder they came from.
---@param id string The menu's id, which counts its answers.
---@return function builder
local function getSlowBuilder(id)
    answers[id] = 0
    return function()
        Wait(SLOW_MS)
        answers[id] = answers[id] + 1

        local rows = {}
        for _, good in ipairs({ "Beans", "Bread", "Coffee" }) do
            rows[#rows + 1] = {
                id = good:lower(),
                label = good,
                description = ("Answer %d of the builder."):format(answers[id]),
                tooltip = ("Answer %d"):format(answers[id]),
            }
        end

        rows[#rows + 1] = {
            id = "again",
            label = "Build Again",
            description = "Runs the builder again with menu:Refresh(), even while the rows are kept.",
            tooltip = "Asks again",
            prompts = { select = "Reload" },
            onSelect = function(event)
                event.menu:Refresh()
            end,
        }
        return rows
    end
end

NativeShop.CreateMenu({
    id = "kept_cached",
    title = "KEPT ROWS",
    subtitle = "Kept for 10 Seconds",
    parent = "kept_rows",
    cache = 10000,
    items = getSlowBuilder("kept_cached"),
})

NativeShop.CreateMenu({
    id = "kept_forever",
    title = "KEPT ROWS",
    subtitle = "Kept Until Cleared",
    parent = "kept_rows",
    cache = true,
    items = getSlowBuilder("kept_forever"),
})

NativeShop.CreateMenu({
    id = "kept_plain",
    title = "KEPT ROWS",
    subtitle = "Not Kept",
    parent = "kept_rows",
    items = getSlowBuilder("kept_plain"),
})

NativeShop.CreateMenu({
    id = "kept_prefetched",
    title = "KEPT ROWS",
    subtitle = "Prefetched",
    parent = "kept_rows",
    items = getSlowBuilder("kept_prefetched"),
})

--- Gets the rows of a shelf: one per good.
---@param goods string[] The goods.
---@return table[] rows
local function getShelfRows(goods)
    local rows = {}
    for _, good in ipairs(goods) do
        rows[#rows + 1] = {
            label = good,
            description = "One of the goods the counts count.",
            tooltip = "Counted",
        }
    end

    return rows
end

NativeShop.CreateMenu({
    id = "kept_pantry",
    title = "KEPT ROWS",
    subtitle = "Pantry",
    parent = "kept_shelves",
    items = getShelfRows({ "Beans", "Bread", "Coffee" }),
})

NativeShop.CreateMenu({
    id = "kept_tools",
    title = "KEPT ROWS",
    subtitle = "Tools",
    parent = "kept_shelves",
    items = getShelfRows({ "Lantern", "Rope", "Shovel", "Hammer" }),
})

NativeShop.CreateMenu({
    id = "kept_shelves",
    title = "KEPT ROWS",
    subtitle = "Shelves",
    parent = "kept_rows",
    items = {
        {
            label = "Pantry",
            opens = "kept_pantry",
            count = true,
            sale = false,
            description = "count = true shows how many rows the pantry has.",
            tooltip = "Three goods",
        },
        {
            label = "Tools",
            opens = "kept_tools",
            count = true,
            sale = false,
            description = "count = true shows how many rows the tool shelf has.",
            tooltip = "Four goods",
        },
    },
})

NativeShop.CreateMenu({
    id = "kept_rows",
    title = "KEPT ROWS",
    subtitle = "Cache, Prefetch & Counts",
    parent = "built_lists",
    items = {
        {
            label = "Kept for 10 Seconds",
            opens = "kept_cached",
            count = true,
            sale = false,
            description = "Its builder waits 2 seconds. With cache = 10000, going back and in again within 10 seconds shows the same rows at once, without asking again. The count shows once the builder has answered.",
            tooltip = "Asks once per 10 seconds",
        },
        {
            label = "Kept Until Cleared",
            opens = "kept_forever",
            count = true,
            sale = false,
            description = "With cache = true, its rows are kept until menu:Refresh() clears them: here, Build Again inside it. A language or units change clears them too.",
            tooltip = "Asks once",
        },
        {
            label = "Not Kept",
            opens = "kept_plain",
            count = true,
            sale = false,
            description = "The same builder without cache: it asks again, with Loading, every time you go in.",
            tooltip = "Asks every time",
        },
        {
            label = "Prefetched",
            opens = "kept_prefetched",
            prefetch = true,
            count = true,
            sale = false,
            description = "With prefetch = true, its builder starts while this row has focus. Wait here 2 seconds and the count shows; Select then opens it with no Loading.",
            tooltip = "Built while you look",
        },
        {
            label = "Counted Deep",
            opens = "kept_shelves",
            count = "deep",
            sale = false,
            description = 'count = "deep" counts the goods on every shelf inside, not the shelves.',
            tooltip = "Seven goods on two shelves",
        },
    },
})
