# native-fishing

Status: **built** and tested in game: the in-game test set ran on 2026-11-29
([in-game-results.md](../notes/in-game-results.md)). What it showed is under
[In-game answers](#in-game-answers). The clash with native-shop's menus and cards found in FI10
and FI13 is fixed and passed in game (FI14-FI19, see [native-shop](#native-shop)). Only FI12 (the
game's own fish card) is still open in [testing/fishing.md](../testing/fishing.md).

`native-fishing` shows the game's fish info card: the card Red Dead Online shows while the
player holds a fish just caught, with the catch's weight and name over the fish's description.
The core is UI only: one handle with a key per datastore field, and `Show`/`Hide`, which load
and leave the card's flow block. It catches nothing. `example-fishing` shows catches as Red Dead
Online does.

## The game's UI

- Flow block `shop_browsing_main_flow` (flow id `shop_browsing`), entry point
  `info_card_entry_point` to `info_card_main.info_card`: the scene
  `shops/generic_browsing_host` (fading in and out) with `descriptions/info_box` attached under
  `GenericBrowsing.GRD_GenericBrowsingHost.VB_GenericBrowsingHost`. The same flow holds the
  shop's browsing scenes and the horse stat card (`horse_stats_info_card`).
- `descriptions/info_box` reads, all `PATH_ABSOLUTE` under `ScriptDatastoreRoot.InfoBox`:

  | Field | Bound to | What it does |
  | --- | --- | --- |
  | `isVisible` | the panel's `Visible` | shows the card |
  | `itemLabel` | `RawText` | the title, any string |
  | `itemDescription` | `Text` | the paragraph, a text key |

  The card ends with `SP_Price` (grid row 3), which only instances a `HorizontalDivider`: a
  divider with no text element and no binding, so nothing can fill the space under it (the
  [footer rule](../notes/consistency.md#footers) has no field to set here).

Every field has a key. The `Fishing` container (`BaitCounter.isVisible`, `LureName`,
`LureCount`, `LureTexture`, and the fishing wheel's `put_away_fishingrod_visible`) belongs to
the HUD's bait counter (`hud/fishing_bait_counter`, built in native-hud's
[bait counter](hud.md#bait-counter)) and to the quick select wheel, not to this card.

## The game's scripts

Red Dead Online's `fishing_core` (`func_313`, called while the player holds a caught fish):

1. Unless the pause menu is open: title `VAR_STRING(38, "ITEM_CAUGHT_PUMP", weight, name)`
   (`~1w~ ~2~`, the weight in the player's units, then the fish's `PROVISION_FISH_*` name), or
   `MGFSH_CAUGHT_POI` (`~1w~ poisoned ~2~`) for a poisoned catch; text the fish's
   `PROVISION_*_DESC` key.
2. `_UIFLOWBLOCK_REQUEST(joaat("SHOP_BROWSING_MAIN_FLOW"))`, then
   `_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH("", "InfoBox")` with `isVisible` true,
   `itemLabel` and `itemDescription` (both added as strings).
3. Once loaded: `_UIFLOWBLOCK_ENTER(block, joaat("INFO_CARD_ENTRY_POINT"))` and
   `UI_STATE_MACHINE_CREATE(-1295789154, block)`.
4. On putting the fish away, and while the pause menu is open (`func_20`):
   `UI_STATE_MACHINE_DESTROY(-1295789154)`, `_UIFLOWBLOCK_RELEASE`, and
   `_DATABINDING_REMOVE_DATA_ENTRY` of the container. After the pause menu the card is made
   again.

Story mode's `fishing_core` (`func_565`) fills the same container but launches the app with
`LAUNCH_UIAPP_BY_HASH_WITH_ENTRY(SHOP_BROWSING, INFO_CARD_ENTRY_POINT)` instead.

## The API

- `NativeFishing.GetCard()`: the one handle. `card:Set(key, value)`, `card:Set({ ... })`,
  `card:Update({ ... })`, `card:Get(key)`, `Set<Key>`/`Get<Key>`, `NativeFishing.unset`.
- Keys: `visible` (`isVisible`, default true), `title` (`itemLabel`, a string), `text`
  (`itemDescription`, a text key made with `AddTextEntry`; empty writes none).
- `card:Show()`, `card:Hide()`, `card:IsShown()`, `card:GetHolder()`. Show writes a fresh
  container, requests the flow block, enters the info card and creates the fishing state machine;
  Hide destroys it, releases the flow block and removes the container, as the script does.
  `IsShown` is false while another UI holds the card, and `GetHolder` says what holds it (see
  [native-shop](#native-shop)).
- `NativeFishing.AddEventHandler("start", handler)`. The card has no player actions.
- The last resource to set a key wins; a resource that stops gives its keys back and hides the
  card it showed. When the core restarts, each API of a resource without a hard dependency on it
  gives its keys again and shows the card again if it showed it. A resource with a hard
  dependency (such as `example-fishing`) stops with the core, and RedM doesn't start it again:
  it starts fresh once it's started.
- `Config.flowTimeoutMs`, `Config.yieldTo`, `Config.holdCheckMs`, `Config.resumeDelayMs`.
  `/native_fishing` prints the state: Shown, Shown by, Held by, On screen and every key.

## native-shop

native-shop's cards (`NativeShop.ShowCard`) use the same `InfoBox` container and flow block with
state machine `0xA872702B`, and its menus add `InfoBox` too; native-catalog's item panel enters
the same flow block with `0xA872702B`. The game has one card, so only one shows at a time, and
**the other UI always wins** over the fish card. Shared card code was left out on purpose
(native-shop's card hides the shop menu and writes horse stats; the fish card does neither).

### The clash (FI10, FI13)

With the fish card up (FI13, 2026-11-29):

- Opening a shop menu (`/demos`) took the fish card off the screen at once, while
  `/native_fishing` still said Shown true: the shop's UI app runs the shop browsing host the card
  scene sits in, and native-fishing kept counting its own flow block and state machine as up.
- The shop's Info Card (Cards & Toasts) then showed nothing for its 4 s: the shop hid and came
  back, with no warning in F8. native-shop entered the info card with its own state machine while
  the fishing state machine still ran on the same flow block (in FI10, after `/fish release` had
  destroyed that machine and released the block, the shop's card worked).
- After the shop closed, the fish card never came back and `/native_fishing` still said Shown
  true: nothing put it up again, and native-fishing's flow and machine were stale.

### How they share the card now

- native-lib's `NativeLib.Holds` (`client/holds.lua`, new): a resource takes a named hold
  (`"InfoBox"`) before it puts that piece of the game's UI up and gives it back after. Every
  resource keeps its picture from local events (`native-lib:holdChanged`), which reach every
  resource before `Take` returns; a starting resource asks the others for theirs
  (`native-lib:holdsQuery`), and a stopping resource's holds go.
- native-shop's `Card.Show` takes the `InfoBox` hold (key `card`) before anything else, and
  `Card.Close`, a failed flow load and the core stopping give it back.
- native-fishing steps back (destroys its state machine and releases the flow block, leaving the
  container to the holder) when another resource holds `InfoBox`, or while a UI app or state
  machine of `Config.yieldTo` runs: by default `shop_menu` and `0xA872702B`, so the shop menu and
  native-catalog's item panel count without native-shop's help, and an older native-shop without
  the hold still clears the menu case. It checks every `Config.holdCheckMs` (250 ms) while the card
  is wanted, and at once on a hold. Once nothing holds it for `Config.resumeDelayMs` (1 s, so a
  shop that hid for its card and opens again keeps it away), it enters the card again with a
  fresh container and its keys.
- While held, `IsShown` is false and `GetHolder` names the holder (a resource, `app shop_menu`
  or `state machine 0xA872702B`); `/native_fishing` prints `Held by` and `On screen`. A card shown
  while held waits.
- Backward compatible: both changes are additive. Resources that don't use `NativeLib.Holds` work
  as before; an older native-fishing still clashes with a new native-shop as before, and an
  older `api.lua` copy just lacks `GetHolder`.

Tested in `tests/native-fishing/card_test.lua`, and passed in game (FI14-FI19, see
[In-game answers](#in-game-answers)).

## The example

`example-fishing` catches one of eight fish (named or random) at a random weight in its range,
writes the title as the game words it (with `NativeLib.Format`'s weight, in the player's units)
and its own description, and keeps the card up until the fish is kept or thrown back: its own
**Keep** and **Throw Back** prompts (`NativeLib.Prompts`, on `Config.controls`: `INPUT_ATTACK` and
`INPUT_AIM`), or `/fish keep` and `/fish release`. It takes the card and the prompts down while
the pause menu is open and puts them up again after, as `fishing_core` does. The game's own
prompt labels and controls for a held fish are in `fishing_core` and still to be read (the
example's texts are its own until then).

## In-game answers

From the in-game sets of 2026-11-29 (FI1-FI11, FI13, FI14-FI19):

- The info card shows outside the shop on RedM, entered with the fishing state machine from a
  resource, within a second of `/fish`. It needs no shop text block and no UI app (story mode's
  app route wasn't needed). The first show after restarting the resources took about 2 s.
- It sits at the bottom left of the screen, over the radar. Its background is see-through, so the
  radar and the health, stamina and dead eye core icons show through it; the core icons overlap
  the start of the title.
- It takes no input: walking, looking around and the weapon wheel all work, and the card stays
  on screen over the wheel.
- Hiding takes it down in the next frame, with no fade-out seen. A second show replaces the
  first with no error.
- The weight is written with a space before the unit: **30.9 lb poisoned Muskie**.
- The example takes it down while the pause menu is open and brings back the same catch after.
- It goes as native-fishing stops. Restarting native-fishing also stops `example-fishing`, which
  has a hard dependency on it; once the example is started again it starts fresh, with no card.
- Stopping `example-fishing` takes the card down, with every key on default.
- native-shop's menus and cards didn't work with it (FI10, FI13); with the fix (FI14-FI19, after a
  server restart):
  - Opening a shop menu over the card takes it down; F8 traces "Something else took the card"
    (Held by `app shop_menu`, Was on screen true), and `/native_fishing` says Shown false, Held by
    `app shop_menu`, On screen false, with the keys kept.
  - The shop's Info Card (Winter Coat) and Horse Card (with its bars) show at the bottom left with
    no fish card; F8 traces Held by `native-shop`, then `app shop_menu` as the shop comes back.
  - After the shop closes the card comes back by itself ("The card is free again"), Shown true,
    Held by nothing, On screen true. A card asked for while the shop is open (`/fish bluegill`)
    waits and shows once it closes.
  - The pause menu still takes it down and puts it back; `restart native-shop` with the card up
    leaves it up and not held, with no script error.

Still open (FI12): whether the game's own fish card shows on RedM when fishing for real, how it
compares with ours (place, wording, the weight's space), and what happens when both want the
card.
