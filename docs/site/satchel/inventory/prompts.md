# Prompts & Actions

The satchel shows the focused item's prompts, as each item's keys ask for them: the game's own,
and two extra prompts of your own on keys the game's satchel leaves free. A press never changes
the item: the satchel tells your resource with an [event](/satchel/reference/events), and your
resource decides what happens and sets the new count.

| Item key | Prompt | Key (PC / pad) | Event |
| --- | --- | --- | --- |
| `use` | The select prompt: `"use"`, `"eat"`, `"drink"`, `"read"`, `"equip"`, or a text of your own. | Enter (`INPUT_GAME_MENU_ACCEPT`) | `use` |
| `hold` | The hold prompt: `"breakdown"`, `"cook"`, or a text of your own. | Enter, held | `hold` |
| `drop` | `true` shows Drop. | Space (`INPUT_GAME_MENU_OPTION`) | `drop` |
| `discard` | `true` shows Discard All, or a text of your own. | F (`INPUT_GAME_MENU_EXTRA_OPTION`) | `discard` |
| `send` | `true` shows Send All, in a folder's list. | F (`INPUT_GAME_MENU_EXTRA_OPTION`) | `send` |
| `extra1` | A prompt of your own: its text. | Z / LT (`INPUT_GAME_MENU_TAB_LEFT_SECONDARY`) | `extra1` |
| `extra2` | A prompt of your own: its text. | X / RT (`INPUT_GAME_MENU_TAB_RIGHT_SECONDARY`) | `extra2` |

Each prompt has keys of its own for its state:

| Keys | Is |
| --- | --- |
| `useEnabled`, `holdEnabled`, `discardEnabled`, `extra1Enabled`, `extra2Enabled` | `false` grays the prompt out, so it does nothing. |
| `useVisible`, `holdVisible`, `discardVisible`, `extra1Visible`, `extra2Visible` | Whether the prompt shows; it shows while it works by default, so set `true` to show one grayed out. |
| `extra1Hold`, `extra2Hold` | `true` makes the extra prompt a hold. |

The game plays the satchel's own prompts' sounds. It plays none for the extra prompts, which are
the library's, so a press of one plays the satchel's `AFFIRM_ACCEPT` (`HUD_SATCHEL_SOUNDSET`), the
sound of selecting an item in a folder's list. A grayed out extra prompt does nothing and plays
nothing.

The game draws one of the select and hold prompts at a time: an item with both shows the hold.
An item from the [item database](./item-database) gets its `use`, `hold`, `drop` and `discard` from
the game, unless it sets them itself.

```lua
NativeSatchel.AddItem({ id = "letter", count = 1, label = "Letter", use = "read", extra1 = "Burn" })

NativeSatchel.AddEventHandler("use", function(event)
    if event.prompt == "eat" then
        TriggerServerEvent("my-inventory:eat", event.item)
    end
end)

NativeSatchel.AddEventHandler("extra1", function(event)
    TriggerServerEvent("my-inventory:burn", event.item, event.inventory)
end)
```

Every event goes to the item's owner: a resource that opens the satchel with other resources'
items hears their presses with `{ allResources = true }`.

## Prompts for one open

An open's `prompts` option gives every item of an inventory prompt keys for that open, by the
inventory's name: a stash's Take on Z for the stash's items and Store on Z for the player's, say.
An item's own key wins; the open's win over the item database's.

```lua
NativeSatchel.Open({
    inventories = { "player", "stash" },
    prompts = {
        stash = { extra1 = "Take", discard = false },
        player = { extra1 = "Store" },
    },
})

NativeSatchel.AddEventHandler("extra1", function(event)
    if event.inventory == "stash" then
        TriggerServerEvent("my-inventory:take", event.item)
    else
        TriggerServerEvent("my-inventory:store", event.item)
    end
end)
```

![The stash tab with Take on Z next to the game's Discard All, Discard, Eat and Back](/screenshots/satchel/stash-take.webp)

The extra prompts show on items, in the grid and in an open folder's list, and on a folder's tile
from the folder's own `extra1` and `extra2` keys (not from the open's `prompts`); never on empty
slots. On a folder's tile both keys draw and work, next to the game's Open; a press there raises
`extra1` or `extra2` with `folder` in place of `item`.

::: warning X / RT in an open folder's list
The game draws no prompt on X / RT (`extra2`) in an open folder's list, though it does in the grid
and on folder tiles.
There an item's `extra2` shows on Z / LT when the item has no `extra1`; its event is still
`extra2`. An item with both shows only `extra1` in a folder's list, and debug mode says so.
:::

An item's own extra key changes live with `NativeSatchel.UpdateItem`, so a
prompt can follow the item's state, as the example's Favorite and Unfavorite, a hold on X, do:

```lua
NativeSatchel.UpdateItem("bread", { extra2 = "Unfavorite", extra2Hold = true })
```

![The Favorites tab with Unfavorite, a hold on X, above the game's Discard All, Discard, Eat and Back](/screenshots/satchel/favorite-prompt.webp)

## Turning prompts off

Each prompt is an item key: `false` hides one, and the `Enabled` keys gray one out. A folder's
Open prompt is the folder's `openEnabled`. To turn one off for every item of an inventory in an
open, give it in the open's `prompts`; for good, set the key on each item:

```lua
NativeSatchel.UpdateItem("lockpick", { drop = false, discard = false })
```

## While it is open

With `Config.blockControls` on, the controls the game's satchel blocks (jump, sprint, melee, the
wheels, ...) don't act while it is open. Outside shop mode, opening it slows time.
