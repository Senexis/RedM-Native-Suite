# native-inspect

Status: **built** and tested in game: the in-game test set ran on 2026-11-29
([in-game-results.md](../notes/in-game-results.md)). What it showed is under
[In-game answers](#in-game-answers). The game's own inspect card next to ours (WI12-WI13) is still
open in [testing/inspect.md](../testing/inspect.md).

`native-inspect` shows the game's weapon inspect card (`pm_flow_weapon_inspect`): the weapon's
name, five stat bars with their wear, the condition bar and a tip. The core is UI only: one
handle with a key per datastore field, and `Show`/`Hide`, which load and leave the card's flow
block. It reads no weapon and cleans nothing. `example-inspect` fills it for the held gun as Red
Dead Online does.

## The game's UI

- Flow block `pm_flow_weapon_inspect` (one entry point, `default_entry_point`, to
  `weapon_inspect_main_scene`; exit `exit_to_game`). It loads `generic_textures`,
  `menu_textures`, the scene `sidemenus/player_menu/weapon/player_weapon_inspect`, and the
  templates `core/horizontal_divider` and `core/weapon_stat_item_with_degradation`. The scene
  host has `AlwaysFocus` true.
- The scene (`WeaponInspection`, file `sidemenus/player_weapon_inspect`) reads, all
  `PATH_ABSOLUTE` under `ScriptDatastoreRoot.ItemInspection`:

  | Field | Bound to | What it does |
  | --- | --- | --- |
  | `Visible` | the panel's `Visible` | shows the panel |
  | `itemLabel` | `TXT_Title` `Text` (a text key; `~n~` is replaced by a space) | the title |
  | `tipText` | `TXT_Tip` `RawText` | the tip under the bottom divider |
  | `stats.<stat>` | the template's `MET_StatValueFill` `Value`, and `MET_StatDegradationFill` `StartingValue` | the bright fill, and where the red part starts |
  | `stats.<stat>Max` | `MET_StatCapacityFill` `TargetValue` (the template's `valueBindingStatCapacity`) | the track |
  | `stats.<stat>PerfectCondition` | `MET_StatDegradationFill` `Value` | where the red part ends |
  | `stats.condition`, `stats.conditionMax` | the condition row's value and track (no perfect condition) | the condition bar |

  `<stat>` is `damage`, `range`, `fireRate`, `reloadTime` and `accuracy`, labeled with the UI
  file's text keys `WEAPON_STAT_DAMAGE`, `_RANGE`, `_FIRE_RATE`, `_RELOAD_TIME`, `_ACCURACY` and
  `WEAPON_STAT_CONDITION`. Every meter runs from 0 to 100 (`Minimum` 0, `Maximum` 100).

Every field above has a key. The stat labels are UI file text keys shared by the game's other
weapon screens (the locker, the shops), so they get no key: replacing them with `AddTextEntry`
would rename those screens too.

## The game's scripts

`generic_weapon_item` (story mode and Red Dead Online alike) runs while the player inspects a
weapon:

1. `_UIFLOWBLOCK_REQUEST(joaat("PM_FLOW_WEAPON_INSPECT"))`; the name hashes to the block, so
   the core requests it by name.
2. `_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH("", "ItemInspection")`, `Visible` false, `stats`
   filled by `INVENTORY::_0x46DB71883EE9D5AF(container, "stats", guid, ped)` (the weapon's
   inventory stats; `_0x951847CEF3D829FF` rewrites them as the weapon is cleaned), `itemLabel`
   as a hash of `_GET_WEAPON_NAME` (or `_GET_WEAPON_NAME_WITH_PERMANENT_DEGRADATION` when the
   weapon has permanent wear), and `tipText` from the weapon's wear: `0x6B7CD6D2` (Weapon is
   clean) at no degradation, `0x8CC23EC5` (Weapon cannot be cleaned further) when degradation
   equals a permanent wear above 0, else `0xFCB969A7` (Weapon needs cleaning).
3. `_ENABLE_HUD_CONTEXT(HUD_CTX_INSPECT_ITEM)`.
4. Once loaded: `_UIFLOWBLOCK_ENTER(block, 0)`, then `UI_STATE_MACHINE_CREATE(-813354801,
   block)` unless the state machine exists (then it waits).
5. `Visible` turns true when the item interaction state reaches `LONGARM_HOLD` or
   `SHORTARM_HOLD`.
6. On leaving: `_UIFLOWBLOCK_RELEASE`, `_DATABINDING_REMOVE_DATA_ENTRY` of the container,
   `_DISABLE_HUD_CONTEXT`.

The types the inventory native writes into `stats` aren't known. The core writes floats, and the
meters show them in game.

## The API

- `NativeInspect.GetCard()`: the one handle. `card:Set(key, value)`, `card:Set({ ... })`,
  `card:Update({ ... })`, `card:Get(key)`, `Set<Key>`/`Get<Key>`, `NativeInspect.unset`.
- Keys: `visible` (`Visible`, default true), `title` (`itemLabel`, written as a text key made
  with `AddTextEntry`), `tip` (`tipText`), and per stat `<stat>`, `<stat>Max` and
  `<stat>PerfectCondition`, plus `condition` and `conditionMax`. Bars take numbers from 0 to
  100; others are refused with a warning.
- `card:Show()`, `card:Hide()`, `card:IsShown()`. Show writes a fresh container, requests the
  flow block, enters it at 0 and creates the state machine; Hide destroys the state machine,
  releases the flow block and removes the container, as the script does.
- `NativeInspect.AddEventHandler("start", handler)`. The card has no player actions.
- The last resource to set a key wins; a resource that stops gives its keys back and hides the
  card it showed. When the core restarts, each API of a resource without a hard dependency on it
  gives its keys again and shows the card again if it showed it. A resource with a hard dependency
  (such as `example-inspect`) stops with the core, and RedM doesn't start it again: it starts
  fresh, with no card, once it's started.
- `Config.hudContext` (`HUD_CTX_INSPECT_ITEM`, or false) and `Config.flowTimeoutMs`.
- `/native_inspect` prints the state.

## The example

`example-inspect` reads the held gun (`GetCurrentPedWeapon`, `GetCurrentPedWeaponEntityIndex`,
`GET_WEAPON_DEGRADATION`, `GET_WEAPON_PERMANENT_DEGRADATION`) and the item database's base stats
(`NativeLib.ItemDatabase`, the shops' stats), and fills the card: perfect condition is the base
stat less `Config.wearEffect` times the permanent wear, the value less that share of the dirt
now, the track `Config.statMax`, the condition `100 - dirt` out of `100 - permanent wear`, the
tip as the script picks it, and a **Worn** name with permanent wear. It follows the weapon while
the card shows and closes the card when the gun is put away or changed. `/inspect clean` plays
the clean prompt's effect on the card without cleaning; `/inspect demo` sets every key by hand.
The wear share is the example's own: the game's inventory stats aren't readable by scripts.

## In-game answers

From the in-game set of 2026-11-29 (WI1-WI17; WI3 and WI5 skipped):

- The flow block loads and enters outside the game's inspection, and the card shows with
  `Visible` true without the inspect pose, within a second of `Show`. The entry point 0 works.
- The card sits at the bottom left of the screen, where the radar is. `HUD_CTX_INSPECT_ITEM`
  takes the radar away, and it comes back when the card goes.
- The meters read floats. Each bar shows three parts: a bright white fill to the value, a red
  part from there to the value in perfect condition (the wear), and a gray track to the maximum.
- The card takes no input, despite `AlwaysFocus`: moving, looking around and the weapon wheel
  work, and the card stays visible behind the wheel. Backspace does nothing. Esc opens the pause
  menu, which hides the card; it comes back after the menu closes.
- The natives the example calls by name work. A dirty Cattleman Revolver (dirt 0.8, degradation
  0.3) gives **Cattleman Revolver**, **Weapon needs cleaning**, a red part past each bright fill
  and Condition at 70 of 100. Firing about 12 shots took the condition from 70 to 69 to 67, within
  a second each. Putting the gun away takes the card down. `/inspect clean` grows the fills over
  the red parts in about 2-3 s and turns the tip to **Weapon is clean**; the gun stays dirty.
- The card goes as native-inspect stops, with no error. Stopping or restarting `example-inspect`
  takes the card down, with every key on default. `/inspect` right after `/inspect demo` replaces
  the demo card with the held gun's, with no flicker.

## Still open

- What the game's own inspect card shows for the same gun, next to ours (WI12), and what happens
  when the game's inspection and ours both want the card (WI13): the game's script finds the state
  machine taken and waits, and its container may replace ours. The test driver couldn't open the
  game's inspection, so these wait for Senexis by hand.
