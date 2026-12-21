# native-abilities

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Still to
test: the loadout's default display in [testing/wheel-displays.md](../testing/wheel-displays.md).
Open points are under [Open questions](#open-questions).

`native-abilities` shows the game's own ability card UI (the Red Dead Online "Abilities" pause
page: a loadout of one Dead Eye card and three passive cards, a card browser per category, and
an upgrade page with three tiers) for any server. It is a rebuild of
`Senexis/RedM-Native-Abilities` (reference only, as v1 is for the shop) on
[native-lib](lib.md), in v2's style.

It only shows the UI. Every card, tier and slot is a handle with one setter per property the
game's UI reads, nothing is worked out from another property, and every player action (buy,
upgrade, equip, unequip) is an event with the handles that changes nothing until a handler sets
it. Ranks, prices charged, XP, saving and every rule are the server's; `example-abilities` shows
them with Red Dead Online's rules, decided on its server.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Cards, tiers and slots](#cards-tiers-and-slots)
4. [Client API](#client-api)
5. [Server API](#server-api)
6. [What happens on each action](#what-happens-on-each-action)
7. [Texts](#texts)
8. [Resource layout](#resource-layout)
9. [Testing](#testing)
10. [What carries over from the old resource](#what-carries-over-from-the-old-resource)
11. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua of the server's own resource
dependency "native-abilities"
client_script "@native-abilities/client/api.lua"
```

```lua
-- client: set what the player has, from what the server sent
local card = NativeAbilities.GetCard("paint_it_black")
card:SetOwned(true)
card:SetTier(1)
card:SetProgressMax(2500)
card:SetProgress(300)
card:GetTier(2):SetNote(NativeAbilities.GetGameText("NET_PLAYER_ABILITY_ADDITIONAL_XP_REQUIRED"))
NativeAbilities.GetSlot(1):SetCard(card)

-- answer what the player does
NativeAbilities.AddEventHandler("buy", function(event)
    local ok, reason = MyServer.Buy(event.card.id)
    if ok then
        event.card:SetOwned(true)
    else
        event:Refuse(reason)
    end
end)

NativeAbilities.Open()
```

Without any resource it shows the game's 33 cards with their prices, none owned, none locked and
every slot empty; buying and equipping do nothing.

## The game UI

The UI is the game's `abilities` UI app. Everything below was read from the UI files
(`abilities_launcher_flow`, `pause/abilities_menu_flow`, the `pause_abilities_*` screens and the
`ability_*` card widgets) and the game's own scripts (`net_ability_card_ui_handler`, and
`net_main_offline`, which builds the datastore).

### App, flow and entries

| | |
| --- | --- |
| App | `abilities` (`LAUNCH_UIAPP_BY_HASH_WITH_ENTRY`) |
| Event channel and state machine | `abilities` |
| Launcher entries | `FromPauseMenu`, `FromWheel`, `FromPlayerMenu`, `FromToast` |
| Pages (flow states) | `abilities_loadout` → `abilities_selection` → `abilities_upgrade` |
| Transitions | `proceed` and `exit` (launch), `to_skillslot` (loadout → selection), `to_view_upgrades` (selection → upgrade), `back` (one page back, or close from the loadout) |

Every entry but `FromToast` first sends `NEW_PAGE` with
`ABILITY_CARD_UI_EVENT_MENU_LOAD_LOCAL_PLAYER_EVENT` (`FromPlayerMenu` sends
`ABILITY_CARD_UI_EVENT_MENU_LOAD_EVENT`, used to view another player's loadout) and waits: the
script fills the datastore and requests `proceed`, or `exit` to refuse. The resource does the
same. The game's entries (all but `FromToast`) also start the game's own abilities script
(`net_ability_card_ui_handler`, a `StateScriptHost` in the launcher flow), and launching with
`FromWheel` didn't open the page in game at first. Every entry opened it in the first in-game run.
The resource launches with `FromWheel`, and with `FromPlayerMenu` to view another player's
loadout: the launcher flow (`abilities_launcher_flow`) loads the page title's template
(`pause/title`) for the wheel, player menu and toast entries but not for the pause menu's (which
already has it), and the empty entry it used before showed no "Ability Cards" title (AB71).
`FromToast` goes straight to the upgrade page without the load event. The resource answers both
load events, so any entry works.

The game launches the app itself too, from its wheel and pause menu, and then waits on the load
event like any entry. While the app isn't open, a watch (`NativeLib.Watches`) reads the `abilities`
channel; on the load event it fills the page from the cards and slots as they are set and
requests `proceed` (or `exit` when an interrupt applies), then handles the app as if `Open` had
launched it. Every event read while the app isn't open shows in
the `native_abilities_trace` convar's output.

Launching asks the game first, through `NativeLib.App` (`CAN_LAUNCH_UIAPP_BY_HASH_WITH_ENTRY`),
and the resource watches `IS_UIAPP_RUNNING_BY_HASH` to know when the player closed it. No screen
arbitration of our own.

### Datastore

Everything lives under the root container `ability_card_data`:

| Field | Kind | What |
| --- | --- | --- |
| `hudAbilityCardsVisible`, `allowMenuAccess` | bool | the HUD's card display and menu access; written `true` |
| `ability_card_primary_title` | string | the selection page's title (category name) |
| `ability_card_footer_text`, `ability_card_footer_warning_state` | string, bool | the footer line on every page; the warning state colors it as a warning |
| `ability_card_loadout_back_enabled`, `ability_card_browse_back_enabled` | bool | whether Back works on the loadout and selection pages |
| `ability_card_loadout_back_pulse`, `ability_card_browse_back_pulse` | bool | pulse the Back prompt; written `false` |
| `ability_card_filter_display` | bool | shows the category filter (hidden for Dead Eye) |
| `ability_card_loadout_initial_index`, `ability_card_selection_initial_index` | int | which card is focused when a page opens |
| `ability_card_loadout_collection` | list | 4 entries, template `ability_loadout_card_focusable` |
| `ability_card_browse_collection` | list | the cards of one category, template `ability_card` |
| `ability_card_upgrade_collection` | list | 3 entries, template `ability_upgrade_card_focusable_large` |
| `ability_card_category_icons` | list | the passive categories' icons, template `filter_image` |
| `ability_card_focus_data`, `ability_card_loadout_focus_data`, `ability_card_upgrade_focus_data` | container | the focused card's details on each page |

Each card container (`Loadout_Ability_Card_Root_<n>`, `Ability_Card_Root_<n>`,
`Upgrade_Ability_Card_Root_<n>` and the three focus containers) has the same card fields:

| Group | Fields |
| --- | --- |
| Identity | `ability_card_ability_hash` (hash of the card's id, read back on select), `ability_card_display`, `ability_card_is_deadeye` |
| Look | `ability_card_texture_dictionary`, `ability_card_texture` (hashes), `ability_card_color` (the tier color, below), `ability_card_title`, `ability_card_description` |
| Ownership | `ability_card_owned`, `ability_card_not_owned`, `ability_card_locked`, `ability_card_inactive`, `ability_card_equipped`, `ability_card_equippable` |
| Buying | `ability_card_buyable`, `ability_card_buyable_with_money`, `ability_card_buyable_with_gold`, `ability_card_buyable_text`, `ability_card_buy_affordable` |
| Upgrading | `ability_card_upgradeable`, `ability_card_upgradeable_with_money`, `ability_card_upgradeable_with_gold`, `ability_card_upgrade_possible`, `ability_card_upgrade_visible`, `ability_card_upgrade_enabled`, `ability_card_upgrade_text`, `ability_card_upgrade_affordable` |
| Price | `ability_card_use_money_price`, `ability_card_use_gold_price`, `ability_card_is_affordable`, `ability_card_price_dollar`, `ability_card_price_cents` (strings), `ability_card_price_gold` (int) |
| Progress | `ability_card_tier` (0-2; shown as I-III), `ability_card_rank`, `ability_card_rank_text`, `ability_card_current_xp`, `ability_card_min_xp`, `ability_card_max_xp` |
| Effects | `ability_card_glint_visible`, `ability_card_pulse_buy`, `ability_card_pulse_select` |

Loadout entries add `ability_card_loadout_index` (0-3), `ability_card_loadout_slot_title`,
`ability_card_loadout_selectable_visible/enabled`, `ability_card_loadout_removable_visible/enabled`,
`ability_card_loadout_unlocked`, `ability_card_loadout_rank_text`, `ability_card_active` and
`ability_card_highlight_opacity`. Upgrade entries add `ability_card_upgrade_tier_index` (0-2) and
`ability_card_upgrade_tier_title` ("Tier ~1~"). Focus containers add
`ability_card_focus_xp_text`, `ability_card_focus_purchase_type_text`,
`ability_card_focus_secondary_text(_visible)` and `ability_card_focus_info_visible`. The purchase
and secondary texts (and the cards' `ability_card_buyable_text` and `ability_card_upgrade_text`)
bind to a widget's `Text`, which reads a label key: the game writes keys such as `IB_UPGRADE`, and
a text written as itself shows nothing. The resource writes a game text's key, and makes a label
(`NativeLib.Bind.GetLabel`) for any other text. The game's rules (`net_main_offline`): purchase
type "Upgrade" for an owned card, "Upgrade Reward" when that upgrade is free, "Reward Price" for a
free card, else "Price"; the secondary text "Free" for a free tier, "XP Required" for an upgrade
that isn't ready, else none. The secondary text and the cash price share a grid cell, so the line
hides the price. The upgrade page's focus card binds no secondary or XP text.

The balances at the top of the loadout and upgrade pages read the game's own `playerInfo.wallet`
(cash and gold balance), which the HUD fills. It is code-owned and can't be written from a script
in RedM (confirmed in game, AB13), so it shows nothing. Whether the player can pay is a tier's
`affordable` key, which the resource that keeps the money sets.

The HUD's card indicators (`ability_card_indicator_item`, reading `Loadout_Ability_Card_Root_0-3`)
and the weapon wheel's loadout (`ability_card_loadout_collection`, faded by
`ability_card_data.isEnabled`, which nothing writes so it shows at full strength) read the
datastore outside the app. So the resource builds the containers and writes
`hudAbilityCardsVisible`, `allowMenuAccess` and the loadout as soon as it starts (game load), as
`net_main_offline` does, and writes the loadout again whenever a card or slot changes while the
app is closed (Senexis 2026-10-30; before, nothing was written until the app first opened). By
default every slot is empty and none is locked.

Card containers are made once when the resource starts, as the game does, and kept: the browse
list is cleared and refilled with the same containers when the category changes, each inserted at
its position in the category, so the list's focus index (the selected or slot's card) matches it
(inserting at the card's own index left gaps and focused the wrong card, AB23). The old
resource made new containers on every refresh and never freed them.

### Events

All on the `abilities` channel, each with the card's container as its datastore:

| Event | Parameter | From |
| --- | --- | --- |
| `NEW_PAGE` | `ABILITY_CARD_UI_EVENT_MENU_LOAD_LOCAL_PLAYER_EVENT`, `..._MENU_LOAD_EVENT` | the launcher |
| `ITEM_FOCUSED` | `ABILITY_CARD_UI_EVENT_LOADOUT_CARD_FOCUS_EVENT`, `..._FOCUS_EVENT`, `..._UPGRADE_CARD_FOCUS_EVENT` | loadout, browse, upgrade cards |
| `ITEM_SELECTED` | `ABILITY_CARD_UI_EVENT_LOADOUT_CARD_SELECT_SLOT_EVENT` (Accept), `..._LOADOUT_CARD_REMOVE_CARD_EVENT` | loadout cards |
| `ITEM_SELECTED` | `ABILITY_CARD_UI_EVENT_EQUIP_CARD_EVENT` (Accept), `..._BUY_CARD_EVENT` (hold Accept), `..._VIEW_UPGRADES_EVENT` (Option) | browse cards |
| `ITEM_SELECTED` | `ABILITY_CARD_UI_EVENT_UPGRADE_CARD_EVENT` (hold Accept) | upgrade cards |
| `TAB_INCREMENT`, `TAB_DECREMENT` | `ABILITY_CARD_UI_EVENT_CATEGORY_FILTER_EVENT` (LB/RB) | the selection page |

The prompts' look comes from the widgets: Equip shows when `ability_card_equippable`, Buy when
`ability_card_not_owned` (enabled by `ability_card_buy_affordable`), Upgrade when
`ability_card_upgrade_visible` (enabled by `ability_card_upgrade_enabled`), and the upgrade page's
Buy Upgrade when `ability_card_upgradeable` (enabled by `ability_card_upgrade_affordable`). The
hold prompts are the game's: the player holds Accept to buy, so there is no extra confirm.

The game drains every pending event in one frame; the resource does the same with
`NativeLib.UiEvents.Drain`.

## Cards, tiers and slots

### Categories

The game's order, which the category filter cycles through (Dead Eye has no filter):

| Id | Title | Icon (`MENU_TEXTURES`) | Fits |
| --- | --- | --- | --- |
| `deadeye` | `NET_PLAYER_ABILITY_CATEGORY_TITLE_DEAD_EYE` | none | the active slot |
| `combat` | `NET_PLAYER_ABILITY_CATEGORY_TITLE_COMBAT` | `MENU_ICON_ABILITY_COMBAT` | passive slots |
| `recovery` | `NET_PLAYER_ABILITY_CATEGORY_TITLE_RECOVERY` | `MENU_ICON_ABILITY_RECOVERY` | passive slots |
| `defense` | `NET_PLAYER_ABILITY_CATEGORY_TITLE_DEFENSE` | `MENU_ICON_ABILITY_DEFENSE` | passive slots |

Tier colors are the game's `ABILITY_CARD_<DEAD_EYE|COMBAT|RECOVERY|DEFENSE>_TIER_<1-3>`; a card
that isn't owned shows the card back (`ability_cards` / `ability_card_back`) in `COLOR_WHITE`.
The categories, the slot kinds and these looks are the game's layout, so they are fixed.

### Card keys

Each card is a handle (`NativeAbilities.GetCard(id)`) with `Set`, `Get`, `Update` and a
`Set<Key>`/`Get<Key>` per key:

| Key | Value | Writes |
| --- | --- | --- |
| `owned` | boolean | `ability_card_owned`, `_not_owned`; the face or the back; the Equip, Buy and Upgrade prompts |
| `tier` | 1 to the card's tier count | `ability_card_tier`, the tier's description and color; the upgrade page offers the tier after it |
| `locked` | boolean | `ability_card_locked`, `_inactive`; no Buy prompt; the "Reach rank" footer |
| `rank` | number, text or `false` | `ability_card_rank`, `_rank_text`, and the locked footer's `~1~` |
| `progress`, `progressMin`, `progressMax` | numbers | `ability_card_current_xp`, `_min_xp`, `_max_xp` |
| `progressText` | text or `false` | `ability_card_focus_xp_text`, in place of "~1~/~2~ XP" (`NET_PLAYER_ABILITY_FOCUS_XP_INFO`, shown while the maximum is above the minimum) |
| `footer` | text or `false` | the footer while the card is focused, in place of the game's text for its state |
| `label`, `image`, `category` | text, `{ dictionary, texture }`, category id | title, face, and the browser page and slot kind |

Each card has 1 to 3 tiers (`card:GetTier(n)`):

| Key | Value | Writes |
| --- | --- | --- |
| `price` | `{ cash = dollars }`, `{ gold = bars }` or `false` | the price fields of tier I (to buy) or the tier offered (to upgrade); `false` is free: "Free" and the Buy prompt's "Claim" (`IB_REDEEM`) |
| `ready` | boolean | `ability_card_upgrade_affordable` of the tier offered, and the card's glint |
| `affordable` | boolean | `ability_card_buy_affordable` (tier I) or `ability_card_upgrade_affordable` (with `ready`), and `ability_card_is_affordable` (the price fades) |
| `note` | text, `false` or `nil` | `ability_card_focus_secondary_text(_visible)`; `nil` gives the game's line (Free, XP Required), `false` none |
| `description` | text | `ability_card_description` when the tier shows |

Gold is written to `ability_card_price_gold` in hundredths of a bar, as the game's item database
keeps it.

### Slots

| Slot | Title | Takes |
| --- | --- | --- |
| 1 | `NET_PLAYER_ABILITY_ACTIVE_SLOT_TITLE` ("Dead Eye") | a `deadeye` card |
| 2-4 | `NET_PLAYER_ABILITY_PASSIVE_SLOT_<1-3>_TITLE` | a passive card |

Slot keys (`NativeAbilities.GetSlot(n)`): `card` (a card's handle or id, or `false`), `locked`,
`rank` (shown on a locked slot; 0, 10, 20 and 40 by default, Red Dead Online's), `title` and
`footer`. A card sits in one slot at a time: setting it in a slot takes it out of another.

### Defaults

The game's 33 cards the old resource had, with their game texts, textures, Red Dead Online's
ranks (shown only) and prices: $50 for tier I (the game's `COST_SHOP_DEFAULT`), $350 and $500
for the upgrades. Nothing owned or locked, every tier not ready, no progress bar, every slot
empty. `NativeAbilities.AddCard(definition)` adds or replaces a card (35 at most),
`card:Remove()` removes one, `NativeAbilities.Reset()` puts the defaults back.

## Client API

Loaded with `client_script "@native-abilities/client/api.lua"`:

| Call | Does |
| --- | --- |
| `NativeAbilities.Open(options?)` | opens the UI on the cards and slots as set. `options.remote` (a name) shows the loadout as another player's, to look at only: no prompts, the footer names them (the resource sets the cards to theirs first). `options.interrupts` changes which of the suite's interrupts apply (`false` turns them all off). Returns `false` and a reason: `"open"`, `"busy"`, `"disabled"`, `"stopped"` or an interrupt's name |
| `NativeAbilities.Close()`, `NativeAbilities.IsOpen()` | closes it; whether it is open |
| `NativeAbilities.GetCard(id)`, `GetCards()`, `GetSlot(n)` | the handles |
| `NativeAbilities.AddCard(definition)`, `card:Remove()`, `NativeAbilities.Reset()` | cards of your own; the defaults again |
| `NativeAbilities.AddEventHandler(name, handler)` | listens; returns a function that stops listening |
| `NativeAbilities.GetGameText(key)` | a game text for any text key |

Events, through `NativeLib.Consumers` (every listener hears every event; handlers run in their
own threads):

| Event | Fields |
| --- | --- |
| `buy` | `card`, `tier` (I), `Refuse(text)` |
| `upgrade` | `card`, `tier`, `Refuse(text)` |
| `equip` | `card`, `slot`, `Refuse(text)` |
| `unequip` | `slot`, `card`, `Refuse(text)` |
| `open`, `close` | `remote`; `reason` (`"back"`, `"interrupt"`, `"disabled"`, `"script"`, `"stopped"`) |
| `focus`, `category` | `page`, `card`, `slot`, `tier`; `category` |
| `start` | none: `native-abilities` started again, on its defaults, so the cards must be set again |

The UI closes on the suite's interrupts (`NativeLib.Interrupts`), like every suite UI.

## Server API

`server_script "@native-abilities/server/api.lua"` gives `NativeAbilities.OpenFor(player,
options?)` and `NativeAbilities.CloseFor(player)`, net events to the player's client. The cards
are set on the client: a server sends its data to its own client script.

## Config

`config.lua` (client) sets the library settings it changes (the `"menu"` interrupts preset). The
launcher entry is not a setting: every entry opens the page, and only `FromToast` has a use (a page
that opens a card's upgrades).
The cards, prices and slots are not config: resources set them through the handles.

## What happens on each action

| Player does | The resource | The event |
| --- | --- | --- |
| Open | fills the pages from the cards and slots, requests `proceed` | `open` |
| Focus a card or slot | fills the page's focus container and footer | `focus` |
| Select a slot | sets the browser's category, `to_skillslot` (not on a locked slot) | none |
| Equip | nothing; goes `back` to the loadout once the slot is set to the card | `equip` |
| Remove | nothing | `unequip` |
| Buy (hold) | nothing | `buy` |
| View upgrades | fills the upgrade page, `to_view_upgrades` | none |
| Upgrade (hold) | nothing | `upgrade` |
| Change category | refills the browser | `category` |

A refusal (`event:Refuse(text)`) shows in the footer in the warning state until the next focus
change, as the game shows its own footer warnings. A change to any card or slot redraws the pages
on the next frame.

The prompts follow the properties: Buy on a card not owned and not locked, Equip on an owned card
that isn't equipped and fits the selected slot, Upgrade (the upgrade page) on an owned card, and
Buy Upgrade on the tier after the card's tier, enabled when that tier is `ready`.

## Texts

Game text keys only (every text above is the game's). The resource has no texts of its own: a
refusal's text is the handler's.

## Resource layout

```
native-abilities/
  fxmanifest.lua          dependency native-lib; loads @native-lib/client/init.lua
  config.lua              the client's settings: every setting native-lib reads (interrupts, ...)
  client/cards.lua        the default categories, slots and cards (data only)
  client/state.lua        every card, tier and slot property, checked; the open session
  client/render.lua       writes the datastore through NativeLib.Bind
  client/events.lua       the UI event handlers, and the events sent to resources
  client/app.lua          open, close, the load wait, interrupts
  client/bridge.lua       exports and net events
  client/api.lua          what other resources load: handles and events
  server/api.lua          OpenFor and CloseFor
[examples]/example-abilities/   the server's rules, KVP and wallet; /abilities [view <id>], /abilities_admin
tests/native-abilities/          the tests, through a consumer: handles_test.lua, app_test.lua
tests/example-abilities/         the tests through the example
docs/site/abilities/             the docs site section
```

## Testing

- **Tests** (`tests/native-abilities/handles_test.lua`, `app_test.lua` and
  `tests/example-abilities/abilities_example_test.lua`, CI step "Unit tests"): every property to
  its datastore field, nothing worked out from another, the events with their handles changing
  nothing by themselves, refusals in the footer, equip going back once the slot is set, the
  game's own launch, interrupts, restarts and `start`; then the same through `example-abilities`
  (ranks, buying, XP, upgrading, gold prices, the KVP).
- **In game**: tested, see [in-game-results.md](../notes/in-game-results.md).

## What carries over from the old resource

Only the game's names: the app, channel, flow and transition names, the datastore fields, the
templates, the UI events, the texture dictionaries and the text keys. Everything else is new:
handles in place of the old Config edited by hand, events in place of buying on the client, the
module structure follows the shop, there are no globals but `NativeAbilities` in consumers, and
no debug commands (testing commands live in the example).

The category order is the game's (Dead Eye, Combat, Recovery, Defense), the upgrade page's tier index
is 0-2 as in the UI files, and the footer text is a game text, not hard-coded English.

`ABILITY_CARD_A_PERSON_OF_CONVICTION`, a 35th card in the game's item database, is a cut perk
(Senexis): it has no texture and likely no text, so it isn't a default card.

## In-game answers

From the first in-game run (AB1-AB54, 2026-10-28):

- Opening, closing, interrupts, the game's own wheel and pause menu entries, buying, equipping,
  categories, upgrades, gold, viewing another player and the UI-only checks all work.
- Every launch entry opens the page; `Config.entry` was removed (see Config).
- Gold prices show as "5.00" from the 500 written: the game keeps gold in hundredths of a bar. The
  gold icon and text are very large; that is the game's widget.
- The tier III glint sits behind the card's texture on the upgrade page, and the loadout shows no
  glint for a ready upgrade (AB30): both are the game's widgets (the loadout's card widgets bind
  no glint).
- The focus card's "XP Required" and "Free" were empty and "Upgrade" had nothing beside it: the
  secondary text was written as text where the widget reads a label key (fixed, see Datastore).
- A card the player can't afford was refused by the server only; Senexis asked for the prompt to
  be off and the price faded, which the tier's `affordable` key does.
- Selecting a passive slot focused the wrong card (fixed, see Datastore).

Round 2 (AB55-AB71, 2026-10-28):

- The focus card's lines (Price, Upgrade, XP Required, Reward Price, Upgrade Reward, Free), the
  faded prices and grayed prompts, the slot's card in focus and the removed config all work.
- The upgrade page's focus card binds no secondary text, so a free upgrade there reads "Upgrade
  Reward" with nothing beside it (AB60): the game's widget.
- The Buy Upgrade prompt stayed gray after the wallet changed while the upgrade page was open
  (AB64): the prompt reads `ability_card_upgrade_affordable` as `StartEnabled`, only when its entry
  is inserted. The browser re-inserts its cards on every refresh, the upgrade page didn't; it now
  inserts its entries again when a prompt's state changes.
- A gold price overlapped "XP Required" (they share the focus card's cell): the line now hides
  the gold price too. Gold prices draw large (the game's gold widget, from a feature cut from Red
  Dead Online's abilities).
- RB/LB lands on each category's first card, or the slot's card (AB67).
- The "Ability Cards" title was missing with the empty entry (AB71; also seen in normal play):
  the resource now launches with the game's own entries (see App, flow and entries).
- Opening over a shop: native-shop reported a close with reason "player" (a Back from the game)
  while its app stayed open (AB70). Round 3 traces it.

From the wheel displays run (WD7, WD15, 2026-11-29, example running, not a fresh join):

- Holding the weapon wheel shows the loadout at the top right without opening the page: slot 1 a
  card back with no lock, slots 2-4 locked with rank shields 10, 20 and 40 (the example's ranks).
- `stop example-abilities` then `restart native-abilities` shows four empty, unlocked card backs at
  once, with no warning in F8.
- Not yet seen: the HUD's card indicators (WD3, needs the HUD reveal key), a card given and taken
  with the page closed (WD8, WD9) and the loadout right after a fresh join (WD2).

## Open questions

1. **Opening over the shop.** The shop takes the abilities app's launch as the player's Back
   (AB70). Senexis sees no reason the shop can't stay open under it; round 3 traces what the shop
   receives.
2. **Opening from gameplay.** Opening is left to resources (`Open`, `OpenFor`); the game's wheel
   and pause menu entries also work (AB48, AB49).
