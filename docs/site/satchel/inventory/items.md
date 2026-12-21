# Items

The satchel is a view: your resource gives it items and sets their counts, and the satchel
never changes an item by itself. Each resource's items are its own, so several resources can
fill the same satchel.

## Giving items

```lua
NativeSatchel.SetItems(items, inventory?)        -- replaces your items in an inventory
NativeSatchel.AddItem(item, inventory?)          -- adds one, or replaces yours with the same id
NativeSatchel.UpdateItem(id, patch, inventory?)  -- changes keys; NativeSatchel.unset clears one
NativeSatchel.SetCount(id, count, inventory?)    -- 0 hides it
NativeSatchel.ChangeCount(id, by, inventory?)    -- never below 0; returns the new count
NativeSatchel.RemoveItem(id, inventory?)
NativeSatchel.ClearItems(inventory?)             -- every inventory when left out
```

`AddItem` returns the item's handle (`NativeSatchel.GetItemHandle(id, inventory?)` gives it
again), with every setter form the suite's handles take:

```lua
local bread = NativeSatchel.AddItem({ id = "bread", itemDatabase = "CONSUMABLE_BREAD_ROLL", count = 3 })
bread:SetCount(2)                                 -- or bread:Set("count", 2)
bread:Set({ tip = "Fresh", color = "COLOR_YELLOW" }) -- or bread:Update({ ... })
bread:Set("tip", nil)                             -- clears a key, as NativeSatchel.unset does
print(bread:GetCount(), bread:Get("color"))
bread:ChangeCount(-1)
bread:Remove()
```

Tabs and folders have the same handles: `AddCategory` and `AddFolder` return them, and
`NativeSatchel.UpdateCategory(id, patch)` and `NativeSatchel.UpdateFolder(id, patch)` change keys
in place.

The inventory is `"player"` when left out. Ids are yours: they only need to be unique among your
items in that inventory. Changes show at once while the satchel is open: a new count rewrites its
row, anything else redraws the tab.

## Item keys

Every key but `id` and `count` is optional.

![A grid of satchel items with counts, quality stars and the gold tint of special items](/screenshots/satchel/grid.webp)

| Key | Is |
| --- | --- |
| `id` | Your id for it: a string or a number. |
| `count` | How many the player has; 0 hides it. |
| `max` | The most the player can carry: the footer says "3 of 10", and "full" at the max. |
| `itemDatabase` | The game's item name, such as `"CONSUMABLE_BREAD_CHUNK"`, which fills every key it can (see below). |
| `category` | The tab it shows in. Without one (and none from the item database) it goes in its folder's tab, else in Provisions. |
| `categories` | More tabs it shows in, by id, besides `category`: a Favorites tab, say. There it shows on its own, outside its folder. |
| `folder`, `folderOnly` | The folder it shows in, and whether it only shows inside it (see [Folders](./folders)). |
| `label`, `description` | Its name and description. |
| `image` | `{ dict, texture }`. An item without one shows its folder's picture on a tile of its own (outside its folder, as in a tab its `categories` list). |
| `color` | A color's name, such as `"COLOR_YELLOW"`: the row's color. Left out, white. |
| `quality` | 0 to 3 stars. |
| `special` | The gold tint. |
| `effects` | The effect icons: `health = 2`, or `health = { level = 2, duration = 3 }` with a duration category from 1 to 4, for `health`, `stamina`, `deadeye`, `healthCore`, `staminaCore`, `deadeyeCore`, `healthHorse`, `staminaHorse`, `healthCoreHorse` and `staminaCoreHorse`. |
| `value`, `valueLabel` | The value panel: a number of dollars (shown as the game writes money) or a text, under "Value" or `valueLabel`. It shows in shop mode, unless `valueVisible` says otherwise. |
| `totalValue` | A line under the value panel, such as the whole stack's worth: dollars or a text. It shows with the value panel. It draws only this text, with no title of its own. |
| `selectionValue`, `selectionLabel` | A second line under `totalValue`, the game's `SelectedItems` row: dollars or a text, with a text before it (`selectionLabel`, the game's "Total value" when left out). It shows with `totalValue` (the game hides the whole value panel without it) and in shop mode, unless `valueVisible` says otherwise. |
| `tip` | The footer, in place of the count. |
| `use` | The select prompt: `"use"`, `"eat"`, `"drink"`, `"read"`, `"equip"`, or a text of your own. |
| `hold` | The hold prompt: `"breakdown"`, `"cook"`, or a text of your own. |
| `drop` | `true` shows the Drop prompt. |
| `discard` | `true` shows Discard All, or a text of your own. |
| `send` | `true` shows Send All, in a folder's list. |
| `extra1`, `extra2` | Prompts of your own on Z and X: their texts (see [Prompts](./prompts)). |
| `extra1Hold`, `extra2Hold` | `true` makes the extra prompt a hold. |
| `equipped` | The tick on its row in a folder's list. |
| `disabled` | Shown, but the player can't move to it. |
| `order` | Its place in its tab or folder, lower first; items with the same order keep the order you gave them in. |
| `maxCount` | `true` shows the count red. |
| `useEnabled`, `holdEnabled`, `discardEnabled`, `extra1Enabled`, `extra2Enabled` | Whether the prompt works, over the rules below and in the config. |
| `useVisible`, `holdVisible`, `discardVisible`, `extra1Visible`, `extra2Visible` | Whether the prompt shows; it shows while it works by default. |
| `valueVisible` | Whether the value panel shows; by default it shows in shop mode only. |
| `preview` | `false` turns off the game's preview of how an item database item changes the cores. |
| `indexText` | The counter line under the panel ("3/40" by default, when the tab holds more than fits). |

In shop mode the value panel shows `value`, with `totalValue` and the `selectionLabel` line under
it: the example's Bread Chunk reads 25¢ with 75¢ and "Offer for all: 60¢" above it.

![The satchel in shop mode on the Provisions tab: Bread Chunk focused, its Value line 25¢ with 75¢ and Offer for all: 60¢ above it, over Carrying 3 of 10](/screenshots/satchel/shop-total.webp)

![The value panel's price area: 75¢ over Offer for all: 60¢, beside Value and 25¢](/screenshots/satchel/shop-total-price.webp)

Texts are strings, translated texts (`NativeLib.Text.GetText`), or the game's own texts
(`NativeSatchel.GetGameText("KEY")`).

The game draws one of the select and hold prompts at a time: an item with both shows the hold.

