-- The way in to the demos. /demos, or holding the photo mode key, opens the
-- index. /demos <menu id> opens any demo menu directly (e.g., /demos scene_grid),
-- with its parents behind it for Back, and its subcommands show cards, an
-- item's data and more (/demos help lists them). Settings opens the
-- core's settings menu, where the demos add their own (walking, the camera and
-- debug warnings, settings.lua)

local Demo <const> = BaseDemos.Demo

--- Creates a group's row in the index.
---@param id string The demo's menu id.
---@param label string The row's label.
---@param description string The row's description.
---@param tooltip string The row's tooltip.
---@return table row
local function createDemoRow(id, label, description, tooltip)
    return {
        id = id,
        label = label,
        opens = id,
        sale = false,
        description = description,
        tooltip = tooltip,
    }
end

-- The demos in four groups, then the examples and the demos' own menus
local GROUPS <const> = {
    {
        id = "layout",
        label = "Layout",
        description = "How a page looks: scenes, panels, row styles and tabs",
        items = {
            createDemoRow("scenes", "Scenes", "Every page layout the game has, with a toggle for each of its panels", "25 scenes"),
            createDemoRow("panels", "Panels", "Every panel around the list, with a control for each of its options", "Prices, stats, effects & more"),
            createDemoRow("styles", "Row Styles", "Every kind of row, with a control for each mark and text it shows", "Text, stepper, tiles & more"),
            createDemoRow("tabs", "Tabs", "Rows sorted onto tabs", "Food, drink & tools"),
        },
    },
    {
        id = "rows",
        label = "Rows",
        description = "What a row does: prompts, values, checks and results, marks and texts",
        items = {
            createDemoRow("prompts", "Prompts", "The seven buttons at the bottom, in every state", "Labels, held, grayed & hidden"),
            createDemoRow("values", "Value Rows", "Rows that hold a value the player changes: toggles, ranges, inputs, options with details, holding and typing values, and the keyboard", "Toggles, ranges & inputs"),
            createDemoRow("checks", "Checks & Results", "Rows that say why they can't be used and what a press did, on the client and from the server", "Reasons, results & callbacks"),
            createDemoRow("marks", "Sale & New", "Sale icons and stars carried up to the rows that lead to them", "However deep they are"),
            createDemoRow("texts", "Texts & Formats", "Texts by convention from a textKey, plural forms, and numbers, distances and times in the player's language and units", "Language & the game's units"),
        },
    },
    {
        id = "menus",
        label = "Menus",
        description = "How menus work together: navigation, steps and dialogs, events and cards",
        items = {
            createDemoRow("navigation", "Navigation", "Opening menus, going back and home, the focus, hiding and closing", "Open, Back, Focus & Close"),
            createDemoRow("steps", "Steps & Dialogs", "Steps Back skips, shops that close by themselves, pickers, Confirm and Ask, and menus that decide who goes in or out", "Steps, closing, dialogs & guards"),
            createDemoRow("events", "Events", "What the shop reports as you use it, and handlers that cancel a press or a change before it happens", "After & before"),
            createDemoRow("cards", "Cards & Toasts", "An info card in place of the shop, and a toast that opens it", "Outside the list"),
        },
    },
    {
        id = "lists",
        label = "Lists & Data",
        description = "Where rows come from: searches, sorts and filters, stores and bound rows, and lists built at runtime",
        items = {
            createDemoRow("goods", "Search, Sort & Filter", "A general store with a Search, a Sort and a Filter row, and a search that shows only when needed", "One store, three rows"),
            createDemoRow("bound", "Live & Bound", "Rows that follow a store by themselves, menus that refresh on events or timers, and the same by hand", "Write the store, rows follow"),
            createDemoRow("built_lists", "Built Lists", "Menus built when opened, a list of 10 000 rows, Loading and Empty, kept rows and counts, presets and a feed", "Built, long & shared rows"),
        },
    },
}

