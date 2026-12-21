# Opening & the Counter

```lua
book:Open({ mode = "handheld", section = "rifles" })
book:Open({ mode = "counter", at = vector4(-324.1, 803.9, 117.9, 100.0) })
```

| Option | Default | Meaning |
| --- | --- | --- |
| `mode` | `"handheld"` | `"handheld"` or `"counter"`. |
| `section`, `item`, `page` | the index | Where the book opens. |
| `at` | | Counter only: where the book lies, a `vector4` with its heading (a `vector3`, or a table `{ x, y, z, heading }`, also works). Ignored when `shopkeeper` is set. |
| `shopkeeper` | | Counter only: the shopkeeper ped whose scenario holds the book. |
| `context` | `nil` | Handed to every handler as `event.context`. |
| `quiet` | `false` | `true` shows no notice when a handheld book can't open. A counter book never shows one. |
| `interrupts` | `NativeLib.GetInterrupts()` | Which [interrupts](/lib/guide/interrupts) count: a table of check to mode over the config, or `false` for none. |

`open` returns `ok, reason`. `reason` is `"busy"` while a shop, card or other book is open, `"blocked"`
when the player can't read now, `"disabled"` while the suite's UIs are [turned off](/lib/guide/interrupts#turning-every-ui-off),
`"no book"` for a counter book whose `shopkeeper` holds no book in a scenario, or with no usable `at` and no `shopkeeper`, `"bad mode"`, `"no such catalog"`
for a removed catalog, and `"stopped"` while `native-catalog` isn't running. Called from a thread,
`open` returns once the book starts opening.

## Handheld

The book opens either way:

- **By code**: `book:Open()` starts the catalog item interaction itself; no inventory item is
  needed.
- **By the item**: a catalog defined with `handheld = true` opens when the player uses the game's
  catalog item from the satchel. One catalog at a time holds this; a later one replaces it.

The book can't open while the player is dead, in combat, hogtied, on a mounted gun, inspecting something, looting, in a scenario other than sitting or
kneeling, in deep water, swimming, falling, climbing or ragdolled, caring for a horse or
spectating. Carrying something doesn't stop it. The player is told why, in their language.

It closes by itself when the player takes damage, dies, gets into combat, ends up in deep
water and so on (`reason` names it), when the screen fades to black, or when the item interaction
ends. A handheld or counter book that an interrupt closes tells the player why in the same way,
except for a black screen, which closes it without a notice. Each check can be turned off
with [`NativeLib.SetInterrupt`](/catalog/reference/configuration#library-settings), or per open with `interrupts`. Riding (`mounted`) is off by default.

## Counter

At the counter the book lies on the counter and the player reads it standing, with its own
camera, lightrig and animations. The player walks up to the book, and the book's camera can zoom
onto the focused item with the **Zoom** prompt.

The book comes from one of two places:

- **`shopkeeper = ped`**: a shopkeeper in the world scenario `WORLD_HUMAN_SHOPKEEPER_MP_CATALOG`
  puts a book on the counter. native-catalog finds it and lays the detailed book over it, and the
  shopkeeper gestures. When the ped is not in the scenario, `open` fails with
  `"no book"`.
- **`at = vector4(x, y, z, heading)`**: native-catalog places the book there itself, for counters
  without a shopkeeper. The heading points away from the player.

## The weapon view

At the counter, **View** on a weapon item shows the weapon: it is made with
the item's `components`, lifted from the book, and the camera eases to a place for that
weapon. Then:

- The prompts are the item's Select, Buy, View and Read; Back reads "Catalogue", and Previous Item
  and Next Item move between the weapons of the item's section.
- View toggles the item panel; Select, Buy and Read work as on the book.
- Back lays the weapon down and the book takes input again.

An item's weapon is its `weapon` (a name or hash), else its `itemDatabase` key when that names a
weapon. `weaponView = false` on the item, its section or the catalog keeps View on the panel.
`onView` runs with `event.weapon = true` when the weapon view opens. The handheld book has no
weapon view.

**Other items on the counter.** An item that is no weapon is laid on the counter too, by its
`model`, else the model the game gives its `itemDatabase` key. The camera is the item's `camera`
or a default one.

**Buy on a weapon.** At the counter, Buy on a weapon item first lifts it; `onBuy` runs once it lies
on the counter.

## Customizing a weapon

`customize` is a [Native Suite](/shop/) menu (handle or key), so `native-shop` must be running. At the counter, Select on a weapon item with
`customize` lifts the weapon and opens that menu over the counter. `onCustomize` runs with
`event.open = true`, then `event.open = false` once it closes. While the menu is open:

- A menu item's `component` (a weapon component name or hash, or `false` for none) is put on the
  weapon while the item is focused. Each menu the player has been through keeps the item it last
  showed, and submenus work the same way.
- The camera follows the focused attachment, A menu's or item's
  `cameraPage` (the game's shop layout page key) is needed only where the game's camera depends on
  it: grips, wraps, engraving and bow pages.
- Back from the menu lays the weapon down and the book takes input again; holding Back closes the
  menu and the book.

What the player buys is up to your menu's handlers; `component` only changes what is shown.

```lua
NativeShop.CreateMenu({
    id = "sights",
    title = "SIGHTS",
    subtitle = "Springfield Rifle",
    items = {
        { label = "None", component = false, equipped = true },
        { label = "Short Scope", component = "COMPONENT_RIFLE_SCOPE02", price = { cash = 60 } },
    },
    onSelect = function(event)
        TriggerServerEvent("gunsmith:buy", event.item.id)
    end,
})

-- In the catalog:
{ itemDatabase = "WEAPON_RIFLE_SPRINGFIELD", customize = "sights" }
```
