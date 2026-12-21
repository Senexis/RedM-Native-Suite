-- Built lists: menus made at runtime, with a builder that runs each time the menu
-- is entered and a list of 10 000 rows built only as they come into view, and the
-- List States, Kept Rows and Presets & Feeds demos (list_states.lua,
-- kept_rows.lua, presets.lua)

-- How many times the builder has run
local builds = 0

NativeShop.CreateMenu({
    id = "built",
    title = "BUILT LISTS",
    subtitle = "Built on Entry",
    parent = "built_lists",
    items = function(event)
        builds = builds + 1
        local rows = {}
        for rowNumber = 1, 3 + builds % 3 do
            rows[rowNumber] = {
                label = ("Row %d of Build %d"):format(rowNumber, builds),
                tooltip = "Handed in when opened: " .. tostring(event.context),
            }
        end

        rows[#rows + 1] = {
            label = "Build Again",
            onSelect = function(rebuildEvent)
                rebuildEvent.menu:Refresh()
            end,
            tooltip = "Runs the builder again: the number of rows changes",
        }

        return rows
    end,
})

-- Keep the long list's state here, so rows rebuilt as they scroll back in keep it
local picked = {}

-- The long list's rows, by number, and the numbers its search, filter and sort
-- leave
local LONG_COUNT <const> = 10000
local shown = {}

--- Gets the text a row of the long list is found by.
---@param number integer The row's number.
---@return string text
local function getRowLabel(number)
    return ("Row %d"):format(number)
end

NativeShop.CreateMenu({
    id = "long",
    title = "BUILT LISTS",
    subtitle = "10 000 Rows",
    scene = "description_no_price",
    parent = "built_lists",
    search = "auto",
    filter = {
        options = {
            { id = "even", label = "Even" },
            { id = "odd", label = "Odd" },
        },
    },
    sort = {
        options = {
            { id = "number", label = "Number", directions = { "Low to High", "High to Low" } },
        },
    },
    -- Counts the rows the search, filter and sort leave; only the rows on screen are
    -- built
    count = function(event)
        local numbers = {}
        for number = 1, LONG_COUNT do
            if not event.filter or (number % 2 == 0) == (event.filter == "even") then
                numbers[#numbers + 1] = number
            end
        end

        -- Best matches first, unless sorted by number
        shown = NativeShop.SearchList(numbers, event.search, getRowLabel, event.sort == nil)
        if event.sort and event.sort.descending then
            for index = 1, #shown // 2 do
                local other = #shown - index + 1
                shown[index], shown[other] = shown[other], shown[index]
            end
        end

        return #shown
    end,
    prompts = { select = "Pick" },
    item = function(index)
        local number = shown[index]
        if not number then return nil end

        return {
            label = getRowLabel(number),
            rightText = picked[number] and "Picked" or nil,
            description = ("Built when row %d came into view"):format(number),
            tooltip = picked[number] and "Select again to unpick it" or "Select to pick this row",
            data = { rowNumber = number },
            onSelect = function(event)
                picked[number] = not picked[number] or nil
                event.menu:Refresh()
            end,
        }
    end,
})

NativeShop.CreateMenu({
    id = "built_lists",
    title = "BUILT LISTS",
    subtitle = "Built, Long & Shared Rows",
    parent = "lists",
    items = {
        {
            id = "built",
            label = "Built on Entry",
            onSelect = function()
                NativeShop.GoTo("built", { context = "from Built Lists" })
            end,
            tooltip = "Rows made each time you go in",
        },
        {
            id = "long",
            label = "10 000 Rows",
            opens = "long",
            sale = false,
            tooltip = "Only the rows on screen are built",
        },
        {
            id = "row_5000",
            label = "Straight to Row 5000",
            onSelect = function()
                NativeShop.GoTo("long", { focus = 5000 })
            end,
            tooltip = "The long list, focused on row 5000",
        },
        {
            id = "list_states",
            label = "List States",
            opens = "list_states",
            sale = false,
            tooltip = "Loading & Empty",
        },
        {
            id = "kept_rows",
            label = "Kept Rows",
            opens = "kept_rows",
            sale = false,
            tooltip = "Cache, prefetch & counts",
        },
        {
            id = "presets",
            label = "Presets & Feeds",
            opens = "presets",
            sale = false,
            tooltip = "Shared rows and a feed",
        },
    },
})
