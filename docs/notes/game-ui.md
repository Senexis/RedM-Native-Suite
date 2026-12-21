# The shop menu UI

How the game's shop UI (UI app `shop_menu`, entry `generic_shop`) works, as far as Native Suite
needs it. Everything here was seen in-game (the MVP runs and the core tests, see
[in-game results](in-game-results.md)) unless marked **(unverified)**. Field-level detail per
scene, panel and row is in [ui-reference.md](ui-reference.md); the API built on it is
[`docs/spec/api.md`](../spec/api.md).

## Lifecycle

| Step | How |
| --- | --- |
| Open | `LaunchUiappWithEntry("shop_menu", "generic_shop")`. The launch returns 0 success, 1 blocked or 2 failed (`eUiLaunchResult`); a failed launch must end the session. |
| Is it open? | `IsUiappRunning("shop_menu")`, `IsUiappTransitioningByHash("shop_menu")` |
| First page | Once the app runs, the UI posts `NEW_PAGE` / `GENERIC_SHOP_UI_NEXT_SCENE`; the script fills the page and calls `RequestUiappTransitionByHash("shop_menu", sceneKey)`. |
| Next page | `RequestUiappTransitionByHash` with `next_scene` or `prev_scene`, which posts `NEW_PAGE`, then the scene key. The request returns whether the UI took it (the game's script checks it); the core retries a refused one rather than wait forever **(unverified in-game)**. |
| Close | `CloseUiapp("shop_menu")`, or `CloseUiappImmediate` on errors and resource stop |

- Write a page's data in the same frame as its transition request (or right after it). Data
  written while the old scene is still up shows on the old scene; waiting until the transition is
  over shows the old data for a moment.
- The shop can open straight on a nested page with the pages behind it kept for Back, with no
  visible transition through them. Closing and reopening on a saved page and row works.
- `NEW_ACTIVITY` (`GENERIC_SHOP_UI_ENTRY`, `GENERIC_SHOP_UI_BYPASS`) fires around opening; nothing
  needs to answer it.
- **The databinding tree outlives a resource restart.** Adding a list that exists returns the old
  one with its old rows, so clear every list right after adding it, and remove the roots on stop.
- **Never remove and re-add a list the UI shows**: the UI stays bound to the removed one. Clear it.
- Most native "booleans" return `1`/`0`, not `true`/`false`.

## Databinding

Natives: `DatabindingAddDataContainerFromPath("", name)` for a root, `DatabindingAddDataContainer`,
`DatabindingAddData{Hash,Int,Bool,String,Float}`, `DatabindingAddUiItemList`; writes with
`DatabindingWriteData*` on the kept handle or `DatabindingWriteData*FromParent`; reads with
`DatabindingReadData*FromParent` (a string read needs `Citizen.InvokeNative(0x6323AD277C4A2AFB,
parent, name, Citizen.ResultAsString())`); `DatabindingIsEntryValid`, `DatabindingRemoveDataEntry`,
`DatabindingClearBindingArray`; list inserts with
`DatabindingInsertUiItemToListFromContext{Hash,String}Alias`.

- Both ways of updating repaint at once: `Add*` again on the same parent and name (an upsert) and
  `Write*` on the kept handle. Rewriting a selected row's fields repaints it at once.
- A field no UI file reads is script-side: its name and type are ours (row ids, row types, the
  palette entries container). The game scripts store ints there; strings work as well.

### Text

- A field bound to `Text` takes a **label key**, one bound to `RawText` any string (the bindings per
  field are in [ui-reference.md](ui-reference.md)).
- **One label key per distinct text.** `AddTextEntry` on a key the UI already shows does not
  repaint; a new key per text (or per change) does.
- Many fields have a label and a raw sibling (`uiItemLabel` + `uiItemRawText`, `rightlabel` +
  `rightRawText`, `itemDescription` + `itemDescriptionRaw`, `Text` + `RawText`, `rightPriceText`
  + `rightPriceRawText`). They draw into the same text block: raw wins when both are set, labels
  show when the raw field is left out, and an empty raw string `""` wipes the label.
- Prompt labels are bound to `RawHintText`: any string.
- Texts the UI files set themselves (`SHOP_WEAPON_STAT_DAMAGE`, ...) can be replaced with
  `AddTextEntry` on the game's key. The new text shows when set before the screen opens, after a
  scene switch, after a reopen or after a `next_scene` transition to the same screen (which keeps
  the list where it was); it is not live otherwise.
- `GetStringFromHashKey("IB_SELECT")` and similar give the game's localized texts.
- The game's settings keep distances, weight, temperature and the clock apart (a game on feet
  showed Celsius, as did its HUD; rows 1, RF8), so each is read on its own.
