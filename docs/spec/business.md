# native-business

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-business` shows the game's Red Dead Online business HUDs, the small panels at the top
right of the screen, and opens the butcher table's [trader menu](#trader-menu) (added
2026-10-25): the **trader**'s materials and goods bars with the production status (the
butcher table at camp), the **camp stew pot**'s quality (the same panel's status line), and the
**moonshiner**'s mash, flavor and bottles. Any resource can show them, with the suite's rules: no
NUI, only the game's own UI files and natives.

Everything below was read from the game's UI file `UI/Screens/hud/mp_hud_generic_root` (the
`VB_TraderUI` and `VB_MoonshineUI` panels) and the decompiled MP scripts that drive them
(`net_camp_manager` for the trader and stew pot, `net_moonshine_manager` for the moonshiner).
femga's `rdr3_discoveries` pages (`databindings/hudcontexts/trader` and `moonshine`, written by
Senexis) were the starting point; where they differ from the game files, the game files win (see
[The game's data](#the-games-data)).

## Contents

1. [At a glance](#at-a-glance)
2. [Why one resource](#why-one-resource)
3. [Concepts](#concepts)
4. [Trader](#trader)
5. [Stew pot](#stew-pot)
6. [Moonshine](#moonshine)
7. [Bars](#bars)
8. [The board object](#the-board-object)
9. [Who owns the board](#who-owns-the-board)
10. [Events](#events)
11. [Trader menu](#trader-menu)
12. [Config and debug](#config-and-debug)
13. [Core design](#core-design)
14. [The game's data](#the-games-data)
15. [Not in this resource](#not-in-this-resource)
16. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-business"
client_script "@native-business/client/api.lua"
```

```lua
local board = NativeBusiness.Show({
    business = "trader",
    materials = { value = 40, maximum = 100, preview = 55 },
    goods = { value = 10, maximum = 100, threshold = 25 },
})

board:Update({ goods = { value = 30 } })
board:Update({ halted = true, materials = { value = 0, low = true } })
board:Hide()
```

## Why one resource

The trader and moonshine HUDs are siblings in one game file, side by side under the same root,
built from the same meters (`mp_trader` bar textures), the same 25/50 threshold divider and the
same cash panel. Both are Red Dead Online businesses run from a camp or a shack, both are status
panels a resource fills from its own data, and the game never shows both at once. One resource
keeps the shared bar code in one place (the suite's DRY rule keeps it out of native-lib, since no
other resource repeats it) and gives integrators one API for "a business's stock on screen".

## Concepts

- **Board**: what a resource shows, one business's panel. `NativeBusiness.Show` gives back a
  board object; its methods change or hide it.
- **Business**: which panel a board is: `"trader"`, `"stewPot"` or `"moonshine"`.
- **One board at a time**: both panels sit in the same top-right spot, so there is one board on
  screen. Showing a board replaces the one on screen, whichever resource showed it, as native-hud
  does with its HUD.
- **Parts**: each business takes a few plain keys (bars, a status, a flavor). Leave a key out to
  keep it as it is (or at its default on Show); `false` sets a bar back to empty and hidden
  markers.
- **HUD context**: each panel shows while the game's HUD context for it is enabled
  (`HUD_CTX_MP_TRADER`, `HUD_CTX_MP_MOONSHINE_BUSINESS`). The resource enables it while a board
  shows and disables it when the board hides. The game hides the panel itself wherever it hides
  the rest of the HUD.
- **Texts**: every text on the panels is the game's own (status lines, flavor names), picked by
  value. There are no texts to give.

## Trader

The butcher table's panel: a materials bar, the production status, and a goods bar. Context
`HUD_CTX_MP_TRADER`, container `Trader_ProgressBars`.

