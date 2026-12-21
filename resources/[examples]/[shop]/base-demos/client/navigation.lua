-- Getting around, in four parts: opening menus and jumping deep, going back and
-- home (with menus that handle Back themselves), moving the focus, and hiding and
-- closing the shop

-- Whether Restock has stocked the beans, and how many times Run a Function ran
-- How long the shop stays paused before it resumes
local PAUSE_TIME_MS <const> = 3000

local state = NativeShop.CreateStore({ stocked = false, runs = 0 })

--- Creates a row that goes one menu up, as Back does.
---@param label string The row's label.
---@param tooltip string The row's tooltip.
---@param id string? The row's id.
---@return table row The row's definition.
local function createBackRow(label, tooltip, id)
    return { id = id, label = label, onSelect = NativeShop.GoBack, tooltip = tooltip }
end

--- Creates a row that goes back to the first menu.
---@param id string? The row's id.
---@return table row The row's definition.
local function createHomeRow(id)
    return {
        id = id,
        label = "Home",
        onSelect = NativeShop.GoHome,
        tooltip = "Back to the first menu",
    }
end

NativeShop.CreateMenu({
    id = "nav_other",
    title = "NAVIGATION",
    subtitle = "Another Menu",
    items = {
        { label = "You Are in Another Menu", tooltip = "Back returns to where you came from" },
        { label = "Go Deeper", opens = "nav_deep", sale = false, tooltip = "One more menu down" },
    },
})

NativeShop.CreateMenu({
    id = "nav_deep",
    title = "NAVIGATION",
    subtitle = "Deep Menu",
    parent = "nav_other",
    items = {
        {
            label = "You Are Two Menus Down",
            tooltip = "Back goes one menu up; Home goes to the first",
        },
        createBackRow("Back", "Same as pressing Back"),
        createHomeRow(),
    },
})

-- Back is hidden and holding it does not close, so the row is the only way out
NativeShop.CreateMenu({
    id = "nav_manual",
    title = "NAVIGATION",
    subtitle = "Manual Back",
    parent = "nav_back",
    prompts = { back = false },
    holdToClose = false,
    items = {
        createBackRow("Go Back", "The only way back: Back is hidden and holding it does nothing"),
    },
})

-- Back is hidden, but holding it still closes the shop
NativeShop.CreateMenu({
    id = "nav_hold",
    title = "NAVIGATION",
    subtitle = "Hold to Close",
    parent = "nav_back",
    prompts = { back = false },
    items = {
        {
            label = "Hold Back to Close",
            tooltip = "Back is hidden: hold it to close the shop",
        },
    },
})

-- Back shows grayed, so pressing it does nothing
NativeShop.CreateMenu({
    id = "nav_grayed",
    title = "NAVIGATION",
    subtitle = "Back Grayed Out",
    parent = "nav_back",
    prompts = { back = { label = "Back", enabled = false } },
    items = {
        createBackRow("Go Back", "Back is grayed: this row goes back instead"),
    },
})

-- Every row is disabled but the one Restock switches. While that one is off too,
-- the row that opens this menu shows grayed and cannot be selected. Inside, the
-- focus starts on the first row that is not disabled
NativeShop.CreateMenu({
    id = "nav_sold_out",
    title = "NAVIGATION",
    subtitle = "Sold Out",
    parent = "nav_focus",
    store = state,
    items = {
        { label = "Coffee", enabled = false, tooltip = "Sold out" },
        {
            id = "beans",
            label = "Canned Beans",
            enabled = function()
                return state.stocked
            end,
            reason = "Sold out until restocked",
            tooltip = "In stock: the focus starts here",
        },
        { label = "Tobacco", enabled = false, tooltip = "Sold out" },
    },
})

