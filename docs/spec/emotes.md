# native-emotes

Status: **built**; the in-game test set [testing/emotes.md](../testing/emotes.md) (part of the menu
run) has passed EM1 (2026-11-29); the rest is pending and needs a real mouse for the pointer steps. `Senexis/RedM-Native-Emotes` is reference only. Open points are under [Open
questions](#open-questions).

`native-emotes` shows the game's own emote wheel (the online gesture wheel): four slots around a
ring (Actions, Taunts, Reactions, Greets), each holding any number of emotes the player cycles
through, a Favor prompt and a Manage prompt. Resources give it the emotes and set every field it
shows; every press is an event. It plays nothing, equips nothing and keeps nothing (Senexis,
2026-10-25: "Emotes should not play in the base resource from the wheel. They can however add to
inventory and use the native to equip it. However that must not be done by default, the example
must be responsible for calling that."). `example-emotes` plays, equips, keeps favorites, makes
the people around answer and spins guns.

## Contents

1. [At a glance](#at-a-glance)
2. [Emotes](#emotes)
3. [The wheel and its slots](#the-wheel-and-its-slots)
4. [Opening, closing and using](#opening-closing-and-using)
5. [Favorites and Manage](#favorites-and-manage)
6. [Inventory and equipping helpers](#inventory-and-equipping-helpers)
7. [Events](#events)
8. [API](#api)
9. [Configuration](#configuration)
10. [The example](#the-example)
11. [The game's wheel](#the-games-wheel)
12. [When the wheel can't open](#when-the-wheel-cant-open)
13. [Core design](#core-design)
14. [Testing](#testing)
15. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-emotes"
client_script "@native-emotes/client/api.lua"
```

```lua
local tipHat = NativeEmotes.AddEmote({
    id = "hat_tip",
    category = "greets",
    emote = "KIT_EMOTE_GREET_HAT_TIP_1", -- the game's name and description
    image = { "multiwheel_emotes", "EMOTE_GREET_TIP_HAT" },
})

-- Using plays nothing: the server's resource does
NativeEmotes.AddEventHandler("use", function(event)
    if event.kit and not event.equipped then
        TaskPlayEmoteWithHash(PlayerPedId(), 3, 2, event.kit, false, true, false, false, false)
    end
end)

-- Favor changes nothing until a handler sets it
NativeEmotes.AddEventHandler("favorite", function(event)
    event.emote:SetFavorite(event.favorite)
end)
```

## Emotes

`NativeEmotes.AddEmote(definition)` gives a handle; every key is one field the wheel shows while
the emote is in its slot, and has `Set(key, value)`, `Set<Key>(value)`, `Set(table)`,
`Update(table)`, `Get(key)` and `Get<Key>()` (rule U12). Nil (or `NativeEmotes.unset` in a
table) clears a key; a wrong value warns and changes nothing.

| Key | Field it sets | Unset |
| --- | --- | --- |
| `id` | (none: unique per resource; can't change) | required |
| `category` | which slot holds it | required; can't be cleared |
| `label` | `focusedPrimaryItemName` | the kit emote's name |
| `description` | `bottom_info_text` while focused | the kit emote's `_DESC` / `_DESCRIPTION` |
| `image` | `main_dictionary`, `main_image` | the empty picture |
| `emote` | (the kit emote: its texts, and `kit` in events) | none |
| `order` | its place in the slot | the order added |
| `disabled` | using it does nothing; a text replaces the description | `false` |
| `favorite` | `favoredIcon_Visible`, the Unfavor text, the slot starts on it | `false` |
| `favoritable` | `canFavorite`, `selectBehaviorFavorite_Visible` | `true` |
| `favoriteText` | `selectBehaviorFavorite_Text` | `IB_EMOTE_FAVOR` / `IB_EMOTE_UNFAVOR` |
| `sample` | `sampleButtonVisible` | while not disabled |
| `onUse` | (a handler in the resource, with the use event) | none |

The old `playback` and `reaction` keys are gone: how an emote plays and how people take it are
the example's, kept in its own emote list.

## The wheel and its slots

`NativeEmotes.GetWheel()` and `NativeEmotes.GetSlot(category)` give handles with the same setter
forms, for every field that isn't an emote's. Nil gives the field back to the wheel. The last
resource to set a key wins; its keys clear when it stops.

| Handle | Key | Field | Unset |
| --- | --- | --- | --- |
| wheel | `manage` | `canOpenManageEmotes` | `true` |
| wheel | `hint` | `bottom_info_text` with nothing focused | the game's hint |
| slot | `name` | `focusedSlotName` | the game's category text |
| slot | `emptyImage` | `main_dictionary`, `main_image` when empty | the empty picture |
| slot | `emptyLabel` | `focusedPrimaryItemName` when empty | `"Empty"` |
| slot | `emptyText` | `bottom_info_text` when empty and focused | `QUICK_INFO_NO_EMOTE_IN_SLOT` |
| slot | `cycler` | `slotCyclerVisible` | focused with 2 or more emotes |
| slot | `counter` | `focusedEntryCount` | `ENTRY_COUNTER` filled ("1 of 3") |
| slot | `counterVisible` | `focusedEntryCountVisible` | the slot shows an emote |
| slot | `labelVisible` | `focusedPrimaryItemVisible` | the slot shows an emote |

With the emote keys, that is every field of the wheel's UI files (see
[the databinding](#the-games-wheel)). The shown emote of each slot, the focus and the cycle stay
the wheel's own bookkeeping (U11): `NativeEmotes.GetShown(category)` reads the shown one.

## Opening, closing and using

The wheel opens on the game's emote prompt (`Config.openOnGamePrompt`) or `NativeEmotes.Open()`,
unless an interrupt holds; it closes on letting go of the emote control, Back (when opened from
code), a slot button, Manage, an interrupt, `NativeEmotes.Close()` or a stop. Every open starts
each slot on its first `favorite` emote, unfocused.

Letting go with a slot focused (`Config.useOnRelease`) or a slot's button (with the wheel open or
shut) uses the slot's shown emote: `onUse` runs, then the `use` event, with `kit`, `by`, `open`
and `equipped`. Nothing plays. `equipped` is true for a slot button whose kit emote
`NativeEmotes.Equip` equipped on this ped: the game plays that one itself.

## Favorites and Manage

The Favor prompt sends `favorite` with `favorite = true` (favor) or `false` (unfavor); nothing
changes until a handler sets the emote's `favorite`. native-emotes keeps no favorites; the
example keeps one per slot in its KVP. Manage closes the wheel and sends `manage`; `manage =
false` on the wheel hides the prompt (and then its presses are ignored).

## Inventory and equipping helpers

Two helpers do what Red Dead Online's server and wheel do for the game's slot buttons. Nothing
calls them by default (rule U13):

- `NativeEmotes.AddToInventory(emote, slot)`: puts a kit emote in the player's inventory under
  `EMOTE_ITEM`, in the category's slot (or any inventory slot id, such as
  `SLOTID_EMOTE_TWIRL_GUN`), once per ped, and equips the item. Returns whether the game took it.
- `NativeEmotes.Equip(category, emote?)`: equips a kit emote for the slot's emote type with
  `0xBB6EA5D59E926095`, after the game's `0xE1D356F5A66D0FFA` check; nil equips none. Returns
  false when the game won't. native-emotes equips none for these slots again when it stops.

## Events

| Event | Fields | Owner |
| --- | --- | --- |
| `open` | `held` | every listener |
| `close` | `reason`, `interrupt` | every listener |
| `focus` | `category`, `emote` | the emote's resource (every listener for an empty slot or none) |
| `cycle` | `category`, `emote`, `kit`, `index`, `count` | the emote's resource |
| `use` | `category`, `emote`, `kit`, `by`, `open`, `equipped` | the emote's resource |
| `favorite` | `category`, `emote`, `favorite` | the emote's resource |
| `manage` | none | every listener |
| `start` | none (native-emotes started again; the API re-sent everything) | this resource |

`open` and `use` have a `before` phase that can cancel. `allResources` hears every resource's
emotes. `emote` is the handle for one's own emotes, `{ resource, id }` for another's.

## API

`NativeEmotes`: `AddEmote`, `AddEmotes`, `GetEmote`, `GetEmotes`, `ClearEmotes`, `GetShown`,
`GetWheel`, `GetSlot`, `Open`, `Close`, `IsOpen`, `SetEnabled`, `IsEnabled`, `SetDebug`,
`AddToInventory`, `Equip`, `AddEventHandler`, `GetGameText`, `unset`. Handles: emote (`Set`,
`Update`, `Get`, `Remove`, `Set<Key>`, `Get<Key>`), wheel and slot (`Set`, `Update`, `Get`,
`Set<Key>`, `Get<Key>`).

Not in the API: `Play`, `SetFavorite`, `GetFavorite`, `emote:IsFavorite` (the replacement is
`emote:GetFavorite`), `SetManageHandler` (the `manage` event replaces it), `SetSpinTricks`,
`GetSpinTricks`, `SetSpinEnabled`, `IsSpinEnabled`, and the `playback` and `reaction` keys.

## Configuration

`native-emotes/client/config.lua`: `openOnGamePrompt`, `useOnRelease`, and the library settings
(`slowWarningMs`, `watchIntervalMs`, `launchWaitMs`, `units`, `interrupts`). Removed:
`rememberFavorites`, `playback`, `slotButtons`, `addToInventory`, `gunSpinning`, `reactions`,
which belong to the example.

## The example

`[examples]/example-emotes` (config.lua: `playback`, `gameButtons`, `remember`, `gunSpinning`,
`reactions`):

- `client/main.lua`: every Red Dead Online kit emote (118) by slot with its picture, reaction kind
  and playback, plus Sit Down (`onUse`). Plays each used kit emote (`TaskPlayEmoteWithHash`,
  `"auto"` playback) unless the game plays it (`event.equipped`); answers with `Reactions`; keeps
  favorites (one per slot) and unequipped emotes in its KVP; with `gameButtons`, hands each slot's
  shown kit emote to the game (`AddToInventory` + `Equip`) on start, open, cycle, close,
  favorite, `start` and each new ped.
- `client/reactions.lua` + `client/peds.lua` (`ExamplePeds`, once `NativeLib.Peds`): the people
  around answer.
- `client/spins.lua`: gun spinning, its tricks and their KVP; the twirl kits go in the inventory
  through `NativeEmotes.AddToInventory`.
- `client/manage.lua`: the native-shop Manage menu on the `manage` event.

## The game's wheel

Everything here is fixed by the game's UI files (`emotes_menu/emote_radial_main`,
`emotes_menu/emotes_radial_menu_slot`, `emotes_menu/center_description`, flow block
`0xE9B04168`) and its online script (`net_main_offline`), which drives the same wheel.

**Loading.** Flow block `-374324888` (`0xE9B04168`, the block `emotes_menu_onfoot_main`): request
it, wait until loaded (the game allows 180 s), write the databinding, enter it, then create state
machine `255164800` on it. The block streams `multiwheel_emotes`, `hud_textures`,
`generic_textures`, `hud_radial_menu`, `menu_textures`, `inventory_items` and the scene. Opening is
`UI_STATE_MACHINE_REQUEST_TRANSITION(255164800, `enter_flow`)`, closing the same with `idle`.
The scene hides when it loses focus and resets its focus, so each open starts unfocused. On stop:
remove the container, destroy the state machine, release the block.

**Databinding** (root container `gesturewheel`):

| Path | Kind | Read by | Key (unset: what the wheel writes) |
| --- | --- | --- | --- |
| `canOpenManageEmotes` | bool | Manage prompt's `promptEnabled` | wheel `manage` (`true`) |
| `canFavorite` | bool | Favor prompt's `promptEnabled` | the focused emote's `favoritable` (`true`; `false` with no emote) |
| `selectBehaviorFavorite_Text` | hash | Favor prompt's text | the focused emote's `favoriteText` (`IB_EMOTE_UNFAVOR` for a favorite, else `IB_EMOTE_FAVOR`) |
| `selectBehaviorFavorite_Visible` | bool | (the game writes it; no binding found) | as `canFavorite` |
| `bottom_info_text` | string (RawText) | the line under the wheel | the focused emote's `description` (or `disabled` text); slot `emptyText`; wheel `hint` (see below) |
| `slot0` to `slot3` `.main_dictionary` | string | slot picture | the shown emote's `image[1]`; slot `emptyImage[1]` when empty |
| `slot0` to `slot3` `.main_image` | hash | slot picture | the shown emote's `image[2]`; slot `emptyImage[2]` when empty |
| `slotN.favoredIcon_Visible` | bool | favorite mark | the shown emote's `favorite` |
| `slotN.slotCyclerVisible` | bool | cycle prompt | slot `cycler` (focused with 2 or more emotes) |
| `slotN.sampleButtonVisible` | bool | the slot's button | the shown emote's `sample` (not disabled) |
| `center_display_slot.focusedSlotName` | string (Text) | center title | slot `name` (the category's text key) |
| `center_display_slot.focusedPrimaryItemName` | hash (Text) | center name | the emote's `label` (the kit emote's name); slot `emptyLabel` (`"Empty"`, `-1970317535`) |
| `center_display_slot.focusedPrimaryItemVisible` | bool | center name | slot `labelVisible` (the slot shows an emote) |
| `center_display_slot.focusedEntryCount` | string (RawText) | "~1~ of ~2~" | slot `counter` (`ENTRY_COUNTER` filled) |
| `center_display_slot.focusedEntryCountVisible` | bool | the counter | slot `counterVisible` (the slot shows an emote) |

The game also adds `focusedDescription` and the center's `main_dictionary` / `main_image`, but no
UI file reads them: the center template has no description or picture. So a description shows on
`bottom_info_text`, which reads, in order: the focused emote's description (or its `disabled`
text); the slot's `emptyText`, else `QUICK_INFO_NO_EMOTE_IN_SLOT`, for a focused empty slot; the
wheel's `hint`, else `QUICK_INFO_FOCUS_AN_EMOTE` when nothing is focused, or
`QUICK_INFO_NO_EMOTES_IN_ANY` when every slot is empty. The game itself
writes an empty line for a focused emote.

**UI events** on channel `EMOTES_CHANNEL`:

| Event | Hash parameter | Index | Means |
| --- | --- | --- | --- |
| `ITEM_FOCUSED` | `EMOTES_MENU_SLOT` | the slot (0 to 3) | a slot gained focus |
| `ITEM_UNFOCUSED` | `EMOTES_MENU_SLOT` | | no slot is focused (the pointer is in the gutter or center) |
| `ITEM_SELECTED` | `EMOTE_SLOT_CYCLE_NEXT_REQUEST` | | the focused slot's cycle prompt |
| `ITEM_SELECTED` | `EMOTE_SLOT_FAVORITED` | | the Favor prompt |
| `ITEM_SELECTED` | `EMOTE_MANAGE_REQUEST` | | the Manage prompt |

Each is popped after it is read; every pending one is read each frame (`NativeLib.UiEvents.Drain`).

**Playing** (the example's). `TASK_PLAY_EMOTE_WITH_HASH(ped, emoteType, playbackMode, emote, isSecondaryTask,
canBreakOut, false, false, false)`: emote type from the category table, playback mode 0 upper
body, 1 upper body loop, 2 full body. As the game's scripts play them, an upper body emote is a
secondary task (`true, false`), so the player walks on under it, and a full body one can break
out (`false, true`), so moving off ends it. `"auto"` picks the upper body while the player
moves faster than 0.5 m/s or rides, else the full body. The game's online emotes need the kit in the player's inventory
(`_TASK_PLAY_EMOTE` checks it); the `WITH_HASH` form doesn't.

**The slot buttons.** The game plays a slot button's kit emote itself, from the emote equipped
for the slot's emote type (`0xBB6EA5D59E926095(emoteType, emote)`, checked first with
`0xE1D356F5A66D0FFA(emote)`), and equips only kit emotes in the player's inventory (CHARACTER >
`EMOTE_ITEM` > the emote in `SLOTID_EMOTE_ACTION`, `_TAUNT`, `_REACT` or `_GREET`), which Red Dead
Online's server fills. `NativeEmotes.AddToInventory` and `NativeEmotes.Equip` do those two steps;
nothing calls them by default.

## When the wheel can't open

The game's online script checks the player every frame and keeps the wheel shut (and closes it)
while any check holds. The suite has one set of interrupts for every resource
(`NativeLib.Interrupts`, which has the game's emote wheel checks as well as the handheld
catalog's), so the wheel doesn't run checks of its own. Its `NativeLib.GetInterrupts()` lists every
check, with the modes that match the game's wheel. The check's name is the close event's
`interrupt`.

| Name | Mode | Game check |
| --- | --- | --- |
| `pause` | on | `IS_PAUSE_MENU_ACTIVE` |
| `app` | on | one of `NativeLib.GetInterrupts().apps` runs (`shop_menu`, `abilities`) |
| `dead` | on | `IS_ENTITY_DEAD`, `IS_PED_INCAPACITATED` |
| `melee` | on | `IS_PED_IN_MELEE_COMBAT`, `IS_PED_PERFORMING_MELEE_ACTION(ped, 0x8000, 0)`, `GET_PED_IS_GRAPPLING`, `GET_PED_IS_BEING_GRAPPLED` |
| `vehicle` | on | `IS_PED_HANGING_ON_TO_VEHICLE`, `IS_PED_GETTING_INTO_A_VEHICLE` |
| `crouching` | on | `GET_PED_CROUCH_MOVEMENT` |
| `cover` | on | `IS_PED_IN_COVER(ped, false, true)` |
| `water` | on | `IS_PED_SWIMMING`, `IS_PED_SWIMMING_UNDER_WATER` |
| `moving` | on | `_IS_PED_SLIDING`, `IS_PED_CLIMBING`, `IS_PED_FALLING` |
| `restrained` | on | `IS_PED_HOGTIED`, `IS_PED_HOGTYING`, `IS_PED_LASSOED` |
| `carrying` | on | `IS_PED_CARRYING_SOMETHING` |
| `looting` | on | `_REFRESH_LOOT_STATE_FOR_PED` (types 0 to 2) not 0 |
| `flag` | on | ped config flag 464 |
| `cinematic` | on | `IS_CINEMATIC_CAM_RENDERING` |
| `damage`, `combat`, `mounted` | off | not checked by the game's wheel: emotes work when hurt, near a fight and on horseback |

The rest: `turret` and `horse` on; `inspecting`, `scenario` and `spectating` only keep it from
opening; `fade` only closes. On top of these, the wheel stays
closed as `disabled` while a resource turned emotes off (`NativeEmotes.SetEnabled(false)`) or any
resource turned every suite UI off (`NativeLib.Interrupts.Disable`), which also closes an open
wheel. A check missing for the wheel is added to native-lib, never to the wheel.

The game's online-only checks (free roam unlocked, its mission and weapon rules) aren't ours.
Nothing is shown to the player when the wheel doesn't open, as in the game.

## Core design

```
native-emotes/
  fxmanifest.lua
  client/
    config.lua      Config
    categories.lua  Categories enum (the table above)
    emotes.lua      Emotes: the store of every resource's emotes, their keys, order, shown index
    slots.lua       Slots: the wheel's and each slot's keys, with their owners
    checks.lua      Checks: the suite's interrupts, as Config sets them, and resources that turned it off
    wheel.lua       Wheel: flow, databinding, UI events, open/close/use loop, inventory/equip helpers
    bridge.lua      exports for api.lua; onUse and events call back into consumers
    api.lua         NativeEmotes, loaded in consumers
[examples]/example-emotes/   plays, equips, favorites, reactions, gun spinning, a native-shop Manage menu
tests/native-emotes/          the offline tests (tests/example-emotes/ for the example)
```

- Loads native-lib (`@native-lib/client/init.lua`) and uses `Util`, `Enum`, `Text`, `Flow`,
  `UiEvents`, `GameEvents`, `Bind`, `Interrupts`, `Consumers` and `Inventory` from it.
- **Handlers stay in their resource.** `api.lua` keeps each emote's `onUse` and the event
  handlers, and a copy of every key it set (sent again when native-emotes restarts); the core
  keeps the data. Events go through `NativeLib.Consumers` (`Call`, `Check`, `Emit`).
- **One loop.** A `CreateLoop` runs every frame only while the wheel is open; while it is closed,
  the prompt and slot button checks run each frame.
- **Writes only on change.** Every field goes through `Bind.Set`.
- **Images.** Before opening, `Bind.WaitForDicts` loads every dictionary the shown emotes use
  (other than the block's own), with a timeout.
- A stopped resource's emotes and keys go (`onClientResourceStop`); everything goes on
  native-emotes' own stop.

## Testing

- Offline tests (`tests/native-emotes/` and `tests/example-emotes/`): adding and refusing keys, ordering,
  cycling, every field's setter and its default, the favorite event and the key, close reasons,
  use events (`kit`, `by`, `open`, `equipped`), the helpers and the inventory, interrupts,
  before-cancels, Manage, restarts; then example-emotes playing, equipping the shown emotes,
  favorites in its KVP, the people around and gun spinning.
- An in-game test set, [docs/testing/emotes.md](../testing/emotes.md).

## Open questions

1. **Does the game's prompt (type 55) fire in RedM?** Answered, see [In-game
   answers](#in-game-answers).
2. **Use on release.** The game's script only closes the wheel on release, and plays emotes from
   the slot buttons. Default on; Senexis to confirm.
3. **Does RedM's engine play the equipped emotes?** The example's `gameButtons = false` is the
   fallback (it then plays every emote from the use event).
4. **Does the engine make people answer emotes by itself?** If it does, the example's reactions
   may double it.

## In-game answers

- **Type 55 fires on PC** (EM1, 2026-11-29). Unarmed, on foot, nobody in front: hold right mouse,
  tap Tab (the emote list), then hold Tab (about 1 s) with right mouse still held. The game's
  prompt type 55 (`PP_EMOTE_WHEEL`) fires and the wheel opens. A second Tab tap from the list is
  Back; holding Tab without the list opens the weapon wheel. `/native_emotes open` stays as the
  fallback.
