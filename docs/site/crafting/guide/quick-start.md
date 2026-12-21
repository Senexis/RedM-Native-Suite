# Quick Start

## A first menu

```lua
-- fxmanifest.lua
dependency "native-crafting"
client_script "@native-crafting/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
local GameText = NativeCrafting.GetGameText

RegisterCommand("campfire", function()
    local ok, reason = NativeCrafting.Open({
        title = "Campfire",
        recipes = {
            {
                id = "venison_cooked",
                itemDatabase = "PROVISION_MEAT_VENISON_COOKED",
                verb = "cook",
                batch = 3,
                crafts = 2, -- "You can cook 2 of this item"
                ingredients = {
                    { item = "venison", count = 1, itemDatabase = "PROVISION_MEAT_VENISON", have = 2 },
                },
            },
        },
        onCraft = function(craft)
            -- craft.recipe is the recipe's handle; craft.count, craft.amount, craft.ingredients
            Wait(2000)
            local left = MyInventory.Take("venison", craft.count)
            craft.recipe:Update({
                crafts = left,
                craftable = left > 0,
                ingredients = {
                    { item = "venison", count = 1, itemDatabase = "PROVISION_MEAT_VENISON", have = left, enough = left > 0 },
                },
            })
            return true
        end,
    })
    if not ok then
        print("The campfire didn't open: " .. reason)
    end
end)
```

`Open` runs in the command's thread: it waits for the pictures. The row's label, icon and
effect icons come from the item database, and the ingredient line reads "Venison x 1". The menu
shows only what you set: after a craft, `onCraft` sets the new counts.

## Answering on the server

`onCraft` runs in a thread of its own, so it can wait for the server:

```lua
onCraft = function(craft)
    local ok, reason = lib.callback.await("my-inventory:craft", false, craft.recipe.id, craft.count)
    return ok, reason
end,
```

Any callback library works. On `false`, the reason shows in the tip in the game's error color.
When the server sends new counts, set them on the recipes' handles before `onCraft` returns.

## Where to go next

- [Recipes](/crafting/menu/recipes) for every key.
- [Crafting](/crafting/menu/crafting) for the craft round trip.
- [NativeCrafting](/crafting/reference/api/client) for every call.
