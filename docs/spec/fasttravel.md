# native-fasttravel

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)).

`native-fasttravel` opens the game's fast travel menu, the side menu Red Dead Online shows at a
fast travel post: "Fast Travel" as the header, a region filter, the destinations with their fares,
the focused one's description, a red bounty line and a footer. Any resource gives the
destinations and decides the rules (train stations, coaches, a teleport menu for staff), and
picking a destination only tells the resource (the menu only shows the UI: the resource charges
the fare and moves the player). No NUI: the game's
own app, filled through its datastore.

Sources: `fast_travel_launcher_flow` (the `FAST_TRAVEL_MENU` app), `fast_travel/fast_travel_mp_flow`
with the scenes `fast_travel/fast_travel_root` and `fast_travel_main`, the row widget
`input3/dynamic_text_and_price`, and the scripts: `net_main_offline` adds the datastore
(`func_2220`), `net_fast_travel_barker` launches the app, writes the rows, reads its events and
moves the player.

## Contents

1. [At a glance](#at-a-glance)
2. [The menu](#the-menu)
3. [Destinations](#destinations)
4. [Regions](#regions)
5. [Picking and traveling](#picking-and-traveling)
6. [Events](#events)
7. [Client API](#client-api)
8. [Config and debug](#config-and-debug)
9. [Core design](#core-design)
10. [The game's data](#the-games-data)
11. [Not in this resource](#not-in-this-resource)
12. [In-game answers](#in-game-answers)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-fasttravel"
client_scripts {
    "@native-lib/client/init.lua",
    "@native-fasttravel/client/api.lua",
    "client/main.lua",
}
```

```lua
CreateThread(function()
    NativeFastTravel.Open({
        destinations = {
            {
                id = "valentine",
                label = NativeFastTravel.GetGameText("STATION_VALENTINE"),
                description = NativeFastTravel.GetGameText("NFT_VALENTINE_DESC"),
                price = 6.5,
                region = "new_hanover",
                position = vector3(-175.067, 640.543, 114.133),
            },
        },
    })
end)

NativeFastTravel.AddEventHandler("select", function(event)
    travelTo(vector3(-175.067, 640.543, 114.133)) -- the example's own fade and move
end)
```

## The menu

| Key | Value | Shows |
| --- | --- | --- |
| `destinations` | a list (below) | The rows, in the order given. Required: with no valid destination the menu doesn't open (`"empty"`) |
| `header` | a text | The header; the game's `NFT_BLIP` ("Fast Travel") by default |
| `regions` | `true` (default), `false`, or a list of `{ id, label, all }` | The filter above the list (below) |
| `region` | a region's id | The region it opens on; the first by default |
| `bounty` | a text | The red line under the description (`TXT_Bounty`) |
| `interrupts` | table or `false` | Over `NativeLib.GetInterrupts()` |

No cash key (UI only, U5): the resource disables a row the player can't afford, with the game's
`NFT_CANT_AFFORD_SHORT` ("You can't afford this route") as its `disabled` text, as the game grays
rows the balance doesn't cover.

`Update(keys)` merges `header`, `destinations` and `bounty` into the open menu (`false` clears
`bounty`); a new list replaces the old one and keeps the focus on its
destination. One menu is open at a time; only its owner can update or close it. A resource that
stops closes its menu (`"stopped"`).

Texts are read when written: strings, numbers, `NativeFastTravel.GetGameText(key)` and the
library's translated texts.

## Destinations

| Key | Value | Shows |
| --- | --- | --- |
| `id` | string or integer, unique | Names it in events. Required |
| `label` | text | The row's text (`dynamic_list_item_raw_text_entry`). Required |
| `description` | text | `TXT_Description` while focused |
| `price` | dollars, 0 or more | The row's `cash_simple` price; `$0.00` when left out |
| `region` | a region's id | Which region lists it |
| `position`, `heading` | `vector3`, degrees | Where picking it takes the player |
| `disabled` | `true` or a text | The row can't be picked (`dynamic_list_item_enabled`); a text is its footer |
| `footer` | text | The footer while focused, in place of "Travel to ..." |
| `data` | anything | Given back in events |

The footer while a destination is focused: a refusal's reason (plain: the footer shows color codes as text), its `footer`, its `disabled`
text, "You can't afford this route", else the game's `NFT_FOOTER` ("Travel to ~1p~.") filled with
its label, as the barker writes it.

## Regions

The game's filter is a `menu_filter` with `uiScreenTabControlBehavior`: left and right send
`TAB_PAGE_INCREMENT` / `TAB_PAGE_DECREMENT` with the hash `FAST_TRAVEL_UI_EVENT_FILTER` on the
`FAST_TRAVEL_MENU` channel, and the script cycles its six categories (`func_130`, `func_213`,
`func_214`) and writes the name to `subHeader`:

| Id | Name (game key) |
| --- | --- |
| `all` | `CAMP_LOCATION_CATEGORY_ALL` |
| `ambarino` | `TITHE_AMBARINO` |
| `lemoyne` | `TITHE_LEMOYNE` |
| `west_elizabeth` | `TITHE_WEST_ELIZABETH` |
| `new_hanover` | `TITHE_NEW_HANOVER` |
| `new_austin` | `TITHE_NEW_AUSTIN` |

A resource can give its own list (`all = true` lists everything) or `false` for none (an empty
`subHeader`, every destination listed). Unlike the game, regions with no destination are skipped
(open question 2). The `region` event says where the player moved.

## Picking and traveling

1. The player picks a row: `ITEM_SELECTED` with our row hash. A disabled row does nothing.
2. `"before"` handlers of `select` run at once; any can refuse with `false` or
   `event:Cancel(reason)`. The owner's reason shows in the footer until the focus moves
   (the feed is hidden behind the menu, so the footer is where the game's side menus say why).
3. Otherwise the menu closes (`close` with `"select"`), `select` is told. That is all: the menu
   never takes money and never moves the player (U6, U13).

The trip is example-fasttravel's: it fades out (`Config.fadeMs`), moves the player (or their
wagon or horse, `Config.withMount`) with `SetEntityCoords`, waits up to `Config.groundWaitMs` for
`HasCollisionLoadedAroundEntity`, then fades in.

Back (`FAST_TRAVEL_UI_EVENT_EXIT`, which the flow's `back` link dispatches) closes it with
`"back"`. The game's script closes the app itself on that event, so we do too.

## Events

Through `NativeLib.Consumers`: the owner always hears its own menu's events, `allResources`
listeners hear every menu's.

| Event | Fields |
| --- | --- |
| `open` | none |
| `close` | `reason` (`select`, `back`, `script`, `interrupt`, `disabled`, `stopped`), `destination` with `select` |
| `focus` | `destination`, `price`, `region`, `data` |
| `region` | `region` |
| `select` | `destination`, `price`, `region`, `data`; also a `"before"` phase |

## Client API

| Call | Does |
| --- | --- |
| `NativeFastTravel.Open(options)` | Opens the menu (from a thread); `true`, or `false` and a reason: `open`, `traveling`, `disabled`, `empty`, `busy`, `options`, `stopped` or an interrupt |
| `NativeFastTravel.Update(keys)` | Merges keys into this resource's open menu |
| `NativeFastTravel.Set(key, value)`, `Set(table)`, `Set<Key>(value)`, `Get(key)`, `Get<Key>()` | The suite's other setter forms (U12) for the menu's keys |
| `NativeFastTravel.GetDestination(id)` | A destination's handle: `Set(key, value)`, `Set(table)`, `Set<Key>(value)`, `Update(table)`, `Get(key)`, `Get<Key>()`; a change sends the list again |
| `NativeFastTravel.Close()` | Closes this resource's menu |
| `NativeFastTravel.IsOpen()` | Whether any menu is open |
| `NativeFastTravel.GetFocused()` | The focused destination, as `focus` describes it |
| `NativeFastTravel.AddEventHandler(name, handler, options)` | Listens; returns a function that stops |
| `NativeFastTravel.GetGameText(key)` | A game text |
| `NativeFastTravel.SetDebug(on)` | Debug mode |

There is no server API: the menu is each player's own.

## Config and debug

`config.lua` has no settings of its own (the trip's `fadeMs`, `groundWaitMs` and `withMount` are
example-fasttravel's); `namespace.lua` gives the library the log name `NativeFastTravel`. It sets the `"menu"` interrupts preset with melee on and the
shop and abilities apps. The interrupts follow the barker: it refuses a player in combat
(`NFT_COMBAT`), and closes for one who dies or walks away; mounted players can use it (it checks
only for passengers).

Convars `native_fasttravel_debug` and `native_fasttravel_trace`, log prefix `[NativeFastTravel]`.
`/native_fasttravel state` prints the owner, destinations, region, focus and bounty.

## Core design

```
native-fasttravel/
  fxmanifest.lua
  config.lua
  client/
    api.lua       consumers' include: NativeFastTravel, events and their dispatcher
    menu.lua      the session: reading options, writing the datastore, the UI events, the loop
    travel.lua    the trip: fade, move, ground, fade in
    bridge.lua    exports behind api.lua, ownership, resource stop
    commands.lua  /native_fasttravel state
```

- **Fields.** Written with `NativeLib.Bind` under `FastTravel`, only when they changed. Rows are
  `FastTravel.Fast_Travel_Location_<n>` containers (as the game names them) inserted into
  `FastTravel.locationList` with the `ft_dynamic_text_and_price` template; a filter change clears
  the list and inserts the rows it shows. A UI event's datastore maps back to the row by its
  container's handle; each row also has the game's `locationArrayIndex`.
- **Loops.** One per-frame loop while the menu is open (`Util.CreateLoop`), none while it's
  closed: the game never opens this menu on RedM by itself, so nothing needs watching.
- **Library.** `Util`, `App`, `Bind`, `Text`, `UiEvents`, `Interrupts` and `Consumers`. One change
  to the library: `Text.FillNumbered` also fills placeholders with a letter after the number
  (`~1p~`, as in `NFT_FOOTER`). The trip stays in this resource: no other suite resource moves
  the player (the shop's train station example does, and examples may repeat code).
- **Tests.** `tests/native-fasttravel/` and `tests/example-fasttravel/`: the fields as the barker
  writes them, prices in cents, disabled rows (with a game text reason), footers, the filter and skipped regions,
  update, a refused pick with its reason, select (which moves nobody), Back,
  interrupts, ownership, the example's commands and stopping.
- **Example.** `[examples]/example-fasttravel`: every train station (the game's names and
  descriptions), fares by distance, cash it checks itself (disabling dearer stations), a bounty, a refused Saint Denis, its own trip on `select` (after a
  stand-in server with `manual`), every event.

## The game's data

`ScriptDatastoreRoot.FastTravel`, as `net_main_offline` adds it:

| Field | Type | Read by |
| --- | --- | --- |
| `header` | string | `fast_travel_root`: `pm_header_item` (RawText) |
| `footer` | string | `fast_travel_root`: the `fast_travel_sp_footer` template (RawText) |
| `subHeader` | string | `fast_travel_main`: `menu_filter` (RawText) |
| `description` | string | `fast_travel_main`: `TXT_Description` (RawText) |
| `bounty` | string | `fast_travel_main`: `TXT_Bounty` (RawText, `COLOR_RED`); the scripts never write it |
| `locationList` | UI item list | `fast_travel_main`: `FAST_TRAVEL_OPTION_LIST` creator, template `ft_dynamic_text_and_price` |
| `subFooter` | string | The barker writes "can't afford" here, but only the SP root reads it |

Each row (`func_330`/`func_337`): `dynamic_list_item_enabled` (the player can afford it),
`_visible`, `_main_color` (`COLOR_WHITE`), `_link` (0), `_event_channel_hash` (`FAST_TRAVEL_MENU`),
`_focus_hash` and `_select_hash` (`42753526`, a hash whose name we don't know; we send our own
`FAST_TRAVEL_UI_EVENT_LOCATION`, since only scripts read it), `_prompt_text` (`IB_TRAVEL`,
"Travel"), `_raw_text_entry` (the label), `_extra_int_field_one_value` and `_two_value` (the price
in cents, which the `cash_dollar_portion` and `cash_cent_portion` conversions split), and
`locationArrayIndex`.

The barker's fares are the catalog fees `FEE_FAST_TRAVEL_01` to `_15`; the destinations and their
regions come from a parsed data file. In RedM the app runs (`StateIsNetworkGameInProgress` picks
the MP flow), but no script fills it: that is this resource.

## Not in this resource

- The fast travel post itself (the `NFT_MENU_OPEN` prompt by the barker): a resource adds its own
  prompt or command and calls `Open`.
- The SP flow (`fast_travel_sp_flow`): RedM is a network game, so the launcher always takes the MP
  flow.
- Coupons and vouchers: a resource shows them with a destination's `footer` (`NFT_VOUCHER_FOOTER`)
  and its own price.

## In-game answers

From the in-game set of 2026-10-28 (FT1-FT26, all pass but two):

1. The app runs in RedM, launched bare or filled; every native it needs is there.
2. Empty regions are skipped, and the filter cycles the rest both ways.
3. "You can't afford this route" shows in the footer, and the row is gray.
4. A disabled row takes focus, and its footer shows its reason (FT9).
5. The plain fade is fine for the core; a longer black is the consumer's to add (FT20).
6. The footer shows color codes as text (FT17), so a refusal's reason is written plain.
7. The filter's "All" (`CAMP_LOCATION_CATEGORY_ALL`) was empty (FT4): it lives in the `CAMP` text
   block, which the menu now loads as it opens.
8. The game's MP menu has no price panel: each row shows its own price (FT26).

Round 2 (2026-10-28, FT27-FT29):

9. "All" was still empty with the `CAMP` block loaded (FT27, FT28). The game's scripts that use
   `CAMP_LOCATION_CATEGORY_ALL` (the player menu, the fast travel barker) load no block for it,
   so it most likely sits in the player menu's `PMNU` block, which Red Dead Online loads as it
   starts. The menu now loads `PMNU` too, and when the key still has no text it shows the game's
   other "All" (`FILTER_ALL`, `WL_FILTER_ALL`, `MP_LOBBY_PLAYERS_ALL`), or "All".
10. A refusal's reason shows plain and correct, in the footer's white (FT29).

Core cleanup run (2026-11-29, CU19, CU21), the trip now in `example-fasttravel`:

11. On foot, `/fasttravel_example` and a pick (Blackwater; the current town is left out of the
    list) closes the menu, fades out, arrives at the station, fades in, and the location bar shows
    the town's name.
12. The command doesn't open the menu again during the trip (CU21). Riding (CU20) is still open.

## Open questions

- The destination rows (`ft_dynamic_text_and_price`) draw their `BACKGROUND_IMAGE` box
  (`SELECTION_BOX_BG_1D` with 2 px margins), which reads as a line between rows; the template
  has no divider. `dynamic_list_item_background_visible` is never written, so the box shows.
  Answered from the scripts: no. `net_fast_travel_barker` (mp) func_282 builds each
  `Fast_Travel_Location_<n>` row with func_337 / func_330 (enabled, visible, color, link, the
  prompt fields, `dynamic_list_item_raw_text_entry` and the two `extra_int_field` values); no
  game script contains `dynamic_list_item_background_visible`, so the game's rows show the box
  too. native-fasttravel matches. Still open: compare `/fasttravel_example` with the game's menu.
