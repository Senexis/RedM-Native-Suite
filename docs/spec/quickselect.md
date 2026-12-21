# native-quickselect

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-quickselect` lets any resource work with the game's own quick select wheels: the weapon
wheel, the item wheel, the horse item wheel and the fishing wheel the player holds the wheel key
for. The game draws and drives them itself (they are its `hud_quick_select` UI app, aka the
weapon wheel); the resource tells other resources what the player does in them, puts a
resource's items in the item wheel, fills the horse info panel, shows the fishing wheel's tackle
and put away prompt, and lets a resource keep the wheels closed. It is new in the suite (no old resource), built on
[native-lib](lib.md) in v2's style, and needs no NUI.

Senexis documented the app's events in `femga/rdr3_discoveries`
(`databindings/uiapps/hud_quick_select`); the rest was read from the game's UI files
(`hud_quick_select_launcher_flow`, `hud/wheel_menu_host`, the `hud/quick_select/*` widgets) and the
game's own script for it (`short_update`, which handles the wheel in Red Dead Online and story
mode but doesn't run on RedM).

It is its own resource rather than part of another: the emote wheel (`native-emotes`) is a
different app with its own flow block, datastore and channel, and the satchel (`native-satchel`)
is a script-filled view, while these wheels show the game's inventory and are opened by the game.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Events](#events)
4. [Items in the item wheel](#items-in-the-item-wheel)
5. [The horse info panel](#the-horse-info-panel)
6. [The fishing wheel](#the-fishing-wheel)
7. [Keeping the wheels closed](#keeping-the-wheels-closed)
8. [Client API](#client-api)
9. [Config](#config)
10. [Resource layout](#resource-layout)
11. [Testing](#testing)
12. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua of the server's own resource
dependency "native-quickselect"
client_script "@native-quickselect/client/api.lua"
```

```lua
-- client: put three bread in the item wheel, and eat one when the player picks it
NativeQuickSelect.SetItem("CONSUMABLE_BREAD_ROLL", 3)

NativeQuickSelect.AddEventHandler("select", function(event)
    if event.item == "CONSUMABLE_BREAD_ROLL" then
        TriggerServerEvent("my-inventory:eat", "bread") -- the server answers with the new count
    end
end)

RegisterNetEvent("my-inventory:count", function(item, count)
    NativeQuickSelect.SetItem(item, count) -- 0 takes it out of the wheel
end)

-- hear which weapon slot the player points at
NativeQuickSelect.AddEventHandler("slot", function(event)
    print("Weapon slot", event.slot)
end)
```

## The game UI

- **App** `hud_quick_select`, one entry (`idle`); the game launches it itself while the player
  holds `INPUT_OPEN_WHEEL_MENU`, and it closes when the key is let go. Scene
  `hud/wheel_menu_host` on the HUD; slow motion, the enhanced radar and the wheel's post effect
  are the flow's own.
- **Wheels**: the single and dual wield weapon wheels, the satchel item wheel, the horse item
  wheel and the fishing wheel (only with a fishing rod in hand). The weapon wheels show the ped's
  weapons, the item wheels the game inventory's items, so the game fills them: no script list.
- **Channel** `HUD_QUICK_SELECT` (events are `{ kind, index, hash }`):
  - `ITEM_SELECTED` + `FLOW_LAUNCHED`: the wheel opened (the flow's `enter_flow` state).
  - `ITEM_FOCUSED` / `ITEM_UNFOCUSED` + a wheel (`WEAPON_WHEEL`, `SATCHEL_ITEM_WHEEL`,
    `SATCHEL_HORSE_ITEM_WHEEL`, `FISHING_WHEEL`): a wheel came in or went out.
  - `ITEM_FOCUSED` / `ITEM_UNFOCUSED` + a weapon slot (`WEAPONS_SIDEARMS`, `DUAL_WIELD`, ...).
  - `ITEM_SELECTED` + an item's hash (the item wheel), `SATCHEL_HORSE_ITEM_WHEEL` (the horse
    wheel's highlighted item), `PUT_AWAY_FISHING_ROD` (the fishing wheel's prompt), or a weapon
    slot.
- **Highlighted item**: `_HUD_GET_INVENTORY_WHEEL_CURRENTLY_HIGHLIGHTED` (`0x9C409BBC492CB5B1`)
  gives the item under the pointer, only while the wheel is open; the game's script reads it
  every frame.
- **Datastore** the scenes read from script (everything else is the engine's):
  `quick_select.target_horse_info` (the horse panel) and, in `Fishing`, `LureTexture` (not a
  texture: `FISHING_TYPE_BOBBER` or `FISHING_TYPE_LURE`, the tackle on the line, which picks the
  fishing wheel's icon) and `put_away_fishingrod_visible` (shown when left out). The same
  container's `LureName`, `LureCount` and `BaitCounter` are the fishing HUD's bait counter
  (`hud/fishing_bait_counter`), not the wheel's.
- **The game's script** (`short_update`): it uses the selected item (eats, drinks, reads, changes
  clothes, launches item scripts), fills the horse panel when the horse wheel comes in, puts the
  rod away on `PUT_AWAY_FISHING_ROD` (`SET_CURRENT_PED_WEAPON` unarmed) and writes the fishing and
  shortcut containers. None of that runs on RedM, so this resource does the parts a resource can't
  do better itself and tells resources the rest.

## Events

All events are heard with `NativeQuickSelect.AddEventHandler(name, handler, options)`, as in the
other suite resources (`after` by default; `allResources` for another resource's items).

| Event | When | Fields |
| --- | --- | --- |
| `open` | The wheel opened (`FLOW_LAUNCHED`) | none: the first `wheel` event follows |
| `close` | It closed | `wheel` (the last one in), `item` (the last highlighted), `reason`: `"released"` (the key let go), `"script"`, `"putAway"`, `"blocked"`, `"interrupt"`, `"disabled"`, `"stopped"` |
| `wheel` | Another wheel came in | `wheel`, `previous` |
| `slot` | A weapon slot was focused | `wheel`, `slot`, `index` |
| `highlight` | The item under the pointer changed | `wheel`, `item`, `previous` (nil for none) |
| `select` | The player picked something | `wheel`, `item`, `slot` (weapon wheels), `index` |
| `putAway` | The fishing wheel's put away prompt | `wheel`; has a `before` phase: canceling keeps the rod in hand |

Wheels are `"weapons"`, `"items"`, `"horse"` and `"fishing"`. Weapon slots are `"sidearms"`,
`"sidearmLeft"`, `"sidearmRight"`, `"dualWield"`, `"offhand"`, `"longarms"`, `"melee"`,
`"thrown"` and `"unarmed"`; a slot the game adds later comes as its hash. An item is the name a
resource gave `SetItem` when that resource's own item, `{ resource, id }` for another resource's
(with `allResources`), else the game's item hash.

`open` is told after the wheel opened (the game opens it, so there is nothing to cancel). As Senexis noted, the wheel the game opens on isn't always the one
its first event names. Events only reach resources that listen, and the highlight is read only
while the wheel is open.

## Items in the item wheel

The item wheel shows the items in the player's game inventory satchel, as Red Dead Online's server
fills it. A resource puts its own items there:

- `NativeQuickSelect.SetItem(item, count)`: the item (its item database name, such as
  `CONSUMABLE_BREAD_ROLL`, or hash) now counts `count` in the wheel; 0 takes it out. The count is
  the player's whole count of that item in the game inventory, under the CHARACTER in
  `SLOTID_UPGRADE` when the item fits it (`_INVENTORY_FITS_SLOT_ID`: fishing tackle) and
  `SLOTID_SATCHEL` otherwise (as the online fishing_core's item slot lookup puts them), added with
  `_INVENTORY_ADD_ITEM_WITH_GUID` and taken out with `_INVENTORY_REMOVE_INVENTORY_ITEM_WITH_ITEMID`.
- `GetItems()` (this resource's, `{ [item] = count }`) and `ClearItems()`.
- The resource that set an item owns it: `select` and `highlight` for it go to that resource with
  the item as it named it. When it stops, its items leave the wheel; when native-quickselect
  restarts, api.lua gives it the items again. Two resources setting the same item: the last one
  owns it.
- Counts are put back when the wheel opens and when the player spawns, in case something else
  changed the game inventory.

Nothing is used by itself: the owner hears `select` and decides (eats, checks the server, then
sets the new count), as the satchel's items work.

## The horse info panel

When the horse item wheel comes in, the panel above it shows the closest horse
(`_HUD_CHECK_CLOSEST_HORSE`, as the game picks it; nothing for mules and donkeys), written to
`quick_select.target_horse_info` as the game's script writes it:

- speed and acceleration: the base rank of attribute 5 and 6 plus one, with the equipment bar at
  that plus the bonus rank and the capacity bar two above (all 0 to 10);
- bonding: `BLIP_HORSE_OWNED_BONDING_<rank>` or `BLIP_HORSE_TEMP_BONDING_<rank>` (attribute 7);
- name, coat and handling: what a resource gave with `NativeQuickSelect.SetHorseInfo(horse, info)`
  (`name`, `coat`, `handling`, `owned`), as only the server's stable system knows them. Coat and
  handling take the game's text keys (`COAT_OVERO`, `HORSE_HANDLING_RACE`), as the game writes
  them; a horse with no info shows its stats and a temporary bonding icon.

`SetHorsePanel(false)` (key `horsePanel`) leaves the panel to another resource; `nil` fills it
again.

## The fishing wheel

- The wheel's put away prompt shows as in the game; `SetPutAway(false)` (key `putAway`) hides it
  (`Fishing.put_away_fishingrod_visible`). When the player uses it, `putAway` is asked first
  (`before`), then the rod is put away as the game does (unarmed) and the wheel closes (the UI
  doesn't close by itself after it), then `putAway` is told.
- The wheel's two slots (`CAN_FishingBait`, `CAN_FishingLures` in `hud/quick_select/fishing_wheel`)
  are filled by the game's code provider `QUICK_SELECT_PROVIDER_ID_FISHING_ITEMS` (slot ids
  `FISHING_BAIT`, `FISHING_LURES`) from the game inventory's fishing tackle; script writes nothing
  there, and with no tackle both read "Empty". Resources put tackle there with `SetItem`
  (`UPGRADE_FSH_BAIT_WORM`, `_BREAD`, `_CORN`, `_CHEESE`, `_CRICKET`, `_CRAYFISH` for bait;
  `UPGRADE_FSH_BAIT_LURE_*`, `UPGRADE_FSH_BAIT_LEG_LURE_*`,
  `UPGRADE_FSH_BAIT_SPINNER_FRESHWATER_LEG` for lures, as fishing_core lists them).
- `NativeQuickSelect.SetTackle(kind)` marks the slot on the line, as the game's fishing script
  writes it: `"bait"` (a bobber) or `"lure"`; nil marks neither. `LureTexture` only shows each
  slot's `IMG_EquippedBrush` (bait on `FISHING_TYPE_BOBBER`, lures on `FISHING_TYPE_LURE`); it
  puts nothing in a slot. The last resource to call it wins.

## Keeping the wheels closed

- `NativeQuickSelect.SetBlocked(on)`: while any resource blocks, the wheel key does nothing
  (`INPUT_OPEN_WHEEL_MENU` disabled every frame) and an open wheel closes (`"blocked"`). Each
  resource's block is its own and ends when it stops.
- `NativeQuickSelect.Close()` closes an open wheel (`"script"`).
- The suite's interrupts (`NativeLib.GetInterrupts()`, the same checks as every suite resource) close an
  open wheel when one starts (`"interrupt"`), and one that is on for opening closes the wheel as
  soon as it opens. They are all off by default, so the wheels behave as the game's do; turning
  on, say, `water = "close"` closes the wheel when the player starts swimming.
- When any resource turns the suite's UIs off (`NativeLib.Interrupts.Disable`), the wheel closes
  and stays closed until they are turned on again (`"disabled"`).

## Client API

`@native-quickselect/client/api.lua` defines the global `NativeQuickSelect`:

| Function | Does |
| --- | --- |
| `AddEventHandler(name, handler, options?)` | listens (see [Events](#events)); returns a function that stops listening |
| `SetItem(item, count)`, `GetItems()`, `ClearItems()` | this resource's items in the item wheel |
| `SetHorseInfo(horse, info?)` | a horse's name, coat, handling and owned flag for the horse panel; nil forgets it |
| `SetTackle(kind?)` | the fishing wheel's tackle icon: `"bait"` or `"lure"` |
| `SetBlocked(on)`, `IsBlocked()` | this resource's block (IsBlocked: any resource's) |
| `Set(key, value)`, `Set(table)`, `Update(table)`, `Get(key)`, `Get<Key>()` | the suite's other setter forms (U12) for `tackle`, `blocked` and `items` (item -> count, merged) |
| `IsOpen()`, `GetWheel()`, `GetHighlighted()`, `Close()` | the wheel's state; `GetHighlighted` names items as events do |
| `GetGameText(key)` | a game text, for a horse's name, coat or handling |
| `SetDebug(on)` | debug printing, as the `native_quickselect_debug` convar |

There is no server API: the wheels are the player's own, and a server reaches them through its
resource's client side.

## Config

`native-quickselect/config.lua`: `horseInfo`, `putAwayPrompt`, then the library's settings as
every suite resource lists them (`slowWarningMs`, `watchIntervalMs`, `launchWaitMs`, `units`,
`interrupts` with every check); `namespace.lua` gives the library the log name
`NativeQuickSelect`.

## Resource layout

```
native-quickselect/
    fxmanifest.lua
    config.lua
    client/
        api.lua       the consumer side (NativeQuickSelect)
        wheel.lua     the channel, open and close, the highlight, events, blocking, interrupts
        items.lua     items in the item wheel, by owner
        panels.lua    the horse info panel and the fishing wheel's tackle and prompt
        bridge.lua    exports, forgetting stopped resources
[examples]/example-quickselect/
    a few items in the item wheel (used on select), a horse with info, the tackle, a block
    command, and a line for every event
tests/native-quickselect/wheel_test.lua
tests/example-quickselect/quickselect_command_test.lua
docs/site/quickselect/
```

## Testing

`tests/native-quickselect/wheel_test.lua` runs native-quickselect, example-quickselect and a
second resource on the mock with the real library and the channel faked, and
`tests/example-quickselect/quickselect_command_test.lua` runs the example's commands (CI step
"Unit tests"). In-game results:
[in-game-results.md](../notes/in-game-results.md).

## In-game answers

Round 1 (QS1-QS29, 2026-10-28):

- Every native called by name exists (QS1). Open, close, wheel switches, slots and the weapon
  highlight come as built, and a restart reads the channel again (QS2, QS3, QS5, QS6).
- Letting the key go on a weapon sent no `ITEM_SELECTED`, and the closing app's last event (the
  item wheel coming in) opened a second session that closed at once (QS4). The wheel now reads
  its last events for a moment after the key goes up, ignores wheel changes then, tells a weapon
  under the pointer as `select` (with `released = true`), and an event while the key is up opens
  nothing.
- Only items in the game's own quick select list show in the item wheel: the bread rolls did,
  apples and coffee didn't (QS8). The item wheel's highlight came without an item (QS9): the
  highlight native reads weapons only. Every UI event is now traced, to find what the item wheel
  sends.
- Using an item is scripted; the engine uses nothing by itself (QS11). Counts follow restarts and
  respawns (QS13, QS14).
- The horse wheel needs a horse the player owns (QS15-QS19 not run), and the fishing wheel a HUD
  context of the fishing script (QS24-QS28 not run). `/test_quickselect ownhorse` and
  `fishing on` try both next round.
- `SetBlocked` keeps the wheel from opening, with no event (QS20, QS21). The water interrupt
  closes it (QS23). The shortcut containers change nothing on the item wheel (QS29).

Round 2 (QS30-QS41, 2026-10-29):

- The release `select` was sent but never printed (QS30). The example listens to `select` for its
  own items and to every resource's for its printout. For an event of the suite resource's own,
  such as a weapon's select, the library sends one message to such a resource, scoped "own", and
  the API ran only its own-scope handlers. The APIs of native-quickselect, native-satchel,
  native-emotes, native-crafting and native-locker now run both scopes for a message to
  their own, as native-fasttravel and native-map already did.
- The item wheel sends only its own focus (`SATCHEL_ITEM_WHEEL`), with no item focus, highlight
  or select (QS31, QS32). `/test_quickselect gameevents` prints the game's events and the
  example's inventory counts while an item is picked, to find whether anything tells.
- The horse wheel still doesn't show with an owned horse, though the horse's weapons now do
  (QS33). The fishing wheel shows with the fishing script's HUD contexts, Put Away and `keeprod`
  work (QS37, QS39-QS41). The tackle icon doesn't change between bait and lure (QS38).

Round 3 (QS42-QS44, 2026-10-29):

- Letting go on the rifle now prints `select` with `"slot":"longarms"` and `"released":true`, then
  `close` (QS42).
- The item wheel has no pick of its own: letting go while an item is under the pointer picks it,
  as in the game, and nothing else tells (QS43, QS44: the probe saw only the game's steady
  events, none at the release). A release on an item is now told as `select` with
  `released = true`, as on a weapon, and the example uses one. The game eats nothing by itself.

Round 4 (QS45-QS46, 2026-10-29): letting go on the example's bread rolls selects them and the
example uses one; letting go on a game item selects it by hash and nothing is used. Still open:
the horse wheel with an owned horse (QS33) and the tackle icon (QS38).

## Open questions

1. Answered: items show when they are in the game's quick select list (QS8); picking one is
   letting go on it, told as `select` (QS43).
2. Answered: the engine uses nothing by itself (QS11).
3. Do coat and handling show from text keys in the horse panel, and the name from a plain string?
4. Answered: the shortcut containers change nothing on the item wheel (QS29).
5. Every fishing wheel slot read "Empty" with `/test_quickselect fishing on`: the slots list the
   game inventory's tackle and nothing had put any there, and `SetTackle` only marks a slot. The
   example now puts worms and a river lure there with `SetItem`. Open: do they show from
   `SLOTID_UPGRADE` with the HUD contexts alone, or does the provider also need the rod in hand?
   And does a pick in the fishing wheel reach `select` with the item?