```lua
NativeBusiness.Show({
    business = "trader",
    materials = { value = 40, maximum = 100, preview = 55, low = false },
    halted = false,
    goods = { value = 10, maximum = 100, threshold = 25, low = false },
    showCash = false,
})
```

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `materials` | [bar](#bars) | empty | The materials bar, with the `BUTCHER_TABLE_RAW_MATERIALS` icon. Takes `preview`. |
| `goods` | [bar](#bars) | empty | The goods bar, with the `BUTCHER_TABLE_GOODS` icon. Takes `threshold`. |
| `halted` | boolean | `false` | The status line: the game's "Operational" (`BUTCHER_UI_OPERATIONAL`, white) or "Halted" (`BUTCHER_UI_HALTED`, red, with a red icon). |
| `showCash` | boolean | `false` | Shows the player's cash and gold above the bars (the game's own wallet panel). |

The game's own rules, which a resource may copy: materials turn red (`low`) below 2,500 (its
scale is the game's own maximum), goods turn red when empty, and the preview is what the materials would be after the
pelt or carcass the player holds is added (shown only while the satchel is open). Production halts
when materials run out, goods are full, or Cripps is hurt (the game then posts a help text; a
resource can do the same with its own notice).

## Stew pot

The same panel as the trader, with only its status line: the camp stew's quality. The game shows
it when no trader business runs. Context `HUD_CTX_MP_TRADER`.

```lua
NativeBusiness.Show({ business = "stewPot", quality = "high" })
```

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `quality` | string | `"base"` | `"base"` (red), `"low"`, `"medium"`, `"high"`, `"best"` (yellow icon) or `"daily"` (yellow icon): the game's `STEW_POT_UI_*` lines: Base, Low, Medium, High, Superior and Cripps' Special. |
| `showCash` | boolean | `false` | As for the trader. |

The status line's value (`ProductionOperational`) is 0 halted, 1 operational and 2-7 the stew
qualities; the bars only show for 0 and 1, which is why the stew pot is its own business here.

## Moonshine

The moonshine shack's panel: a mash bar, the flavor (a name, or a flavoring time bar while a
flavor is being added), and a bottles bar. Context `HUD_CTX_MP_MOONSHINE_BUSINESS`, container
`Moonshine_ProgressBars`.