local index = {}
for _, group in ipairs(GROUPS) do
    NativeShop.CreateMenu({
        id = group.id,
        title = "Native Suite",
        subtitle = group.label,
        scene = "menu",
        parent = "demos",
        items = group.items,
    })
    index[#index + 1] = {
        id = group.id,
        label = group.label,
        opens = group.id,
        sale = false,
        description = group.description,
        tooltip = ("%d demos"):format(#group.items),
    }
end

index[#index + 1] = {
    id = "examples",
    label = "Examples",
    opens = "examples",
    sale = false,
    description = "Stores and an admin menu, each in its own resource",
    tooltip = "General store, gunsmith, admin menu and more",
}
index[#index + 1] = {
    id = "settings",
    label = "Settings",
    opens = "native-shop:settings",
    sale = false,
    description = "The core's settings menu: your language, units and controls, and the demos' own settings",
    tooltip = "Saved between sessions",
}
index[#index + 1] = {
    id = "about",
    label = "About",
    opens = "about",
    sale = false,
    description = "Where Native Suite comes from",
    tooltip = "Links",
}

NativeShop.CreateMenu({
    id = "demos",
    title = "Native Suite",
    subtitle = "Demos",
    scene = "menu",
    items = index,
})

--- Opens a demo menu with the saved settings, in place of the shop that is open.
---@param id string? The menu id; the index when nil.
function Demo.Open(id)
    local options = Demo.GetOpenOptions()
    options.replace = true
    local ok, failure = NativeShop.Open(id or "demos", options)
    if not ok then
        Demo.Say(("Could not open menu '%s'. Ignoring it:"):format(tostring(id or "demos")), {
            tostring(failure),
        })
    end
end

NativeShop.RegisterCommand("demos", {
    help = "Opens the demos, or one demo menu by its id",
    args = { { name = "menu id", help = "Such as scene_grid", optional = true } },
    run = function(arguments)
        local id = arguments[1]
        if id and not NativeShop.GetMenu(id) then
            Demo.Say(("Demo menu '%s' does not exist. Ignoring it."):format(id))
            return
        end

        Demo.Open(id)
    end,
    subcommands = {
        card = {
            help = "Shows an info card, or the horse card",
            args = { { name = "horse", optional = true } },
            run = function(arguments)
                Demo.ShowCard(arguments[1] == "horse" and Demo.HORSE_CARD or Demo.CARD)
            end,
        },
        item = {
            help = "Prints an item's data and shows its pictures; alone, hides them",
            args = { { name = "item", help = "Such as CONSUMABLE_APPLE", optional = true } },
            run = function(arguments)
                Demo.InspectItem(arguments[1])
            end,
        },
        pick = {
            help = "Picks a horse from gameplay: the shop opens on a picker",
            run = function()
                Demo.PickHorse()
            end,
        },
        disable = {
            help = "Turns every shop and catalog off, with a reason the player is told",
            args = { { name = "reason", optional = true } },
            run = function(arguments)
                NativeShop.Disable(#arguments > 0 and table.concat(arguments, " ") or nil)
            end,
        },
        server = {
            help = "Opens a menu the server sends, whose handlers run on the server",
            run = function()
                CreateThread(function()
                    local ok, reason = NativeShop.Request("openMenu", Demo.GetOpenOptions())
                    if not ok then
                        Demo.Say(("Could not open the server menu: %s"):format(NativeShop.ToString(reason)))
                    end
                end)
            end,
        },
        enable = {
            help = "Turns every shop and catalog on again",
            run = function()
                NativeShop.Enable()
            end,
        },
    },
})

-- Hold the photo mode key until the Shop Demos prompt fills to open the index from
-- gameplay. A tap still opens photo mode
NativeShop.BindKey("demos", {
    control = "INPUT_PHOTO_MODE",
    text = "Shop Demos",
    options = Demo.GetOpenOptions,
})
