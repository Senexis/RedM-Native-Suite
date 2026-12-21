# Interrupts

Interrupts are the checks on the player that keep a suite UI from opening and close it when they
start while it is open: the player died, someone shoots at them, they fell into the river. Every
suite resource uses the same checks as one set, so the suite behaves the same everywhere. Each resource's config names a preset and the
checks it changes over it.

## Modes

Each check is one of:

| Mode | Keeps the UI from opening | Closes it when it starts |
| --- | --- | --- |
| `true` | yes | yes |
| `"open"` | yes | no |
| `"close"` | no | yes |
| `false` | no | no |

A resource's `config.lua` sets its checks with `NativeLib.SetInterrupts`: a preset's name,
`"none"` or `"menu"` (`false` is the same as `"none"`), and a table of checks over it. A server
owner changes them there, or adds `NativeLib.SetInterrupt` for one check and
`NativeLib.SetInterruptApps` for the apps the `app` check looks for:

```lua
-- config.lua
NativeLib.SetInterrupts("menu", { mounted = true, apps = { "shop_menu" } })
NativeLib.SetInterrupt("crouching", true)
```

A check the table leaves out keeps the preset's mode. A preset, check or mode that doesn't exist
gets one warning in the console. `NativeLib.GetInterrupts()` gives the full set in use.
Where a resource's `Open` takes an `interrupts` option (the satchel's, the map's and the locker's
do, for example), it changes them for that open: a table of check to mode over the config's, or `false` to turn every check off.

```lua
-- Let this one satchel open on a mounted gun, and keep everything else as the config says
NativeSatchel.Open({ interrupts = { turret = false } })
```

## The checks

In the order they are reported, with each preset's mode. When several hold, the first one here is
the reason an open is refused.

| Check | Holds while | `"menu"` | `"none"` |
| --- | --- | --- | --- |
| `damage` | the player is hurt (it can only close) | `true` | `false` |
| `pause` | the pause menu is open | `false` | `false` |
| `app` | one of the UI apps in `apps` runs | `true` | `false` |
| `dead` | dead or incapacitated | `true` | `false` |
| `combat` | someone within 30 m is in combat with the player | `true` | `false` |
| `aiming` | aiming or firing a weapon | `false` | `false` |
| `melee` | fighting hand to hand, grappling or grappled | `false` | `false` |
| `restrained` | hogtied, hogtying someone, or lassoed | `true` | `false` |
| `turret` | on a mounted gun | `true` | `false` |
| `mounted` | on a mount, or in or getting into a vehicle or train | `false` | `false` |
| `vehicle` | hanging on to or getting into a vehicle | `false` | `false` |
| `inspecting` | inspecting something else | `"open"` | `false` |
| `carrying` | carrying something | `true` | `false` |
| `looting` | looting a ransack point, a body or a container, or being looted | `"open"` | `false` |
| `scenario` | in a scenario other than sitting or kneeling | `"open"` | `false` |
| `crouching` | crouching | `false` | `false` |
| `cover` | in cover | `false` | `false` |
| `water` | swimming, or in water a meter deep or more (about chest deep) | `true` | `false` |
| `moving` | falling, climbing, sliding or ragdolled | `true` | `false` |
| `horse` | caring for a horse | `true` | `false` |
| `spectating` | spectating another player | `"open"` | `false` |
| `flag` | the game's scripts flag the player busy | `false` | `false` |
| `cinematic` | the cinematic camera shows | `false` | `false` |
| `fade` | the screen fades to black, as for a teleport | `"close"` | `false` |

`"menu"` holds the checks the game's own menus make. The shop, the catalog, abilities, the ledger,
rewards, roles and stats use it as it is; the other menus, the mission info screen among them,
change a few checks over it. The resources that only show information (the HUD, the honor bar, the objective
line, the location bar, the rank bar, the playstyle icon, tithing, the wanted display, the weapon
inspect card, the fish card, the camera display, the death screen, the table game HUD, the bounty
board, the business HUDs, the quick select wheels and the map's cards) use `"none"`. Each resource's configuration page lists what
it changes.

`apps` lists the UI apps the `app` check looks for, by name; it is empty in both presets.

The shop has one check of its own, `idle`, which closes a shop after a time without input. See
the shop's [configuration](/shop/reference/configuration#library-settings).

## How each check is noticed

An open UI checks every frame: damage events and a shot fired (for `aiming`) hold for one frame,
so they are read each time, and the player's state every 100 ms.

Two checks can be tuned with a convar of the resource, named after it (`native_shop_`,
`native_emotes_`, ...):

| Convar | Values |
| --- | --- |
| `<resource>_damage_check` | `event` (default, the game's damage event), `natives` (the entity damage natives) or `health` (any drop in health, which also reads a golden core running out as damage). |
| `<resource>_combat_check` | `enemies` (default, someone within 30 m is in combat with the player), `game` (the game's own catalog check, which also needs the player to be in combat themselves, and often misses a player standing in a menu) or `either` (the player is in combat, or someone near fights them). |

## Turning every UI off

A resource can keep every suite UI closed for a while, such as during a cutscene or while a
player is in jail: any resource can call the shop's `NativeShop.Disable(text)` for this, and a
suite-style resource calls `NativeLib.Interrupts.Disable(text)`. Every suite UI closes and refuses to open with the
`"disabled"` reason, showing the text when one is given, until that resource enables them again
or stops.
