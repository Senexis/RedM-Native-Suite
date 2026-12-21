# Quick Start

## A first satchel

```lua
-- fxmanifest.lua
dependency "native-satchel"
client_script "@native-satchel/client/api.lua"
client_script "client.lua"
```


```lua
-- client.lua

-- Give the satchel the player's items
NativeSatchel.SetItems({
    -- An item the game knows: its name, icon, effects and prompt come from the item database
    { id = "bread", count = 3, max = 10, itemDatabase = "CONSUMABLE_BREAD_CHUNK" },

    -- An item of your own
    {
        id = "letter",
        count = 1,
        category = "documents",
        label = "A Letter from Home",
        description = "Folded many times over.",
        image = { "inventory_items", "document_letter_generic" },
        use = "read",
    },
})

-- React to what the player does with them
NativeSatchel.AddEventHandler("use", function(event)
    if event.item == "bread" then
        TriggerServerEvent("my-inventory:eat", "bread") -- the server checks it
    end
end)

-- The server answered: show the new count (0 takes the item out)
RegisterNetEvent("my-inventory:count", function(id, count)
    NativeSatchel.SetCount(id, count)
end)
```

That is all: the player holds the satchel key (`INPUT_OPEN_SATCHEL_MENU`) to
open it, and `NativeSatchel.Open()` opens it from your code.

## Where to go next

- [Items](/satchel/inventory/items) for every key of an item.
- [The Item Database](/satchel/inventory/item-database) for what the game fills in.
- [Events](/satchel/reference/events) for every action the player takes.