```lua
NativeBusiness.Show({
    business = "moonshine",
    mash = { value = 30, maximum = 50 },
    flavor = "wildCider",
    flavoring = { value = 120, maximum = 600 },
    bottles = { value = 12, maximum = 50, threshold = 50 },
    showCash = false,
})
```

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `mash` | [bar](#bars) | empty | The mash bar, with the still icon (`mp_moonshiner` `MOONSHINER_WORKBENCH_STILL`). |
| `flavor` | string | `"unflavored"` | The flavor's name, from the game's `MSHINE_FLAVOR_*` texts: `unflavored`, `agaritaSunrise`, `appleBerryCrumb`, `berryCobbler`, `berryMint`, `evergreen`, `poisonPoppys`, `spicedIsland`, `tropicalPunch`, `wildCider`, `wildCreek`. |
| `flavoring` | [bar](#bars) or `false` | `false` | The flavoring time bar. While it is set, it shows in the flavor name's place; `false` shows the name. |
| `bottles` | [bar](#bars) | empty | The bottles bar, with the moonshine icon. Takes `threshold`. |
| `showCash` | boolean | `false` | As for the trader. |

`NativeBusiness.GetFlavors()` lists the flavor names in the game's order.

## Bars

Every bar is a table:

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `value` | integer | `0` | How full it is, from 0 to `maximum`. |
| `maximum` | integer | `100` | The full bar's value. |
| `low` | boolean | `false` | Shows the bar and its icon red, as the game does for low stock. |
| `preview` | integer | none | Trader materials only: a fainter bar behind the value, up to this value, for "what it will be". |
| `threshold` | `25` or `50` | none | Goods and bottles only: a divider at 25% or 50% of the bar, the game's delivery sizes. |

`board:Update` merges a bar's keys: `{ goods = { value = 30 } }` keeps the goods' maximum, color
and threshold. `goods = false` sets the bar back to its defaults. Values are rounded and clamped
to `0..maximum`; a key of the wrong kind or a threshold the game can't place is left out, with a
warning in debug mode.

## The board object

| Call | What it does |
| --- | --- |
| `NativeBusiness.Show(definition)` | Shows a board, replacing the one on screen. Returns the board, or nil when the definition has no known business. |
| `NativeBusiness.Hide()` | Hides the board this resource showed. Another resource's board stays. |
| `NativeBusiness.IsShown()` | Whether any board is on screen. |
| `NativeBusiness.GetFlavors()` | The moonshine flavor names, in the game's order. |
| `board:Update(parts)` | Merges keys into the board. Keys the business doesn't take are left out (debug warning). |
| `board:Set(key, value)`, `board:Set(table)`, `board:Set<Key>(value)` | The same as `board:Update` for one key or several (U12). |
| `board:Get(key)`, `board:Get<Key>()` | A copy of one key as the board has it; `Get("business")` names the business. |
| `board:SetBar(name, bar)` | Merges keys into one bar: `board:SetBar("goods", { value = 30 })`. |
| `board:Hide()` | Hides the board. |
| `board:IsShown()` | Whether this board is the one on screen. |

Once a board is hidden or replaced, its methods do nothing and return `false`.

## Who owns the board

As with native-hud: a board belongs to the resource that showed it. Another resource's `Show`
replaces it (with `native-business:replaced`), `NativeBusiness.Hide` only hides the caller's own,
and a resource's board goes when the resource stops.

## Events

Local client events:

| Event | Arguments | When |
| --- | --- | --- |
| `native-business:shown` | `resource`, `business` | A board showed. |
| `native-business:hidden` | `resource` | A board was hidden. |
| `native-business:replaced` | `resource`, `byResource` | A resource's board was replaced by another's. |

## Trader menu

The butcher table's own menu: the game's `TRADER` app (`trader_launcher_flow`, flow block
`tradermenu_main`, scene `sidemenus/trader/sidemenu_trader` with the `trader_item` rows), which
Red Dead Online opens from `shop_camp_butchertable`. A side menu with three rows (materials,
production, goods), an info panel with the delivery's stats and a price under it, and a footer
line.

**Why here and not its own resource:** it is the same trader business as the trader board, with
the same materials, goods and production, and the game shows both at the table. One resource
keeps the business's shape in one place, and `board = true` shows the board beside the menu from
the same parts. Nothing in it is repeated by another resource, so nothing goes to native-lib.

```lua
local menu, err = NativeBusiness.OpenTrader({
    materials = { value = 20, maximum = 100 },
    production = { halted = true, supplies = { cash = 2, was = 2.5 } },
    goods = { value = 40, maximum = 100 },
    delivery = { wagon = "medium", payout = { ["local"] = 16, distant = 28 }, worth = 16 },
    board = true,
}, {
    onAction = function(action, details) end, -- "donate", "orderSupplies", "resupply", "deliver"
    onFocus = function(row) end,              -- "materials", "production", "goods"
    onDistance = function(distance) end,      -- "local", "distant"
    onClose = function(event) end,            -- { reason, shown }
})
menu:Update({ goods = { value = 10 } })
menu:Close()
```

| Part | Keys |
| --- | --- |
| `materials` | `value`, `maximum` (100), `status` (text), `donate` (boolean) |
| `production` | `halted`, `status`, `supplies` (a price: `cash` or `gold`, `was`, `canBuy`), `missions` (boolean) |
| `goods` | `value`, `maximum`, `status`, `deliver` (boolean) |
| `delivery` | `wagon` (`"small"`/`"medium"`/`"large"`), `capacity` (25/50/100 by wagon), `amount` (goods up to the capacity), `payout` and `worth` (dollars, or `{ local, distant }`) |
| `info` | `materials`, `production`, `goods`: the info panel's line per row |
| top level | `leader` (true), `locked` (false), `footer` (text or `{ text, color }`), `board` (false) |

Parts merge key by key, `false` resets. Prices are dollars, as in native-shop. Without texts of
its own, the menu follows the game's script exactly:

- Rows: materials read "Empty" (0) or "Low" (<= 25%) in red, else "Plentiful"; production
  "Operational" or "Halted" (red) with a bar of 1 or 0; goods `TRADER_GOODS_AMOUNT` ("value/max").
- Prompts: Donate is on below full materials; Order Supplies while halted with a price and
  `canBuy`; the resupply mission while halted; deliveries with goods, as the `leader`, unlocked.
- Focused row: materials show `TRADER_MATERIALS_INFO` and no price, footer
  `TRADER_MATERIALS_FOOTER_LOW` (red) or `_PLENT`; production shows `TRADER_PRODUCTION_RS1` and,
  while halted, the price `TRADER_PRODUCTION_QUICK`, footer `TRADER_PRODUCTION_NOACTION` while
  operational; goods show the stats, the price `TRADER_PRODUCTION_L_DELIVERY`/`D_DELIVERY` (the
  payout) and the footer `TRADER_GOODS_LOW_RISK`/`HIGH_RISK`, or `TRADER_GOODS_ONLY_LEADER`.
  `locked` makes it red `TRADER_ON_MISSION`.
- `"resupply"` and `"deliver"` close the menu (the game closes it to start the mission or the
  delivery); `"donate"` and `"orderSupplies"` keep it open. Donate opens the game's satchel over
  the menu by itself (the scene's selectable follows the flow's `to_satchel` link).
- The delivery distance is the scene's own picker (`dataContext`, an int 0/1 that wraps), so the
  menu always opens on local; there is no key to set it, only `onDistance` to hear it.

One menu at a time, whoever opened it (`"busy"` otherwise); it belongs to its opener, closes when
that resource stops, and closes for the suite's interrupts (`NativeLib.GetInterrupts()`, now the menu's;
the boards still read none). The menu never changes the business: the resource answers
`onAction` and calls `menu:Update`.

### The menu's data

Written by `shop_camp_butchertable` (`func_316` builds it, `func_767`, `func_1237`-`func_1239`
fill it per focused row) and read by the scene `sidemenus/trader/sidemenu_trader` (screen
`pm_mp_trader`, root `TRADER_HELPER`), which Senexis copied in on 2026-10-25. The scene fixes the
header (`TRADER_HEADER`, `TRADER_SUBHEADER`), each row's title (`TRADER_MATERIALS`,
`TRADER_PRODUCTION`, `TRADER_GOODS`) and icon (`toast_mp_roles` `BUTCHER_TABLE_*`), and the
prompts: Donate (accept, `TRADER_DONATE`), Order Supplies (menu option hold,
`TRADER_RESUPPLY_QUICK`), resupply mission (accept hold, `TRADER_RESUPPLY_MISSION`), the distance
picker (left/right, `TRADER_DELIVERY_LOCATION`) and the delivery (accept hold, its hint from
`deliveryHintText`).

| Field | Type | Written as |
| --- | --- | --- |
| `TraderMenu.Materials.Description` / `.Production.` / `.Goods.` | string | the row's line as text (RawText in `trader_item`; the script colors it with `COLOR_STRING`) |
| `*.Progress` | float | 0..1 (production: 1 with supplies, else 0) |
| `Materials.enabled`, `Goods.enabled` | bool | the row's Enabled (`trader_item`), which turns its prompts off |
| `Production.quickResupplyEnabled`, `.missionResupplyEnabled` | bool | the two production prompts' StartEnabled |
| `Goods.deliveryHintText` | string | the delivery prompt's HintText, a text key: `TRADER_DONATE_LOCAL` / `TRADER_DONATE_DISTANT` |
| `Info.Description` | string | a text key (Text in the scene: `TRADER_MATERIALS_INFO`, `TRADER_PRODUCTION_RS1`) |
| `Info.ShowDeliveryStats` | bool | the goods row's stats in place of the line |
| `Info.TotalGoods`, `.WagonSize`, `.WagonCapacity`, `.DeliveryAmount` | string | text (RawText in `stat_text`: `CASH_STRING`, `TRADER_WAGON_*`, numbers) |
| `Info.Price.purchaseLabel` | string | text (RawText in `shop_footer_price`) |
| `Info.Price.purchasePrice`, `.purchaseModifiedPrice` | int | cents; the script writes -1 for a reward voucher |
| `Info.Price.canBuy`, `.isGoldPrice`, `.visible`, `.modifiedPriceVisible`, `.modifiedPriceGold` | bool | the price panel |
| `TraderMenu.footer_tooltip_text` | string | text (RawText in `sidemenu_pm`'s footer) |
| `TraderMenu.footer_tooltip_color` | hash | `COLOR_RED` / `COLOR_WHITE` |

Events, on channel `TRADER_MENU` (the third field, the event's hash; the scene names them):

| Hash | Name | The game |
| --- | --- | --- |
| -1109607627 | `FOCUS_MATERIALS` | focus row 0 |
| -1754437828 | `FOCUS_PRODUCTION` | focus row 1 |
| -2128702899 | `FOCUS_GOODS` | focus row 2 |
| -626027330 | `DONATE_MATERIALS` | goes to the satchel (the flow's `to_satchel` link launches `satchel` at entry `shop`) |
| 434955613 | `DONATE_QUICK_RESUPPLY` | buys supplies |
| -1558059417 | `DONATE_RESUPPLY_MISSSION` (three S, as the scene spells it) | starts a resupply mission and closes the menu (confirmed in game) |
| 957511953 | `TOGGLE_LOCAL_DELIVERY` | local delivery picked (picker value 0) |
| -141383195 | `TOGGLE_DISTANT_DELIVERY` | distant delivery picked (picker value 1) |
| -1089204733 | `START_LOCAL_DELIVERY` | starts it and closes the menu (the prompt's event follows the picker) |
| 2084330622 | `START_DISTANT_DELIVERY` | starts it and closes the menu |

The generic shop's `menu_list` carries a copy of this info panel (`GenericShop.Scene.Business`,
with the materials/production/goods icons and these stats), which native-shop already writes as
its `business` detail.

## Config and debug

`native-business/client/config.lua` holds the trader menu's `showTimeoutMs` and
`notifyDurationMs`, and the settings every suite resource lists for native-lib (slow warnings,
watch interval, launch wait, units, interrupts). The interrupts are the trader menu's: the board
is information and reads none, since the game hides it where it hides the HUD.
`set native_business_debug 1` turns on the warnings, `set native_business_trace 1` the trace.
`/native_business state` prints the board on screen and the trader menu.

## Core design

- `client/api.lua`: the consumer API; plain tables only cross to the core.
- `client/businesses.lua`: each business's context, container and keys, and the enums for stew
  qualities and flavors (`client/enums/`).
- `client/state.lua`: the one board on screen, checking and merging parts.
- `client/render.lua`: writes the fields with `NativeLib.Bind`, which skips unchanged values, so
  an update writes only what changed. Nothing runs while no board shows, and nothing runs per
  frame while one does.
- `client/trader_menu.lua`: the trader menu: merging its parts, working out the game's texts and
  rules (`TraderMenu.GetView`), writing the fields, the board beside it, the events and closing.
- `client/bridge.lua`: the exports, ownership and resource stop.
- `client/commands.lua`: `/native_business state`.

## The game's data

Trader (`Trader_ProgressBars`, written by `net_camp_manager`):

| Field | Type | Read by the UI as |
| --- | --- | --- |
| `TraderMaterialsValue` | int | The materials meter's value. |
| `TraderMaterialsDeltaValue` | int | The background meter's value (the preview; the game writes the total after the held item, or 0). |
| `TraderMaterialsMaximum` | int | Both meters' maximum. |
| `TraderMaterialsColorID` | int | 0 red (fill `COLOR_REDLIGHT`, track `COLOR_REDDARK`, icon `COLOR_RED`), 1 normal. |
| `ProductionOperational` | int | 0 halted, 1 operational, 2-7 stew pot base/low/medium/high/best/daily. Bars show while <= 1. |
| `TraderGoodsValue`, `TraderGoodsMaximum` | int | The goods meter. |
| `TraderGoodsColorID` | int | 0 red, 1 normal. |
| `TraderGoodsThresholdValue` | int | The divider: 25 at 40 px, 50 at 81 px, 100 hidden. |
| `TraderGoodsShowCash` | bool | The cash panel (`playerInfo.wallet` cash and gold). |

The femga page names this container `Moonshine_ProgressBars`; the UI and the game's script both
use `Trader_ProgressBars`.

Moonshine (`Moonshine_ProgressBars`, written by `net_moonshine_manager`):

| Field | Type | Read by the UI as |
| --- | --- | --- |
| `MoonshineMashValue`, `MoonshineMashMaximum` | int | The mash meter (its background meter reads only the maximum). |
| `MoonshineMashColorID` | int | 0 red, 1 normal. |
| `MoonshineFlavor` | int | 0-10, the flavor name's text. |
| `MoonshineFlavorTimeMeterShowLabel` | bool | true shows the flavor name, false the flavoring meter. |
| `FlavoringTimeMeterValue`, `FlavoringTimeMeterMaximum` | int | The flavoring meter (the game adds the maximum as 600). |
| `FlavoringTimeMeterFillColorID`, `FlavoringTimeMeterTrackColorID` | int | 0 red, 1 normal; the game's script never writes them. |
| `MoonshineBottlesValue`, `MoonshineBottlesMaximum` | int | The bottles meter. |
| `MoonshineBottlesColorID` | int | 0 red, 1 normal. |
| `MoonshineBottlesThresholdValue` | int | As the trader's goods threshold (femga's page says 0 or 1; the UI places 25 and 50 and hides 100, and the script writes 100). |
| `MoonshineShowCash` | bool | The cash panel. |

When the game enables `HUD_CTX_MP_TRADER` it also disables `HUD_CTX_GOLD_CURRENCY_CHANGE` (the
gold change popup). This resource doesn't, since another resource may want it (see
[Open questions](#open-questions)).

## Not in this resource

- The businesses themselves (stock, production timers, deliveries, Cripps): a resource keeps its
  own data and shows it here.
- Help texts and notices ("Production halted. Materials required"): native-lib's feed or the
  resource's own notice.
- The wallet's values: the cash panel shows the game's own `playerInfo.wallet`.

## In-game answers

From the in-game set of 2026-10-28 (BU1-BU33):

- The panels show with their HUD context alone, hide in the pause menu and stay with the satchel.
- The cash panel shows zeros, and writing `playerInfo.wallet` ourselves changes nothing: RedM
  doesn't fill the wallet and no script can (BU17, BU18).
- `preview` sits behind the materials bar, so only a preview above the value shows (BU7).
- The divider only has the game's two places, 25 and 50 (BU8: 75 showed at 50).
- The moonshiner's mash fill stays white when low; only its background and icon turn red, as the
  game's converter maps both colors to white for the fill (BU14).
- The stew pot's status lines (`STEW_POT_UI_*`) showed no text (BU9-BU12): they are in the `CAMP`
  text block, which a stew board loads.
- The trader menu's title is the game's "Cripps Trading Co." with "Finest Animal Goods"; the
  board's middle row is the status. The divider above the price is part of the menu's layout, so it
  shows without a price too (BU22).
- The menu's price struck the price paid and showed the full price plain (BU23), and a gold price
  shows whole bars (BU32: 250 showed as 250 gold). The menu writes its price with the
  library's price footer (`Details.WritePrice`), as the shop does.
- Donate opens the satchel over the menu, which hides the menu and the board; the satchel lists
  nothing there, as its shop inventory isn't loaded (BU26).

Round 2 (2026-10-28, BU34-BU38):

- The trader menu's price is right: $2.00 with $2.50 struck through, and a lone price alone.
- The stew lines still had no text with the `CAMP` block loaded, and no script of the game uses the
  `STEW_POT_UI_*` keys, so RedM most likely has no text for them. native-business now gives every
  such line its own text under the game's key (`AddTextEntry`), with a debug warning.

Round 3 (2026-10-28, BU39-BU41):

- The stew lines show their text, but only from the second board on. The panel reads a line's
  text when its status field changes, and writing the same status again after the texts loaded
  changed nothing. native-business now writes another stew status for a frame, then the board's
  own, and also loads the `GCMP` block, which the game's camp script (`net_camp.c`) loads.

Round 4 (2026-10-29, BU42-BU44):

- Every stew line shows its text on the first board, and F8 warns of no missing text: RedM has them
  all once `GCMP` loads. The lines read Base, Low, Medium, High, Superior and Cripps' Special.
  native-business has no texts of its own for them (it has no `locales` folder).

## Dividers

The trader menu (`sidemenus/trader/sidemenu_trader`) stacks, top to bottom: the list's bottom
line, `GRD_INFO` (the icons or the stats in row 0, the description in row 1, an unbound
`HorizontalDivider` over the `shop_footer_price` in row 2), then the frame's unbound footer
divider. Modeled in `tests/support/dividers.lua` (`Dividers.TRADER`):

- Goods (stats and price) and Production (description and price): one line between each
  block; the stat lines (`shop_stat_text`) draw no line of their own.
- Materials, which has no price: `GRD_INFO`'s divider sits on the footer divider, as the screen
  is written (neither has a binding). The game's butcher table does the same:
  `shop_camp_butchertable` (mp) func_767 writes `Info.Price.visible` false for Materials;
  func_1238 shows Production's price only while a quick resupply is offered (func_1847) and
  func_1239 Goods' only while there are goods (func_774 > 0), so those stack too otherwise.
- Needs in-game check: `/traderdemo`, focus Goods. The owner saw two stacked lines between the
  stat lines and "Local Delivery Value"; the UI files place one there, so dump the attached
  screens (another screen or the list's bottom line drawn there?) and compare with the game's
  butcher table.

## Open questions

1. Should a board disable `HUD_CTX_GOLD_CURRENCY_CHANGE` while it shows, as the game does?
2. A server API (`ShowFor` a player), as native-shop has, for businesses whose data lives on the
   server?
3. Names: `native-business`, `board`, `stewPot`, `halted`, `preview`, `low`?
