# Consistency rules

How every demo and example uses the core's features, so each feature is written the same way
everywhere. Set with Senexis on 2026-10-23 for the demo restructure (plan:
[Demo menu restructure plan](https://claude.ai/artifact/LwsiPQM6sJWA1HtvBihuZc)). The integration
tests (`tests/integration/demos_test.lua`, `tests/integration/examples_*_test.lua`) check the
rules a check can catch.

## Prices

- **A priced row uses the inventory style's price field.** It shows the price on the row while
  the footer shows it in the scene. `rightText` is for information or a last resort, never for a
  price, and a price is never copied into a row's `text` either.
- **The core picks it.** `State.GetStyle` already turns options, range and toggle rows into
  steppers, palette rows into palettes and grid rows into tiles. A row with a price and no style
  of its own (and no menu style) becomes an inventory row, but only when every key it uses is one
  the inventory row draws: label, enabled, price, locked, owned, equipped, slot, rank, sale, new.
  Quantity, the slider and every details panel work on any style.
- **Not blindly.** The inventory row has no stepper, right text, icon or saddle. A priced row with
  options, range, toggle, palette, input, `rightText`, `icon` or `onHorse` keeps its style and its
  price shows in the footer only. Tiles, hair, coupon and business rows keep their style too.
- **Debug warnings:** a priced row whose own style is text although the inventory row could draw
  it, and a dollar amount in `rightText` or `text`.

## Buying

- **Held, never confirmed.** The core holds Select on a priced row when the total (quantity
  included) is over $25 (`Config.holdToBuyOverCash`) or the price is in gold. A row's own
  `prompts.select.hold` wins. NativeShop.Confirm is for actions that are not purchases (the admin
  menu's ban, kick and delete).
- **Gold conversion is the core's.** A cash price can be converted to gold; a gold-only price can
  never be converted to cash. Over $25 (`Config.convertOverCash`, always when the item sets both
  amounts) Toggle reads Use Gold (the game's SHOP_USE_GOLD) and switches the price to gold, then
  reads Use Cash to switch back. Gold is cash divided by the
  rate, rounded up to the precision the game shows; the rate is $25 to 1 gold
  (`Config.dollarsPerGold`) unless the item sets `price.dollarsPerGold`. An item may set both
  amounts (`price = { cash = 40, gold = 1.5 }`) and the prompt switches between them.
  `convert = false` turns it off, and so does a row or menu that handles Toggle or sets its
  prompt. The row, footer and hold follow the currency picked, and every row event gets
  `event.currency` ("cash" or "gold") and `event.amount` (the total in that currency).

## Features

| Feature | Rule |
| --- | --- |
| Row results | A handler says what it did with `item:ShowResult` (white on success, red on failure); no tooltip writes for this |
| In-menu feedback | Anything the player did in a menu is answered in the menu (a row result in the tooltip of the row the player used), never with NativeShop.Notify or a toast: the game shows feed notices only once the shop closes. Notify is for what happens outside the shop or after the script closed it |
| Value rows | On/off is a `toggle`, a number a `range`, typed text an `input`; no Off/On `options` |
| Bound rows | State shown on several rows lives in a store (NativeShop.CreateStore) and rows bind to it, instead of UpdateItems loops |
| Refresh | Polling uses `refreshEvery`, `store:Poll` or `refreshOn`; never an own thread or onTick for it |
| Text formats | Money, distances, times and counts use NativeShop.Format* and plural texts; no `"$%.2f"` or `"%d s"` |
| Checks | A row that can't be used is disabled with a `reason` |
| Cooldowns | A row or prompt that works only every so often uses `cooldown` (or `item:StartCooldown`), not a timer that toggles `enabled`; the server's limit stays a `rateLimit` |
| Busy | Work that takes a while uses the busy state, not its own flag: a wait nothing else may interrupt keeps the default busy menu; work that belongs to one row (cooking, packing, a timer) uses `busy = "item"` or `item:StartBusy` with `durationMs`, so progress and Cancel show on the row; no `enabled = false` or "Working..." labels for it |
| Dialogs | Non-purchase confirmations use NativeShop.Confirm or Ask; picking from a list uses menu:Pick |
| Server actions | What the server decides uses `serverAction` or NativeShop.Request with a registered callback (with `ace`, `rateLimit`, `audit` where they fit) |
| Kept rows & counts | A builder that asks the server for rows that rarely change uses `cache`, and a row whose menu is slow to build uses `prefetch`; a row that shows how many rows its menu has uses `count`, not a right text counted by hand, unless the number comes from data the menu has not built yet |
| Server menus | A menu that only the server needs (a vote, a reward, a server-side panel) is sent with NativeShop.OpenFor or PickFor, with no client script for it |
| Open options | Every example opens with `{ allowWalking = true, orbitCamera = true }` |

## Commands

One command per resource, named after it without `base-` or `example-` (words joined with
underscores); everything else is a subcommand. Every resource registers it with the core's
`NativeShop.RegisterCommand(name, { help, run, subcommands = { [name] = { help, args, run } } })`,
which adds the chat suggestions and a `help` subcommand, so no resource writes that by hand.

| Resource | Commands |
| --- | --- |
| native-shop | `/native_shop state` |
| base-demos | `/demos [menu id]`, `/demos card [horse]`, `/demos item <item>`, `/demos pick`, `/demos server`, `/demos disable [reason]`, `/demos enable` |
| Stores | `/general_store`, `/gunsmith`, `/stables`, `/tailor`, `/train_station`, `/moonshiner` |
| world states | `/world_states` |
| example-catalog | `/catalog_example [counter, shopkeeper] [section]` |
| admin menu | `/admin_menu` (`noclip`, `freecam`, `inspect` subcommands); `/report` and `/staff` stay short for players |

Subcommand names never match a demo menu id. Menu ids may be renamed freely; tests and docs follow.

Commands for internal testing are named `/test_...` and are removed once that testing is done
(Senexis 2026-10-23). Inventory of the commands that existed then:

| Command | Decision |
| --- | --- |
| `native_shop_state` | A documented debugging aid for integrators (docs site Debugging page): kept as `/native_shop state` |
| `shopdemo_debug` | Removed: the demos' Settings menu turns debug warnings on and off |
| `gunsmith_layout` | Removed: a research tool for building the gunsmith, not part of the example |
| `shopdemo_card`, `_catalog`, `_catalog_counter`, `_item`, `_pick`, `_disable`, `_enable` | Demos of core features: kept as `/demos` subcommands |
| Admin `noclip`, `freecam`, `inspect`, `report`, `staff` | Features of the admin menu: kept |

## Demo index

Four groups of three to five demos, then Examples, Settings, About:

| Group | Demos |
| --- | --- |
| Layout | Scenes, Panels, Row Styles, Tabs |
| Rows | Prompts, Value Rows (with the keyboard), Checks & Results (with server actions & server menus), Sale & New, Texts & Formats |
| Menus | Navigation, Steps & Dialogs, Events (with before events), Cards & Toasts, Catalog |
| Lists & Data | Search, Sort & Filter, Live & Bound, Built Lists (runtime menus, list states, presets & feeds) |

Scenes, panels and short row styles use control rows (steppers, toggles, ranges) that write one
shared sample store, with every row's panel keys bound to it, so the page shows the combined
result whatever row has focus. Tall row styles and tiles can't share a list with short rows (the
list jumps to the top), so their sample rows change in place with prompts.

## Core gaps found by the admin menu

What the admin menu had to work around while moving onto the new features; candidates for core
follow-ups, not rules:

- `store:Poll` reads can't wait, so a poll can't ask the server itself. The admin menu's polls
  start a `NativeShop.Request` in a thread and return the value the store already has; the answer
  lands a poll later. A poll whose read may yield (or a `pollServer` helper) would remove that.
- An `input` row doesn't run `onChange` when the same text is typed again, so a repeatable action
  that asks for text (a message, a reason) stays a plain row that opens the keyboard on select.
- Bound keys and `opens` get no `context`: a row that opens a menu for one player uses `onSelect`
  with `NativeShop.GoTo(id, { context })`, and a menu's title per player is set in `onEnter`.
- A `serverAction` row shows the callback's text but drops the values after it, so actions whose
  answer carries new data for the store (claim, close, unban) call `NativeShop.Request` from
  `onSelect` and write the data themselves.
- A `toggle` whose state the server decides binds to the store and is set back when the callback
  says no; the next poll corrects it either way.

## In-game tests

Pending test sets live in `docs/testing/` as one flat folder: a README that indexes every open
set, and one file per set or category (a run past 100 checks is split by category). Each set
lists only the steps still open; answered steps are logged in
[in-game-results.md](in-game-results.md) and dropped from the set, and a finished set is deleted.

## Footers

- **Always set in demos and examples.** Every page, tab and focused item a demo or example shows
  has footer text. The game draws the footer's divider whatever the text, so an empty footer
  leaves a divider over nothing (seen on the weapon locker's All tab, 2026-12-01). Use the
  game's own footer text where one exists (a count, a hint, the reason a prompt is off),
  otherwise a short line of the example's own.
- **No footer text on the stats screen's first two pages.** The Player page
  (`PROGRESS_PLAYER_MP_INDEX`) and the cards page (`PLAYER_MP_SKILLS`) draw `IMGFooterRule` as
  their grid's last row with no text element under it, so the game shows the divider alone there;
  nothing can fill it. Each card's own `footerText` (`pause_info_panel_list`) has no divider.
- **No footer text on the fish info card.** `descriptions/info_box` (native-fishing, and
  native-shop's info card) ends with `SP_Price`, a bare `HorizontalDivider` with no text element
  or binding, so the game shows the divider alone there; nothing can fill it.
- **Docs screenshots never show an empty footer.** A shot with a UI bug in it is not used.

## Example resources

What each store and the world states example did by hand when the rules were set, and what
replaces it (the example-consistency PR). The examples take the rules where their data fits; no
new features or menus are added to them. The admin menu has its own PR.

| Resource | Found | Becomes |
| --- | --- | --- |
| General store | `"$%.2f"` money and `"%d"` counts in tooltips and reasons; its own hold rule (`Config.holdToBuyFrom`); a `refreshRows` loop over `UpdateItems` after every purchase; no row result after buying | A store holds the wallet, stock and quantities, and every row's keys are bound to it; FormatMoney; plural texts for "Buy 3x" and "Bought 3x"; Buy shows a row result; the core's hold rule |
| Gunsmith | Weapon rows with no price on the row; `hold = true` on every Buy; no row results; `/gunsmith_layout` | Rows show the game's price on the row (inventory); the core's hold rule; Buy, Remove and Clean show row results; one command, `/gunsmith` |
| Stables | Horses as text rows (the price only in the footer); `hold = true` on cash horses too; provisions count with `"Bought: %d"` in the tooltip | Horses on the inventory style (horse stats work on any style); the core holds the gold horse and the cash horses over $25; plural "Bought" text; row results |
| Tailor | Style rows with no price; no row results | Style rows carry the colors' price (shown in the footer, as their icon keeps the text style); Buy and Wear show row results |
| Train station | Its own distance formatting and `"$%g"`; the distance in `rightText`, so the fare only showed in the footer; an `onTick` thread that patched and sorted every row | The fare on the row (inventory style); the distance in the tooltip with FormatDistance; `refreshEvery = 1000` runs the builder, which sorts nearest first |
| Moonshiner | An `onTick` that patched three rows each second; `"%d s"`, `"%d%%"` and `"$%.2f"`-style texts; `"%d/%d Bottles"`; an `onEnter` loop that enabled the mash rows | The business state in a store with bound rows and a `Poll` of the game timer; FormatDuration, FormatPercent and FormatMoney; plural texts; coupon rows keep their style (their price stays in the footer) |
| World states | Six `TriggerServerEvent` request events with an own ace check and no answer; seven manual `Refresh` calls after changes; an `onTick` for Status and Clashes; `"%d"` counts; Inspector layers and modes as Select rows with On/Off right text; distances as `"%d m"` | Server callbacks (`set`, `piece`, `unlock`, `reset`, `mode` with `ace`, `rateLimit` and `audit`; `sync` for everyone) through `serverAction` and NativeShop.Request; the broadcasts stay events, and the menus refresh with `refreshOn`; a store with polls for Status and Clashes; plural texts; Inspector layers as toggle rows and its modes as option rows; FormatDistance |

World state entries stay Select rows (Enable/Disable, Apply on an options list) rather than
toggles: the value is the server's, so the row shows what the server applied, not what the player
stepped to, and Senexis chose lists with a tick over steppers for entries with options.

## Spellings aligned

API values that were in British spelling, made American in the core cleanup (2026-10-31). Any new
one found goes in this table.

| Where | Was | Now |
| --- | --- | --- |
| native-shop keyboard status (`NativeShop.ShowKeyboard`) | `"cancelled"` | `"canceled"`, as native-satchel returns it |
| native-translate page layout | `"catalogue"` | `"catalog"` (the game's own entry stays `CATALOGUE`) |
