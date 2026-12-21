-- Row presets, which give rows shared keys and handlers by name, and a feed that
-- keeps its newest rows with AddItem's max option

-- How many entries the feed shows, and how many it has had
local FEED_MAX <const> = 5
local entries = 0

-- A switch: a toggle that says what it did as its result
NativeShop.DefinePreset("switch", {
    toggle = true,
    tooltip = "A switch",
    onChange = function(event)
        return true, event.value and "Switched on" or "Switched off"
    end,
})

-- A switch that starts on, built on the switch
NativeShop.DefinePreset("switchOn", {
    preset = "switch",
    value = true,
    tooltip = "A switch that starts on",
})

NativeShop.CreateMenu({
    id = "presets",
    title = "PRESETS & FEEDS",
    subtitle = "Shared Rows",
    scene = "description_no_price",
    parent = "built_lists",
    items = {
        {
            id = "lamp",
            label = "Lamp",
            preset = "switch",
            description = "Takes the switch preset: its toggle, its tooltip and the handler that shows its result.",
        },
        {
            id = "stove",
            label = "Stove",
            preset = "switchOn",
            description = "Takes a preset built on the switch that starts on.",
        },
        {
            id = "radio",
            label = "Radio",
            preset = "switch",
            toggle = { on = "Loud", off = "Quiet" },
            description = "Takes the switch, with texts of its own; a row's own keys win over its preset's.",
        },
        {
            id = "feed",
            label = "Feed",
            opens = "presets_feed",
            sale = false,
            description = ("A list that keeps its %d newest rows."):format(FEED_MAX),
            tooltip = "AddItem's max option",
        },
    },
})

NativeShop.CreateMenu({
    id = "presets_feed",
    title = "FEED",
    subtitle = "Newest First",
    scene = "description_no_price",
    parent = "presets",
    items = {
        {
            id = "add",
            label = "Add an Entry",
            description = ("Adds an entry under this row. Past %d entries, the oldest at the bottom goes."):format(FEED_MAX),
            prompts = { select = "Add" },
            tooltip = "Select a few times",
            onSelect = function(event)
                entries = entries + 1
                event.menu:AddItem({
                    id = "entry_" .. entries,
                    label = "Entry " .. entries,
                    description = NativeShop.GetText("lists.entry", {
                        time = NativeShop.FormatDuration(GetGameTimer() // 1000),
                    }),
                    tooltip = "Newest at the top",
                }, { position = 2, max = FEED_MAX + 1 })
            end,
        },
    },
})
