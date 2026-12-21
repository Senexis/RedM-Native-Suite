# Items & the Store Mode

## Items

A good on a shelf is an item, by its item name (or hash), such as `consumable_bread_roll`:

```lua
local bread = NativeShelf.AddItem("consumable_bread_roll", { price = 0.25 })
bread:SetBuyEnabled(false)
bread:Update({ price = 0.2, footer = { cash = 0.2, was = 0.25 } })
```

`NativeShelf.AddItem` returns the item's handle, or `nil` when `native-shelf` isn't started or a
name, hash or key was refused (a warning in the F8 console says which). The handle's `id` is the
item's unsigned hash. `NativeShelf.GetItem(item)` gets the handle of any resource's item,
`NativeShelf.GetItems()` every handle, `item:Exists()` whether it is still added, `item:Remove()`
removes it and `NativeShelf.ClearItems()` removes every item this resource added.

Only items a resource added get an answer from `native-shelf`, so every other good shows no
prompt. Adding an item another resource added sets keys on it. An item goes when the resource
that added it stops; keys another resource set go back to their defaults when that resource
stops.

| Key | Type | Default | Shows |
| --- | --- | --- | --- |
| `price` | number from 0 | `0` | The price on the Buy prompt and in the card's footer: dollars (to the cent), or whole gold with `gold`. A price of 0 shows "Claim". |
| `gold` | boolean | `false` | The price is gold. |
| `buy` | boolean | `true` | The Buy prompt, and Steal or Take in the other modes. |
| `buyEnabled` | boolean | `true` | `false` dims the Buy prompt, and Steal or Take in the other modes. |
| `examine` | boolean | `true` | The Examine prompt. |
| `examineEnabled` | boolean | `true` | `false` dims the Examine prompt. |
| `ammo` | `false` or `{ current, max, image }` | `false` | The examine card's ammo line, such as "12/50"; `image` is `{ dictionary, texture }`. It sits where the effect icons are, so it covers them on a good that has some. |
| `footer` | `false` or a price detail | the item's price | The examine card's price footer, as [native-shop's details](/shop/menus/details) take it: `{ cash = 0.45, was = 0.9 }`, `{ gold = 2 }`, `{ text = "..." }`. `false` hides it. |

Each key has `item:Set<Key>(value)` and `item:Get<Key>()`; `item:Update(keys)` sets several, and
`NativeShelf.unset` gives one back to its default.

## The store mode

`native-shelf` gives the player the store mode every frame while a mode is set:

| Mode | Prompts | A take sends |
| --- | --- | --- |
| `"buy"` | Browse, Examine, Buy | `buy` |
| `"steal"` | Examine, Steal | `steal` |
| `nil` | Examine, Take | `take` |

```lua
NativeShelf.SetMode("buy")
```

The mode belongs to the resource that set it last, and goes when that resource stops.

## The examine card

When the player examines a good, the detailed card opens. Its name,
description, effect icons and quantity are filled by the game. `native-shelf` writes the ammo line
and the price footer from the item's keys, each time the card opens.
