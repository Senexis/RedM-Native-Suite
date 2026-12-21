# native-shelf

Status: **tested** (plan A). The game's store shelves react on RedM once a script answers their
prompt requests. `native-shelf` is that script, with `example-shelf`. The in-game probe that
decided the plan is under [What the probe found](#what-the-probe-found).

`native-shelf` drives the game's **store shelf browsing**. The player walks up to a shelf good,
sees its prompts (Browse, Examine and Buy with the price, or Steal, or Take), picks it up, can
examine it on the detailed card (name, description, effect icons, ammo line, price footer), then
buys, steals, takes or puts it back. This is the `SHOP_BROWSING` app's `default_entry_point`.

Read from the game's UI files (`shop_browsing_main_flow`, the `shops/shop_browsing_simple` and
`shops/shop_browsing_detailed` scenes, `sidemenu/shops/shop_footer_price`) and the decompiled
scripts (`shop_general`: `func_360` sets the ped's store mode, `func_730` answers the prompt
request, and the `ShelfItemInspection` writes on examine).

## Contents

1. [Where it lives](#where-it-lives)
2. [How the game runs a shelf](#how-the-game-runs-a-shelf)
3. [What the probe found](#what-the-probe-found)
4. [The resource](#the-resource)
5. [Limits](#limits)
6. [The game's data](#the-games-data)
7. [Open questions](#open-questions)

## Where it lives

Its own resource, `native-shelf`, with `example-shelf`:

- **Not native-shop.** native-shop is the `shop_menu` app (menus, rows, prompts) and opens
  `shop_browsing_main_flow` only for its info cards. Shelf browsing is a world interaction with
  its own events and no menu.
- **Not native-catalog.** The catalog's item panel uses the same flow's `catalog_*_inspection`
  entries, but those bind to `DynamicCatalogItems.CatalogItemInspection`, a different card.
- **Shared with both:** the flow block and state machine `0xA872702B` hold one screen at a time,
  so a shelf card, a shop info card and the catalog panel can't show together.

## How the game runs a shelf

The shelves are the game's own code: a shelf good is an interior entity-set prop with an item
interaction. Two world events reach the script that owns the store:

1. **`EVENT_ITEM_PROMPT_INFO_REQUEST`** (2 fields: the entity, the item hash) when the player
   looks at a good. The script answers with `0xFD41D1D4350F6413`
   (`_INVENTORY_HANDLE_ITEM_PROMPT_INFO_REQUEST`) and a 12-field struct of 8-byte fields: the
   entity, the item, the item the prompts name, field 4 the default cost, field 5 the price the
   prompts show, field 6 the flags, field 7 the mode (1 for a plain shelf item).
2. **`EVENT_OBJECT_INTERACTION`** (10 fields: ped, entity, item, quantity, action, stage, a hash,
   whether it came from the examine card, the scenario point, 0) as the interaction moves on.
   Actions: 0 take or buy, 1 take from the examine card, 2 steal, 3 examine. Stages: 0 start, 1
   done, 2 put back after examining.

The store mode is a value the shop script gives the player's ped every frame with
`0x9E58207B194488AC`: 21 shows Browse and Buy, 18 shows Steal, and without one the game shows
Take (no Browse in either). Flags 1 and 4 show and dim whichever of Buy, Steal or Take the mode
shows. The game clears it each frame.

The game keeps each prop's answer. `0x9B4E793B1CB6550A` (no arguments) makes every shelf prop
ask again.

The `SHOP_BROWSING` app is started by the game's code when the player picks a good up; no script
launches the default entry.

## What the probe found

One run in the Valentine general store (interior 45826, its goods' entity sets already on),
answering from a client `lua_eval`:

| Question | Answer |
| --- | --- |
| 1. Do the shelves react on RedM? | Yes. Prompt requests arrive for each good the player looks at, and nothing answers them without a script, so no prompt shows. Interaction events arrive for examine, take, steal and put back. |
| 2. Does our answer set the price and prompts? | Yes. Field 5 is the price the prompts show (cents, or whole gold with flag 32). A price of 0 shows "Claim" in place of "Buy ($x)". The flags below set the prompts. |
| 3. Does the detailed card show our `ShelfItemInspection`? | Yes. `ammoVisible`/`ammoCurrent`/`ammoMax` showed "12/50", and `price_details.purchasePrice` 1234 showed "$12.34". Unwritten, the footer showed "Free" with both currency icons. |
| 4. Can a script open the card with no shelf? | Not tried; plan A doesn't need it. |

The answer's flags, each checked in game:

| Bit | Effect |
| --- | --- |
| 1 | The Buy prompt |
| 2 and 16 | The Examine prompt; it needs both bits, and 2 or 16 alone shows only Browse |
| 4 | Buy dimmed |
| 8 | Examine dimmed |
| 32 | The price is gold |
| 64, 128 | Nothing seen |

With the player's cash at 0 the Buy prompt also showed dimmed: the game checks money itself.

Screenshots of the run are kept with the in-game results.

## The resource

- **Items by item hash** as handles: `NativeShelf.AddItem(item, keys)`. Keys: `price`, `gold`,
  `buy`, `buyEnabled`, `examine`, `examineEnabled`, `ammo` (`{ current, max, image }`) and
  `footer` (a price detail, as native-shop's details take it, or `false`). Each key has the
  `Set`, `Set<Key>`, `Get<Key>` and `Update` forms every suite handle has. Only goods a resource
  added get an answer, so the others show no prompt.
- **The store mode**: `NativeShelf.SetMode("buy" | "steal" | nil)`.
- **Events with the handle:** `examine`, `putBack`, `buy` and `take` (with `quantity`,
  `examined`, `price`, `gold`), `steal`, and `start`. A take is `buy` in buy mode and `take`
  otherwise. The core never charges, gives or adds bounty; the example only prints.
- On examine the card's `ShelfItemInspection` is written again: the ammo line, and the footer
  from the `footer` key or else the item's price.
- Items and keys are owned by the resource that set them and go when it stops. The API gives
  native-shelf its items and mode again after a restart.

## Limits

- The examine card's name, description, effect icons and quantity come from the game's item
  database; a script can't change them.
- Whether the player can afford a good is the game's check against the player's money.
- The game keeps each prop's answer until it is asked again, so `native-shelf` asks every prop
  again after a change.
- The goods are the store interior's entity sets. RedM runs no shop script, so a store whose sets
  are off has empty shelves until a script turns them on (the example does for Valentine).
- Taking a good removes the prop from the shelf, as in the game.
- The ammo line draws over the effect icons (it is made for ammo, which has none).

## The game's data

- App `SHOP_BROWSING`, flow `shop_browsing_main_flow` (flow block `SHOP_BROWSING_MAIN_FLOW`), UI
  state machine `0xA872702B`; entries `default_entry_point` (shelves), `catalog_item_inspection`
  and `catalog_weapon_inspection` (native-catalog), `info_card_entry_point` and
  `horse_stats_info_card` (native-shop cards). Exit `exit_to_game`.
- Shelf states: `shop_browsing_main` (scene `shops/generic_browsing_host`), links `to_item_info`
  (activity `shop_browsing_simple_item_info`, scene `shops/shop_browsing_simple`) and
  `to_inspection` (activity `shop_browsing_inspection`, scene `shops/shop_browsing_detailed`,
  `back` returns).
- Text block `SHOP`; the locked texts are `SHOP_H_LOCKED` and `SHOP_H_LOCKED_RANK`.
- The detailed card takes HUD slot `HUD_VISIBILITY_SLOT_INFOBOX`.

## Open questions

1. Can a script open the card with no shelf, for props a server places (plan B)? Not needed for
   the game's own shelves.
2. What do flags 64 and 128 and the answer's mode 2 (the featured item) change?

## In-game check

2026-12-04, `/shelf` in the Valentine general store (player cash 0):

- `/shelf`: Browse, Examine and a dimmed "Buy (25¢)" on the bread roll (dimmed by the game: no
  cash).
- `/shelf sale`: the peaches' prompt changed to "Buy (45¢)" within a frame; Examine opened the card
  with the footer's struck "$0.90" and "$0.45"; Back sent `putBack`.
- An `ammo` key of `{ 7, 30 }` showed "7/30" on the card, over the effect icons.
- `/shelf steal`: Examine and Steal; `/shelf lock` dimmed Steal too. Holding Steal sent `steal`.
- `/shelf take`: Examine and Take; holding Take sent `take`.
- `/shelf off`: no prompt on any good.
- `buy` wasn't sent: the game keeps Buy dimmed with no cash. It is the same path as `take`.
