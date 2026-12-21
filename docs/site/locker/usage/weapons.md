# Weapons

`NativeLocker.Open(definition)` takes the player's weapons and a few switches.

## The definition

![The weapon locker on the Locker tab, with the tab's footer line](/screenshots/locker/menu-locker-tab.webp)

| Key | Value | Default |
| --- | --- | --- |
| `weapons` | A list of weapons, as below. | none: an empty locker |
| `title` | The header: a string, or a game text (`NativeLocker.GetGameText`). | The game's "Weapon Locker" |
| `tab` | The tab it opens on: `"all"`, `"locker"`, `"horse"` or `"equipped"`. | `"all"` |
| `offhand` | Whether the player has the off-hand holster, so a second one-handed gun can be equipped as an off-hand sidearm. | `true` |
| `horse` | Whether a horse is there to stow weapons on. `false` hides Stow on your horse, and a displaced weapon goes in the locker instead. | `true` |
| `ticker` | Whether "&lt;weapon&gt; equipped to &lt;slot&gt;" shows at the top after an equip. | `true` |
| `interrupts` | Changes to the [interrupts](/lib/guide/interrupts) for this locker: a check set to `true`, `"open"`, `"close"` or `false`, or `false` for none. | `NativeLib.GetInterrupts()` |

![The locker's header: the title Weapon Locker over the tab All between the Q and E keys](/screenshots/locker/header-tabs.webp)

## A weapon

![The focused weapon's five stat bars and its place in the footer](/screenshots/locker/stats.webp)

| Key | Value |
| --- | --- |
| `id` | Your id for it: any string or number, unique in the list. Every move names weapons by it. Left out, its place in the list. |
| `weapon` | The weapon's name, such as `"WEAPON_REVOLVER_CATTLEMAN"`, or its hash. |
| `place` | Where it is: `"equipped"`, `"horse"` or `"locker"` (the default). |
| `slot` | For an equipped weapon, the slot it is in (see below). |
| `label` | Its name in the row: a string or a game text. Left out, the game's name for it. |
| `stats` | `{ damage, range, accuracy, fireRate, reload }`, each 0 to 100, for the stat bars. Left out, the game's base stats for it. |
| `mark` | `"club"`, `"diamond"` or `false`; see below. |
| `color` | A color's name, such as `"COLOR_YELLOW"`: the row's color. Left out, white. |
| `prompts` | The row's prompts, each `{ visible, enabled }` over the game's rules: `toggle` and `option` (the two equip prompts), `store` and `stow`. Left out, the game's rules decide. |
| `placeIcon` | The texture in `MENU_TEXTURES` at the row's end, in place of the place's icon. |
| `footer` | The footer while the weapon is focused, in place of the tab's line. |

- The locker shows only guns and bows. Anything else (a knife, a lantern, an
  unknown name) is left out, with a warning in [debug mode](/locker/guide/debugging).
- The rows are in this order: pistols, revolvers, shotguns, repeaters, rifles, bows, then
  anything else, each group in your list's order.
- Each row ends with an icon for its place: a holster for equipped, a horse, or a locker.

## Slots

Every weapon has two slots, the first one first:

| Weapon | First slot | Second slot |
| --- | --- | --- |
| One-handed guns (pistols, revolvers) | `"sidearm"` | `"offhand"` |
| Long arms (repeaters, rifles, shotguns) | `"shoulder"` | `"back"` |
| Bows | `"shoulder"` | `"back"` |

A bow's shoulder and back are its own: a bow and a rifle can both be on the
shoulder. An equipped weapon without a slot, or in a slot another weapon already holds, takes its
other slot when that is free, else goes on the horse (or in the locker when `horse` is `false`).

## Copies

When the player has two of the same weapon, the locker can mark them with a club and a
diamond. It marks the first copy in your list
with the club and the second with the diamond. `mark` sets a weapon's mark itself, or `false`
for none.

## Changing an open locker

| Call | Does |
| --- | --- |
| `NativeLocker.SetWeapons(weapons)` | Replaces every weapon, keeping the tab. |
| `NativeLocker.GetWeapon(id)` | The weapon's handle: `weapon:Set(key, value)`, `weapon:Set<Key>(value)` (`SetLabel`, `SetPlace`, `SetSlot`, `SetStats`, `SetMark`), `weapon:Set({ ... })`, `weapon:Update({ ... })`, `weapon:Get(key)`, `weapon:Get<Key>()`; `NativeLocker.unset` gives a key back to the game's. |
| `NativeLocker.UpdateWeapon(id, patch)` | Changes any keys of one weapon except `id`, as its handle's `Update`. |
| `NativeLocker.ApplyMoves(moves)` | Moves weapons as a move's plan says, with the game's sound and ticker. See [Moves](./moves#the-move-event). |
| `NativeLocker.SetTab(tab)` | Moves to a tab. |
| `NativeLocker.GetWeapons()` | Gets every weapon with where it is now. |
| `NativeLocker.Close()` | Closes it. |

Only the resource that opened the locker can change it; the others' calls return `false`.
