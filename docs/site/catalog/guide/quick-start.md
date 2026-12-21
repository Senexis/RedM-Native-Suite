# Quick Start

A book with one section of game items, opened with a command:

```lua
local book = NativeCatalog.Create({
    id = "provisions",
    title = "General Store",
    sections = {
        {
            id = "tins",
            label = "Tins",
            layout = "grid4",
            items = {
                { itemDatabase = "CONSUMABLE_BAKED_BEANS_CAN", price = { cash = 0.75 } },
                { itemDatabase = "CONSUMABLE_PEACHES_CAN", price = { cash = 1 } },
                { itemDatabase = "CONSUMABLE_APPLE", price = { cash = 0.25 } },
            },
        },
    },
    onSelect = function(event)
        TriggerServerEvent("store:buy", event.item.id)
    end,
})

RegisterCommand("provisions", function()
    local ok, reason = book:Open({ mode = "handheld", section = "tins" })
    if not ok then
        print("The book did not open: " .. tostring(reason))
    end
end)
```

`itemDatabase` fills each item's name, description, picture and brand from the game. Select runs
`onSelect` with the item's handle; your server decides whether the player can buy it.

## Where to go next

- [Sections & Layouts](/catalog/book/sections) to lay out more pages.
- [Items & Stamps](/catalog/book/items) for everything an item can show.
- [Opening & the Counter](/catalog/book/opening) for the counter, the weapon view and
  customizing.
- [Input & Prompts](/catalog/book/prompts) for prompts and handlers.
