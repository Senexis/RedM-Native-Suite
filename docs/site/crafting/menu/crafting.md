# Crafting

When the player presses Craft (or accept on a row) with a `craftable` recipe:

1. The menu hides while the craft plays.
2. Your `onCraft` runs in a thread of its own with the craft.
3. It answers `true` (or nothing), or `false` and a reason. With no answer in
   `Config.craftTimeoutMs` the craft counts as failed.
4. On success the `crafted` [event](/crafting/reference/events) tells listeners. The menu
   changes nothing itself: `onCraft` sets what the craft changed (`craftable`, `crafts`, the
   ingredients' `have` and `enough`) through the recipes' handles.
5. The menu comes back with the keys set meanwhile. A refusal shows its reason in the tip in the
   game's error color.

A recipe that is not `craftable` plays the game's error sound and asks nothing.

## The craft

| Key | What it is |
| --- | --- |
| `recipe` | The recipe's handle (see [Recipes](./recipes#changing-an-open-menu)). |
| `item` | Its `item`. |
| `variant` | The variant chosen, 1-based. |
| `count` | How many crafts: more than 1 with Change Quantity. |
| `amount` | How many items it makes: the recipe's `amount` times `count`. |
| `ingredients` | What it takes, as a list of `{ item, count }`: every ingredient of the variant, times `count`. |

![Plain Prime Beef at a quantity of 3: the recipe reads Prime Beef Joint x 3 and the prompt Cook x3](/screenshots/crafting/quantity.webp)

## Playing an animation

The menu is hidden while `onCraft` runs, so it can play anything:

```lua
onCraft = function(craft)
    local ped = PlayerPedId()
    TaskStartScenarioInPlaceHash(ped, joaat("WORLD_HUMAN_CROUCH_INSPECT"), 0, true, 0, -1.0, false)
    Wait(3000)
    ClearPedTasks(ped)
    return true
end,
```

## Refusing

```lua
onCraft = function(craft)
    if not nearFire() then
        return false, NativeCrafting.GetGameText("CRFT_ING_FIRE")
    end
    return MyInventory.Craft(craft)
end,
```

An error in `onCraft` counts as `false`. A reason left out shows the game's "You do not have
enough ingredients".

## A menu only to look at

A menu opened without `onCraft`, or by the server's `NativeCrafting.OpenFor`, shows every recipe
and refuses every craft, such as for a recipe book. A server that decides crafts sends the
recipes to its own client script, which opens the menu and asks the server in `onCraft`.
