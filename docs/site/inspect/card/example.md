# The Example's Card

`example-inspect` fills the card for the gun in the player's hands. It only sets the card's keys: the
weapon is never cleaned or changed. The reading is in `client/weapon.lua`, and `/inspect` runs it.

| Key | What the example writes |
| --- | --- |
| `title` | The weapon's name from the item database, as **Worn ...** when the weapon has wear that cleaning can't take off. |
| `tip` | **Weapon is clean** with no dirt, **Weapon cannot be cleaned further** when only the permanent wear is left, else **Weapon needs cleaning**. |
| each stat's `PerfectCondition` | The weapon's base stat from the item database, less a share for the permanent wear. |
| each stat | The same, less a share for the dirt the weapon has now. `Config.wearEffect` is the share a fully dirty weapon loses (a quarter by default). |
| each stat's `Max` | `Config.statMax` (100): the whole track. |
| `condition` | How clean the weapon is: 100 less its dirt. |
| `conditionMax` | How clean it can get: 100 less its permanent wear. |

While the card shows, the example reads the weapon again four times a second, so the card
follows the dirt, and it takes the card down when the gun is put away or changed.

`/inspect clean` shows cleaning: over `Config.cleanMs` the dirt comes
off down to the permanent wear, the bright fills grow over the red parts and the tip changes. The
weapon itself stays dirty.

`/inspect demo` shows a made-up weapon, **Custom Rifle**, with every key set by hand, and
`/inspect close` takes the card down.

## Making it yours

The texts are the example's own, in `locales/en.lua`. Copy `client/weapon.lua` and fill the
card from your own weapon data, or set the keys yourself: see [The Inspect Card](./card).