- The price widget (the inventory row's price and the footer's) writes cash itself, with no
  thousands separator: `$1000.00` (rows 1, RB2). The core's own money format groups (`$1,250.50`).

## UI events

The app posts to the channel `generic_shop_ui_events`, read with `EventsUiIsPending`,
`EVENTS_UI_PEEK_MESSAGE` (`0x90237103F27F7937`) into a 4 x 8 byte struct (event hash, int
parameter, hash parameter, datastore id) and `EventsUiPopMessage`.

| Event | Int | Hash | Notes |
| --- | --- | --- | --- |
| `ITEM_FOCUSED` | row index | `GENERIC_SHOP_UI_NEXT_PAGE` after a page change | The datastore can be the previous, stale row after a tab or page change: recompute it from the list. |
| `ITEM_UNFOCUSED` | row index | | |
| `ITEM_SELECTED` | row index | the input: `GENERIC_SHOP_UI_SELECT`, `_SELECT_OPTION`, `_SELECT_TOGGLE`, `_SELECT_INFO`, `_SELECT_MODIFY`, `_SECONDARY_SELECT`, `_EXIT` (`0x4C999AAD`, Back) | Some rows and palette swatches send `0xD47D24A1` (name unknown) with the swatch index; the game's scripts skip their index bookkeeping for it and treat it as Select on the focused row. |
| `DATA_ADJUSTABLE_CHANGED` | +1 / -1 | `GENERIC_SHOP_UI_STEPPER`; `GENERIC_SHOP_UI_PALETTE_FOCUS` (`0x82801441`) on palette rows | Left and right on steppers, sliders, palettes and any row with Adjust |
| `DATA_ADJUSTABLE_CHANGED_ABSOLUTE` | the clicked swatch, 0-based | `GENERIC_SHOP_UI_PALETTE_FOCUSLESS` | A mouse click on a palette swatch |
| `TAB_PAGE_INCREMENT` / `_DECREMENT` | | `GENERIC_SHOP_UI_NEXT_PAGE` | Read `PageFilterCurrentPageIndex` |
| `NEW_PAGE` | | `GENERIC_SHOP_UI_NEXT_SCENE` (`0x43699251`), `_PREV_SCENE` (`0x89F1B2AC`), `_NEXT_PAGE` (`0xE80D9C09`), `_PREV_PAGE` (`0x1EC690D2`) | Build and enter the page |
| `PAGED_COLLECTION_INITIALIZED` / `_RESET` | | the collection id | See [The list](#the-list) |
| `PAGED_COLLECTION_REQUEST` | start index, may be negative | the range | See [The list](#the-list) |

Also defined, never needed: `NEW_ACTIVITY`, `ITEM_HOLD_ACTION_STARTED`, `ITEM_HOLD_ACTION_CANCELLED`,
`ITEM_SELECTED_ACTION_SUCCEEDED`, `INDEX_CHANGE_REQUESTED`, `INDEX_CHANGED`,
`ENTER_TRANSITION_COMPLETED`, `EXIT_TRANSITION_COMPLETED`, `VIRTUAL_KEYBOARD_RESULT`,
`PINNED_ITEM_VALIDATION`, `STICKY_FEED_CLEARED`, `FEED_MESSAGE_INTERACTED` (never arrives, see
[Feed](#feed)). `GENERIC_SHOP_UI_HAIR_STEPPER` is a known hash with no event seen.

- **Drain the queue, then act once per frame**, on the last request of each kind, as the game's
  script does. Acting on every `PAGED_COLLECTION_REQUEST` at once loops (127 requests in one run).
- Held prompts fire the same `ITEM_SELECTED` hash as the plain prompt; there is no hold event.
- Modify's direction is not in the event: read `IsControlJustPressed` on
  `INPUT_GAME_MENU_TAB_LEFT` / `_RIGHT` at that moment.

## The list

The list is a virtual collection that asks for windows of rows:

1. `PAGED_COLLECTION_INITIALIZED` / `_RESET` carry the collection id (always `0x65F507F5` so far):
   answer with `VirtualCollectionSetSize(id, count)` and `VirtualCollectionSetInterestIndex(id,
   focus)`.
2. `PAGED_COLLECTION_REQUEST` (start, range): build each row of the window (wrapping around) under
   `GenericShop.ItemListEntries` and add it with `VirtualCollectionItemAdd(id, index, gsui,
   entry)`. Several requests arrive per frame; answer the last one.
3. `VirtualCollectionReset(id)` throws the rows away; the UI answers with `_RESET` and asks again.
   Guard every call with `VirtualCollectionExists`.

- `GenericShop.ItemList` is not needed: the collection alone shows the rows. A 1000-row list with
  wraparound scrolls cleanly (v1 showed 10,000).
- **Focus:** write `ItemListEntryIndex` only before the collection exists, and only
  `VirtualCollectionSetInterestIndex` after, as the game does (`GENERIC_SHOP_UI_SET_ITEM_LIST_ENTRY_INDEX`).
  Writing both moves focus when the list is rewritten. The interest index moves focus when the
  collection is made or reset; on rows rewritten in place it left the highlight and the counter
  where they were and put the scroll out of step (a later wrap showed "1 of 16" on row 7), so a
  change that moves focus to another index resets the list (lists 1). Whether `menu:Focus` with no
  list change moves the highlight is menus MA11 **(unverified)**.
- **The line above the list** is the scroller's up arrow: `menu_list` (and every generic shop
  screen with a list) puts `list_scroll_arrow_up` in row 0 of `SHOP_SCROLLER`, right under the
  subtitle or tabs. Its texture is `SCROLLER_LINE_UP` (the line) while the UI-local
  `SCROLL_VIEWER.HasItemsAbove` is false and `SCROLLER_ARROW_TOP` while it is true;
  `list_scroll_arrow_down` (`SCROLLER_LINE_DOWN` / `SCROLLER_ARROW_BOTTOM`, from `HasItemsBelow`)
  is the line under the last row. No datastore field reaches either. The line shows on most lists,
  but some open with nothing there, whatever their focus, description or opener: the first list
  after a restart of native-shop (base-demos' Release a Horse Confirm, which showed the line when
  opened again later) and base-demos' Steps tab opened again on row 1 (its Dialogs tab, on row 2,
  showed it). The UI seems to set the texture only once `HasItemsAbove` changes, and that state
  outlives list resets in the same scene (2026-12-02, keyboard). Not worked around: a nudge (focus
  another row and back) would run focus events and sounds, reset the list and cannot apply to a
  one-row list.
- The game recreates `ItemListEntries` on every request, so a row's live state must come from
  script state, or it resets when the row scrolls out and back. The core rewrites only the rows a
  request shows and keeps a lazy list's items while they stay in view.
- A text row's right text draws gray, whatever it holds: a typed value looks as gray as a
  placeholder (rows 1, RC10, RF11).
- **Row heights must not mix.** A list mixing short and tall templates jumps back to row 1. The
  short ones (text, stepper, palette, inventory, stable, saddle) mix freely, and so do the tall
  ones (hair, coupon, business).
- **Adding rows** to an open list: write the new count and rewrite the rows on screen in place.
  **Removing rows** only works with a reset (every in-place way left old rows past the new end); the
  reset flickers once, which Senexis accepted.
- **A row that changes template** (an inventory row whose price turns into a text becomes a text
  row) must be asked for again with a reset: written in place, it keeps the old template's look
  and values (layout LC7).
- With no row request for 3 s while rows are expected, the core resets the collection, a watchdog
  for a list that stopped asking **(unverified in-game)**.

## Prompts

`GenericShop.Prompts` holds, per prompt `P` of Select, Option, Toggle, Info, Adjust, Modify and
Back: `<P>Label`, `<P>Enabled`, `<P>Visible`, and for Select, Option and Toggle only
`<P>HeldEnabled` / `<P>HeldVisible`. No UI file reads a plain `<P>Held`.

| Prompt | Keyboard / pad | Event |
| --- | --- | --- |
| Select | Enter / A | `ITEM_SELECTED` `GENERIC_SHOP_UI_SELECT` |
| Option | Space / X | `_SELECT_OPTION` |
| Toggle | F / Y | `_SELECT_TOGGLE` |
| Info | Tab / RS | `_SELECT_INFO` |
| Modify | Q, E / LB, RB | `_SELECT_MODIFY` |
| Adjust | Left, Right / D-pad | `DATA_ADJUSTABLE_CHANGED` +1 / -1 |
| Back | Esc, Backspace / B | `_EXIT` |

- `<P>Enabled = false` grays the prompt and it fires nothing; `<P>Visible = false` hides it. Tabs
  still switch with every prompt disabled.
- A held prompt shows with `<P>HeldVisible`/`<P>HeldEnabled` on and the plain pair off.
- On scenes with tabs, Q and E belong to the tabs: Modify does nothing there, so hide it.
- Holding Back to close is script-side: relabel Back to `SHOP_INDEX_CLOSING` after a moment, close
  after a longer hold.
- **Extra prompts** (any other control) are plain UI prompts made by the script. They need prompt
  type 0 (`UiPromptEnablePromptTypeThisFrame(0)` each frame), and the player-menu control context
  used for walking hides them. The key prompts sit on the controls the game's shops use for
  theirs ([shop-prompt-keys.md](shop-prompt-keys.md)).

## Tabs

`GenericShop.CategoryCount` (1 = no tab bar), `DefaultCategoryIndex`, `PageFilterCurrentPageIndex`
(the UI changes it on Q/E) and `PageFilterCurrentPageLabel` (the subtitle). Only scenes whose UI
file binds `CategoryCount` have a tab bar ([ui-reference.md](ui-reference.md#scenes)).

- 2 to 8 tabs work.
- The subtitle shows the tab's name, but only once written: write it for the first tab when the
  page is built, or it shows the scene name until the first switch.

## Adjustables

- **Stepper rows:** `uiItemStepperVisible` shows the stepper, `uiItemStepperText` (a label) is its
  text. The script keeps the value and rewrites the text on each +1/-1; a value written with the
  page shows at once. The stepper text and the stepper icon (`uiItemTextureStepperVisible`, used by
  the game for dual-wield slots only) share one spot. The icon is tiny (about 8 px). A grayed row grays
  the label, the arrows and the text, but with the icon the arrows stay white. A stepper that stops
  at its ends still shows both arrows, and a long label crowds the stepper text.
- **Holding left or right** repeats by itself: the game sends a new +1 while the key is held,
  about 6 a second (holding right 3 s stepped 18 times; rows 1, AR23). The core makes no steps of
  its own.
- **Slider** (`ITEM_LIST_SLIDER`): `SliderMax` is the number of pips shown, `SliderInputMax` the
  highest reachable one (pips above it are gray), `SliderCurrent` the value. The script adds the
  delta and clamps to 1..`SliderInputMax`. The pip under the marker draws gray, reachable or not.
- **Palette strip** (`ITEM_LIST_COLOUR_PALETTE`; there is no slider there). There is one strip and
  one index for the whole screen, so each row's palette and choice are the script's job. It works
  only when built in this order:
  1. Add `currentPaletteIndex`, `paletteItemCount`, `ItemPaletteItemName` and the arrows.
  2. Clear `ItemPaletteList` and insert the swatches (`GSUI_PALETTE_SWATCH_ITEM`).
  3. Add `uiPaletteVisible` true.

  On left and right, only **Write** `currentPaletteIndex` (no Add) and set the new name. Rebuild
  the strip on row focus only when the swatches differ (a rebuild on every step works but flickers).
  A mouse click moves the highlight but writes nothing: write the clicked index (the event's int),
  the name and the arrows yourself. Left and right need the Adjust prompt shown. A palette row's
  prompts arrive with the swatch index, so they act on the focused row.

## While the shop is open

- `UiPromptEnablePromptTypeThisFrame(0)` keeps world prompts away; disable `INPUT_MAP`, the item
  wheel, pause, lock-on, aim and attack every frame. Disable the weapon wheel and weapon switching
  every frame too, or the mouse wheel switches weapons behind the shop.
- **Walking:** with `SetControlContext(9, "OnlinePlayerMenu")` and `SetControlContext(10, 0)` each
  frame (plus the controls the player menu disables) the player walks while the list works;
  looking around is controller only, as in the game. To stop walking again, disable the movement
  controls every frame: resetting the contexts alone is not enough.
- **Orbit camera:** a 128-byte struct with `"mp@spinning_orbit_cam"` at offset 0 and
  `"SPINNING_ORBIT_REQUEST"` at 64; `LoadCameraDataDict`, `CamCreate`, then
  `Citizen.InvokeNative(0xC3742F1FDF0A6824)` each frame; `CamDestroy` and `UnloadCameraDataDict`
  on close.
- A menu's texture dictionaries must be loaded before the page shows, not after the first focus.
- Going back a page takes about 1 s; keys pressed meanwhile are dropped.
- **Back on release:** the game reports Back (`_EXIT`) when the key is let go, so a long hold that
  doesn't close the shop (Hold to Close off, or a menu that turns it off) acts as one Back on
  release (menus 1, PS3, PS4). A hold that asked a menu's `canLeave` ignores that release, or the
  confirmation it opened would take it as Keep Editing (MB46).
- **Focus memory:** each menu remembers its focus (per tab and context) while the resources run,
  also across closing the shop and opening a menu by command; a picker reopens on the row last
  picked, not the top (menus 1: MB9, MB10, MB26, MA16).
- **Idle:** the game's input timer (the online idle kick's) counts W/A/S/D taps and small mouse
  moves, also with those controls turned off (IT1, IT2), but a held key only on its press: holding
  Shift closed the shop about 10 s in (IT4). It keeps counting outside menus, so the core gives a
  shop its full time after opening (IT7).
- **Replacing a shop:** a launch right after closing another shop waits for the UI app to be able
  to launch, about 630-650 ms (the trace prints "Waited N ms for a UI app to be able to launch."),
  and then launches without `LAUNCH_BLOCKED` (MB51, MB52).
- Close reasons seen: `hide` (`NativeShop.Hide`, MA13), `script` (`NativeShop.Close`, MA14),
  `idle` (MB13) and a close condition's own (`walkedAway`, MB16).
- **Interrupts** (closing 1): fire and a wild animal's attack close a walking shop with `damage`
  and `combat`, each with one notice, with every `native_shop_combat_check` mode; peaceful NPCs and
  a passing wagon never read as combat (CL1-CL7). Water counts from 1 m (`GetPlayerPedWaterDepth`):
  waist-deep is less, chest-deep is more (CL29). Turning a golden core's overpower off
  (`EnableAttributeOverpower` false) reads as damage, so the admin menu turns damage off for itself
  (CL10). With a menu open the player can't aim or shoot, on foot or on a horse (CL64, CL65).
  A Down sent 100 ms after a Back is dropped (CL53).
- With nothing open the core runs no thread and resmon shows 0.00 ms; while a shop is open it shows
  the per-frame work.

## Feed

- **Toast** (`0x26E87218390E6729`, struct layout as in v1's `util_toasts.lua`): a toast whose data
  carries `interactionAppId = "shop_menu"` and `interactionAppEntry = "generic_shop"` launches the
  shop by itself when its prompt is used. `FEED_MESSAGE_INTERACTED` never reaches
  `generic_shop_ui_events`, so the script cannot tell which toast opened it.
- **Ticker** (`0xB2920B9760F0F36B` with a `VarString(10, "LITERAL_STRING", text)`) shows a plain
  notice.
- **Not over an open shop** (seen by Senexis in game, 2026-10-22 and 2026-10-23): feed notices
  posted while the shop is open, such as `NativeShop.Notify` (`_UI_FEED_POST_HELP_TEXT`,
  `0x049D5C615BD38BAD`) and toasts, do not show; the game holds them back and shows them once the
  shop closes. Senexis's rule (2026-10-23): feedback for something done in a menu goes in the
  menu (a row result in the tooltip of the row the player used), never a notice. The core posts its own notices only
  once the shop has closed or did not open, and debug mode warns when a resource calls
  `NativeShop.Notify` or `NativeShop.ShowToast` while a shop is open. The game's shop script does
  post its transaction toast (`_UI_FEED_POST_SAMPLE_TOAST_RIGHT`) while the shop is open; whether
  that one shows over the shop was not tested.

## Info cards

The game's info cards (title, description, horse bars, tip) are not part of the shop app. They are
the catalog's flow `shop_browsing_main_flow`, entered at `horse_stats_info_card` or
`info_card_entry_point`, state machine `0xA872702B`, reading the `InfoBox` root (`isVisible`,
`showHorseStats`, `itemLabel`, `itemDescription`, `itemTipText` / `itemRawTipText`).

- A card shows behind an open shop, or alone when the shop is hidden. Closing the flow removes it.
- Wait about 1.5 s after the shop app stops before entering a card: sooner, the horse bars lose
  their titles (`SHOP_HORSE_STAT_SPEED` / `_ACCELERATION`) or vanish, as the shop's flow unloads the
  shared meter template.
- Only `horse_stats_info_card` has a tip line, and its stats block shows whatever `showHorseStats`
  says, so a tip goes on horse cards only and plain cards use `info_card_entry_point`.
- Remove and rebuild the `InfoBox` container before each card, or a plain card shows the last
  horse card's stats.
- The fish card (native-fishing) is the same card at `info_card_entry_point` with the fishing
  state machine `-1295789154`. It shows without the shop app, at the bottom left over the radar,
  on a see-through background, and takes no input. Opening the shop app takes it down and it
  doesn't come back, and the shop's own card doesn't show while it's up (see
  [spec/fishing.md](../spec/fishing.md#known-issue-native-shop)).
- The two info-box scenes of the shop (`CLOTHING_STAT_INFO_BOX`, `HORSE_STAT_INFO_BOX`) read
  `GenericShop.InfoBoxName` (live) and show only while `GenericShop.InfoBoxVisible` is true.
- The weapon inspect card (native-inspect) is its own flow block, `pm_flow_weapon_inspect`, not
  this one. It shows from a resource outside the game's inspection, at the bottom left where the
  radar is, and takes no input. Its meters read floats (see
  [spec/inspect.md](../spec/inspect.md#in-game-answers)).

## Keyboard

The game's onscreen keyboard over the shop:

- The game hides all UI while the keyboard is up, the shop included, and the shop's app stops; it
  runs again by itself after the keyboard closes, so the session must survive the stop.
- The keyboard keeps the menu keys from the shop on PC.
- Text types only filter what can be typed (default `Ab1 .@`; email `Ab1.`; password no dots;
  numeric digits only; alphabet letters and space; gamertag `Ab1`; filename `Ab1 @`). The
  description line is console only: on PC the keyboard shows its title and the field, nothing
  else, so the hints the core passes there ("Letters only", a range) don't show (rows 1).
- The keyboard starts with the default text typed and the cursor after it, so typing adds to it.
- Keys typed into it also reach other resources' key mappings (a chat resource's toggle key fired
  while typing; rows 1).

## Horse icons

The horse cores and bonding icon on horse scenes (`playerInfo.horseInfo`) always show the player's
last ridden horse, and nothing before the first ride. No script way to set them was found: a
spawned horse given every frame, made the owned mount or animal, or ridden for a moment changed
nothing, and `GenericShop` / `playerInfo` containers cannot be read by path.

## Layout limits

The UI stacks panels without making room, so too much data overflows. Native Suite does not block
it (which panels fit depends on the item); it documents the clashes and warns in debug mode.

- A footer with every stat filled on `ITEM_LIST_RPG_STATS`, `ITEM_LIST_WEAPON_STATS` and long lists
  pushes the price and prompts off screen. The recipe footer has room for 4 recipes.
- Pairs that share a spot (set one of each): a stat row's value text and bar; the stepper text and
  its option icon; a text row's new star and sale icon; its right text, saddle icon, tick and add
  icon; a row's lock and rank badge; the coupon quantity and clock.
- The add icon on a text row draws over the right text, but sits right of the tick and saddle
  (they move left of it). A stepper row's own icon sits right of the stepper. Neither icon grays
  out on a disabled row (number badges, numbers 1).

With every field of a scene set at once:

| Scene | Overlaps |
| --- | --- |
| `ITEM_LIST_COLOUR_PALETTE` | the stats cover the palette strip; a long stat label wraps badly |
| `SADDLE_MANAGEMENT` | the stats cover info 2 |
| `ITEM_LIST_WEAPON_STATS`, `MENU_LIST_WEAPON_STATS` | description, info 1/2 and the weather panels cover the weapon bars |
| `MENU_LIST` | the business panel covers the info 1 icon and clashes with the description |
| `ITEM_LIST_RECIPES` | the recipe footer covers the description, info 1 and the weather panels |
| `ITEM_LIST_RPG_STATS` | on the info view, a full list (8 rows) with the description, info 1, info 2 and the warmth pushes the tabs over the title and the footer off screen: the footer text sits in a fixed row, not the stretching one |
| `ITEM_GRID` | the description, info 1, info 2 and the warmth grow up from the footer into the tiles, under the scroller's bottom line (it then crosses a text) |
| `HORSE_MANAGEMENT`, `ITEM_LIST_HORSE_STATS` | none |

## Native pitfalls

Mistakes that cost an in-game round:

- `GetSystemTime()` and `GetGameTimer()` stand still within a frame: around a loop that took
  80 ms both read the same, while `GetNetworkTimeAccurate()` (`0x89023FBBF9200E9F`, a RedM
  global) moved 80 ms (menus 1, MC7). Time code within a frame with the latter.
- Lua integers passed to float natives arrive as garbage (`SetEntityCoords` with whole numbers read
  `-nan` and hung the game): pass `+ 0.0`.
- Some natives the database names have no RedM global (`_SET_ACTIVE_META_PED_COMPONENTS_UPDATED`
  was a nil call); a native called by name for the first time needs an in-game check, else keep it
  by hash. `GetDefaultScriptRendertargetRenderId` does not exist in RedM.
- Every resource runs on one script thread, so draw state set by one leaks into all: a
  `SetTextRenderId` left on a named render target sends every resource's 2D draws there. The
  catalog's stamps set it back to the screen after a frame that set a book target, and do nothing
  otherwise.
- **The screen's render id is 0 in RDR3, and 2D screen draws (`DrawRect`, `DrawSprite`, `Bg`
  text) show only after `SetTextRenderId(screen)` in the same frame.** The game resets the id every
  frame, so setting it once at the start of a thread and then drawing every frame shows nothing;
  set it each frame right before the draws. The id comes from GTA's
  `GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID` (`0x52F0982D7FD156B6`, by hash: no RedM global),
  which exists in RDR3 and returns 0. `NativeLib.Util.SetScreenRenderTarget()` does this (asks once,
  falls back to 0); the admin menu's Show Position and aim inspector, the world states inspector
  and `/demos item` call it (or an inline copy) every frame before drawing. Verified on b1491
  (2026-11-30): a red `DrawRect` after it showed, without it nothing. This was why 2D draws never
  showed in ME10; 3D `DrawLine` needs no screen id, and render-target draws (the catalog's stamps)
  set their own target each frame. Earlier probes failed because they set the id to 1 (GTA's
  value) or only once. With the fix every one shows in game (Menus 2 MR9, Admin menu 3 AD64 and
  AD70, World states 2 WS102), and Show Position keeps drawing over the open catalog and after it
  closes, so the stamps hand the screen back.
- Check how the game's scripts call a native before trusting a signature:
  `REMOVE_NAVMESH_BLOCKING_OBJECT` takes a pointer to the handle; guard zones keep their volumes'
  handles, so remove the zone before its volume.
- Don't pass blobs to natives whose out struct isn't verified (a 64-byte blob to
  `GET_ANIM_SCENE_ENTITY_LOCATION_DATA` corrupted the heap).
- `blob_unpack` returns the value and the next read position: read it into a local before passing
  it to a function with optional parameters.
- A RedM crash dump zip holds the CitizenFX log and a `.dmp`; the crashing thread's name is in the
  dump's thread names stream (`pip install minidump` reads it; there are no game symbols).
- Labels fixed in a scene read empty unless their text block is loaded: the translation overlay's
  poker hands (`translate_minigame`, labels `MGPKR_HELP_HND_*`) need `TextBlockRequest("MGPKR")`,
  which only `poker_sp` does (TR29). Look a label up (`language_lookup`) for its block's name.
- Don't trust `HasStreamedTextureDictLoaded` alone for a name the game may not have: with
  `no_such_cards` the translate page's 5 s wait never timed out (no warning, TR36), so the wait
  evidently ended at once and the overlay launched with cards it can't draw and stayed invisible.
  Check `DoesStreamedTxdExist` first (as `Bind.DoesDictExist` does): it reports `no_such_cards`
  as missing (TR43).