NativeShop.CreateMenu({
    id = "nav_open",
    title = "NAVIGATION",
    subtitle = "Open",
    parent = "navigation",
    store = state,
    items = {
        {
            id = "function",
            label = "Run a Function",
            prompts = { select = "Run" },
            onSelect = function()
                state.runs = state.runs + 1
                return true, NativeShop.GetText("navigation.runs", { count = state.runs })
            end,
            tooltip = "Select runs your own code",
        },
        {
            id = "open",
            label = "Open a Menu",
            opens = "nav_other",
            sale = false,
            tooltip = "Back comes back here",
        },
        {
            id = "inline",
            label = "Open a Menu Inside This One",
            tooltip = "Declared right inside the row",
            menu = {
                title = "NAVIGATION",
                subtitle = "Inside",
                items = {
                    {
                        label = "Another Menu Inside",
                        tooltip = "Menus can nest as deep as you like",
                        menu = {
                            title = "NAVIGATION",
                            subtitle = "Deeper Inside",
                            items = {
                                createHomeRow(),
                                createBackRow("Back", "One menu up"),
                            },
                        },
                    },
                    createBackRow("Back", "One menu up"),
                },
            },
        },
        {
            id = "deep",
            label = "Jump to a Deep Menu",
            onSelect = function()
                NativeShop.GoTo("nav_deep", { path = { "nav_other" } })
            end,
            tooltip = "Back goes to the menu above it",
        },
        {
            id = "deep_here",
            label = "Jump, Back Comes Here",
            onSelect = function()
                NativeShop.GoTo("nav_deep")
            end,
            tooltip = "Back comes straight back here",
        },
    },
})

NativeShop.CreateMenu({
    id = "nav_back",
    title = "NAVIGATION",
    subtitle = "Back & Home",
    parent = "navigation",
    items = {
        createBackRow("Back", "Same as pressing Back", "back"),
        createHomeRow("home"),
        {
            id = "manual",
            label = "Manual Back",
            opens = "nav_manual",
            sale = false,
            tooltip = "Only a row goes back",
        },
        {
            id = "hold",
            label = "Hold to Close",
            opens = "nav_hold",
            sale = false,
            tooltip = "Back hidden, still closes when held",
        },
        {
            id = "grayed",
            label = "Back Grayed Out",
            opens = "nav_grayed",
            sale = false,
            tooltip = "Back shown but disabled",
        },
    },
})

NativeShop.CreateMenu({
    id = "nav_focus",
    title = "NAVIGATION",
    subtitle = "Focus",
    parent = "navigation",
    store = state,
    items = {
        {
            id = "last",
            label = "Focus the Last Row",
            onSelect = function(event)
                event.menu:Focus(#event.menu:GetItems())
            end,
            tooltip = "Moves the focus from script",
        },
        {
            id = "sold_out",
            label = "Nothing Available",
            opens = "nav_sold_out",
            sale = false,
            tooltip = "Grayed while every row inside is",
        },
        {
            id = "restock",
            label = "Restock",
            toggle = { on = "In Stock", off = "Sold Out" },
            bind = "stocked",
            tooltip = "Switches a row inside Nothing Available",
        },
        {
            id = "first",
            label = "Focus the First Row",
            onSelect = function(event)
                event.menu:Focus(1)
            end,
            tooltip = "Moves the focus back to the top",
        },
    },
})

NativeShop.CreateMenu({
    id = "nav_close",
    title = "NAVIGATION",
    subtitle = "Hide & Close",
    parent = "navigation",
    items = {
        {
            id = "hide",
            label = "Hide for 3 Seconds",
            onSelect = function()
                NativeShop.Hide()
                if not NativeShop.WaitFor(function()
                    return not NativeShop.IsOpen()
                end, 5000) then
                    return
                end

                Wait(PAUSE_TIME_MS)
                NativeShop.Resume()
            end,
            tooltip = "Then opens again where you were",
        },
        {
            id = "close",
            label = "Close the Shop",
            onSelect = NativeShop.Close,
            tooltip = "Closes the shop from any menu",
        },
    },
})

NativeShop.CreateMenu({
    id = "navigation",
    title = "NAVIGATION",
    subtitle = "Getting Around",
    parent = "menus",
    items = {
        {
            id = "open",
            label = "Open",
            opens = "nav_open",
            sale = false,
            description = "Running your own code, opening menus, menus declared inside a row and jumping deep.",
            tooltip = "Menus & jumps",
        },
        {
            id = "back",
            label = "Back & Home",
            opens = "nav_back",
            sale = false,
            description = "Going back and home, and menus that hide, gray out or take over Back.",
            tooltip = "Back, Home & your own Back",
        },
        {
            id = "focus",
            label = "Focus",
            opens = "nav_focus",
            sale = false,
            description = "Moving the focus from script, and where it starts when rows are disabled.",
            tooltip = "Focus from script",
        },
        {
            id = "close",
            label = "Hide & Close",
            opens = "nav_close",
            sale = false,
            description = "Hiding the shop for a while and opening it again where it was, and closing it.",
            tooltip = "Hide, Resume & Close",
        },
    },
})
