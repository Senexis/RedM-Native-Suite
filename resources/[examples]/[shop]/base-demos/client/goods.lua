-- One general store with a search, a sort and a filter. Search matches the label,
-- search words and description; Sort steps through row keys and sort values, with
-- Relevance first while searching; Filter keeps rows that name a choice on their
-- filter key or whose key holds a value, such as owned. Pinned rows stay first
-- and last: Reset on top, and rows that work the list from script at the bottom

-- The goods: label, extra search words, kinds, price in dollars, weight in
-- kilograms, owned
local GOODS <const> = {
    { "Beans", "can tin", { "food" }, 0.75, 0.5, false },
    { "Peaches", "can tin fruit", { "food" }, 1, 0.5, false },
    { "Bread", nil, { "food" }, 0.5, 0.25, false },
    { "Coffee", nil, { "food", "drink" }, 1.25, 0.25, true },
    { "Whiskey", "liquor", { "drink" }, 3, 0.75, false },
    { "Lantern", "light", { "tool" }, 6, 1.5, true },
    { "Rope", nil, { "tool" }, 2.5, 2, false },
    { "Shovel", "dig", { "tool" }, 4, 3, false },
}

-- The kinds as the filter names them, for the descriptions
local KINDS <const> = { food = "Food", drink = "Drink", tool = "Tools" }

local items = {}
for _, good in ipairs(GOODS) do
    local kinds = {}
    for _, kind in ipairs(good[3]) do
        kinds[#kinds + 1] = KINDS[kind]
    end

    items[#items + 1] = {
        id = good[1]:lower(),
        label = good[1],
        search = good[2],
        filter = good[3],
        owned = good[6],
        price = { cash = good[4] },
        sort = { weight = good[5] },
        description = NativeShop.GetText("lists.weighs", {
            kinds = table.concat(kinds, " & "),
            weight = NativeShop.FormatWeight(good[5], 2),
        }),
        tooltip = good[2] and ("Also found by %s"):format(good[2]) or "Found by its label",
    }
end

-- Pinned on top: it always shows first, whatever is searched, sorted or filtered
items[#items + 1] = {
    id = "reset",
    label = "Reset",
    pin = "top",
    description = "Clears the search, the sort and the filter. Pinned rows stay first or last and never count as results.",
    prompts = { select = "Reset" },
    tooltip = 'pin = "top"',
    onSelect = function(event)
        event.menu:SetSearchText(nil)
        event.menu:SetSortOrder(nil)
        event.menu:SetFilterChoice(nil)
    end,
}

-- Pinned at the bottom: they show whatever is searched, keep their place and show
-- under every choice
local SCRIPT_ROWS <const> = {
    {
        id = "find_drinks",
        label = "Find Drinks",
        description = "Searches for drink from script with menu:SetSearchText.",
        prompts = { select = "Find" },
        tooltip = "menu:SetSearchText",
        onSelect = function(event)
            event.menu:SetSearchText("drink")
        end,
    },
    {
        id = "cheapest",
        label = "Cheapest First",
        description = "Sorts by price from script with menu:SetSortOrder.",
        prompts = { select = "Sort" },
        tooltip = "menu:SetSortOrder",
        onSelect = function(event)
            event.menu:SetSortOrder("price", false)
        end,
    },
    {
        id = "show_tools",
        label = "Show Tools",
        description = "Filters to Tools from script with menu:SetFilterChoice.",
        prompts = { select = "Show" },
        tooltip = "menu:SetFilterChoice",
        onSelect = function(event)
            event.menu:SetFilterChoice("tool")
        end,
    },
    {
        id = "auto",
        label = "Auto Search",
        opens = "auto_search",
        sale = false,
        description = "A Search row that shows only once the rows do not fit on screen.",
        tooltip = 'search = "auto"',
    },
}

for _, row in ipairs(SCRIPT_ROWS) do
    row.pin = "bottom"
    items[#items + 1] = row
end

-- What the Sort and Filter rows offer, also used to name the choice in the result
local SORT_OPTIONS <const> = {
    { key = "label", label = "Name", directions = { "A to Z", "Z to A" } },
    { key = "price", label = "Price", directions = { "Cheapest First", "Dearest First" } },
    {
        id = "weight",
        label = "Weight",
        descending = true,
        directions = { "Lightest First", "Heaviest First" },
    },
}

local FILTER_OPTIONS <const> = {
    { id = "food", label = "Food" },
    { id = "drink", label = "Drink" },
    { id = "tool", label = "Tools" },
    { key = "owned", label = "Owned" },
}

--- Gets the sort or filter choice with an id.
---@param options table[] SORT_OPTIONS or FILTER_OPTIONS.
---@param id any The choice's id (or key).
---@return table? option
local function getChoice(options, id)
    for _, option in ipairs(options) do
        if (option.id or option.key) == id then return option end
    end

    return nil
end

--- Gets the result text for a sort, with its direction, as the Sort row's own
--- tooltip shows it until the result replaces it.
---@param sort table? event.sort: { id, descending }, nil when cleared.
---@return string text
local function getSortText(sort)
    if not sort then return "Sort cleared" end

    local option = getChoice(SORT_OPTIONS, sort.id)
    if not option then return "Sorted" end

    return ("Sorted by %s, %s"):format(option.label, option.directions[sort.descending and 2 or 1])
end

--- Says what changed as a result on the row the player used. The game shows feed
--- notices only once the shop has closed.
---@param text string What changed.
local function showChange(text)
    local _, item = NativeShop.GetCurrent()
    if item then
        item:ShowResult(true, text)
    end
end

NativeShop.CreateMenu({
    id = "goods",
    title = "SEARCH, SORT & FILTER",
    subtitle = "General Store",
    scene = "description",
    parent = "lists",
    search = { name = "goods", keys = { "description" } },
    sort = { name = "goods", options = SORT_OPTIONS },
    filter = { name = "goods", options = FILTER_OPTIONS },
    items = items,
    onSearch = function(event)
        showChange(event.search and ("Searched for “%s”"):format(event.search) or "Search cleared")
    end,
    onSort = function(event)
        showChange(getSortText(event.sort))
    end,
    onFilter = function(event)
        showChange(event.filter and ("Filtered to %s"):format((getChoice(FILTER_OPTIONS, event.filter) or {}).label or event.filter) or "Filter cleared")
    end,
})
