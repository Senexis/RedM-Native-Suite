# native-roles

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-roles` shows the game's own **role progression** screens for any server: the page of
role cards (Red Dead Online's Trader, Bounty Hunter, Collector, Moonshiner and Naturalist, or a
server's own), and each role's page with its rank track, the reward each rank shows, the role's
kit (items on its ranks, claimed, bought or taken with tokens), the lines under the focused rank
and the large picture behind the page. **It only facilitates the UI**: every role, rank and kit
item is a handle with one setter per property the screens read, and every player action is an
event with the handles that changes nothing until a handler sets it. XP, ranks, rewards, money,
unlocking and saving are the server's, as `example-roles` shows.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Roles, ranks and kit items](#roles-ranks-and-kit-items)
4. [Client API](#client-api)
5. [Server API](#server-api)
6. [Config](#config)
7. [What happens on each action](#what-happens-on-each-action)
8. [Texts](#texts)
9. [Resource layout](#resource-layout)
10. [Testing](#testing)
11. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua of the server's own resource
dependency "native-roles"
client_script "@native-roles/client/api.lua"
```

```lua
-- client: a role with the game's Trader card, and what the player has
local trader = NativeRoles.AddRole({
    id = "trader",
    style = "trader",
    rankCount = 20,
    ranks = { [5] = { label = "$50", icon = { "inventory_items", "folder_kit_keychain" } } },
    kit = { { id = "knife", rank = 2, label = "Skinning Knife", price = { cash = 25 } } },
})

trader:SetRank(3)
trader:SetProgressMin(0)
trader:SetProgressMax(1500)
trader:SetProgress(400)
trader:GetRank(1):SetStatus("complete")
trader:GetKitItem("knife"):SetUnlocked(true)

NativeRoles.AddEventHandler("buy", function(event)
    if MyServer.Buy(event.role.id, event.item.id) then
        event.item:SetOwned(true)
    else
        event:Refuse("You can't afford this.")
    end
end)

trader:ShowRankUp(4)
NativeRoles.Open({ role = "trader" })
```

## The game UI

The UI is the game's `role_progression` UI app. Everything below was read from its UI files
(`role_progression_launcher_flow`, `role_progression/role_progression_menu_flow`, the
`role_progression_index`, `role_progression_details`, `role_progression_app_bg` scenes and the
`role_progression/*` widgets) and the game's own script for it (`role_progression`).

### App, entries and pages

| | |
| --- | --- |
| App | `role_progression` (`LAUNCH_UIAPP_BY_HASH_WITH_ENTRY`) |
| Event channel | `ui_event_channel_role_progression` |
| Entries | `default` (from gameplay: the pause menu's enter animation, audio scene and feedback context), `FromPause` (from the pause menu's Progress page) |
| Pages | `role_progression_index` (the role cards) → `role_progression_details` (one role), by the flow link `to_role_details` that accepting a card follows |
| Other links | `to_collectors_bag`, `to_naturalist_guide` (launch the `collectors` and `naturalist` apps from a card's submenu prompt), `to_role_unlock_alert` (a warning screen with Moonshiner's text) |

Both entries also start the game's own `role_progression` script (a `StateScriptHost` in the
launcher flow), as the rewards app starts `season_rewards`. The old rewards resource worked with
that, and in game it leaves the cards to the resource (RO1-RO3). The resource always launches with
`default`, as the game opens the app from gameplay (Senexis, 2026-10-29: no entry setting), and its
rank-up toasts launch it with the same entry.

The pause menu's Progress page has a static Roles tile (`to_roles`) that launches the app with
`FromPause`. While the app isn't open, a watch (`NativeLib.Watches`) notices such a launch and
takes it over, or closes it when nothing is loaded or an interrupt applies, as native-rewards does
for its tile. Events read while the app isn't open show in the `native_roles_trace` convar's
output.

The game's script follows which page shows with `_GET_UIAPP_CURRENT_ACTIVITY_BY_HASH`
(`ROLE_SELECTION`, `ROLE_PROGRESSION`). The resource doesn't need it: accepting a card sends
`ITEM_SELECTED` with `RP_UI_EVENT_ROLE_CARD` and the card's datastore, and the role's page is
written then; Back on the role's page sends `RP_UI_EVENT_PROGRESSION_BACK_OUT`.

### Datastore

The root container is `role_progression_data`:

| Field | Kind | What |
| --- | --- | --- |
| `tooltip_raw_text` | string | the tooltip at the bottom of both pages (the focused card's or item's); a refusal shows here, in red on the cards. `role_progression_index`'s `TXTTooltip` is rich text; `role_progression_details`' isn't (no `IsRichText`, style `PAUSE_TIP_TEXT`, no color binding): markup there shows as text and the auto width leaves it out, cutting the end off, so the page's tooltip is written without markup, as `role_progression` writes `RP_RP_UNLOCK_NOT_ENOUGH_TOKENS` |
| `tooltip_lock_visible` | bool | the lock next to the tooltip |
| `roleSelectPage.RoleCardList` | list, entries `role_card_entry` (template `role_progression_info_panel_vert`) | the role cards |

A role card's fields:

| Field | Kind | What |
| --- | --- | --- |
| `textureTxd`, `textureName` | hash | the card's picture (`pm_roles_mp_index`, `MP_ROLES_OVERVIEW_<ROLE>`) |
| `label`, `description` | label | the role's name and description |
| `levelTextureTxd`, `levelTextureName` | hash | the rank badge (`MP_ROLES_<ROLE>_TIER`) |
| `level`, `levelName` | int, label | the rank, and its tier's name (Novice ... Prestigious) |
| `levelXPText`, `levelXPValue`, `levelXPMax` | string, int, int | the next rank's XP: "450/1000XP" and the meter |
| `locked`, `new` | bool | the lock in the title, the star of a role not looked at yet |
| `toolTipText` | hash | (the game writes the tooltip itself on focus) |
| `prompt_option_held_*` (`visible`, `enabled`, `raw_text`, `ui_event`) | | the held prompt: unlocking a locked role (`RP_UI_EVENT_ROLE_CARD_UNLOCK_ROLE`) |
| `role_submenu_*` (`link`, `visible`, `enabled`, `hint_text`) | | the submenu prompt (a flow link); not used, see open questions |
| `dynamic_list_item_enabled`, `_event_channel_hash`, `_select_hash` | | the card's alpha (40 or 100) and its accept event |

Under `currentRolePage`, the role's page:

| Field | Kind | What |
| --- | --- | --- |
| `roleName` | string | the title: "Trader - Rank 12" |
| `roleGoogleName` | string | analytics only; the role's name |
| `tabIndex`, `tabCount`, `tabName` | int, int, string | the tier tab: five ranks each |
| `startRank` | int | the rank item to focus on the tab (0-4) |
| `rank_slot_0`-`rank_slot_5`, `rank_slot_N_enabled` | int, bool | the ruler above the ranks: the rank before the tab's first, then its five |
| `rank_reward_list` | list, entries `rank_reward_entry` | the tab's five ranks; the screen reads it twice, as meters (`rank_reward_meter`) and as items (`rank_reward_entry`) |
| `rank_kit_label` | label | the kit's heading: "Novice Kit" ... |
| `rank_kit_list` | list, entries `rank_kit_entry` | the kit items the tab's ranks unlock |
| `label`, `description`, `retail_price` | label, label, string | the focused item's name, description and price line |
| `rank_xp_text`, `_visible`, `_enabled` | | the focused rank's XP line |
| `rank_total_xp_text`, `_visible`, `_enabled` | | the role's total XP line |
| `largeTextureTxd`, `largeTextureName`, `largeTextureAlpha` | hash, hash, int | the focused item's large picture behind the page (in `role_progression_app_bg`), faded as the game fades it: 0.15 s out, 0.3 s wait, 0.15 s in, as the rewards page |
| `are_textures_loading` | bool | written `false` once the icons are asked for |

A rank item: `xpMax`, `xpValue` (its meter), `textureTxd`, `textureName` (the icon),
`unlocked`, `owned` (the tick), and the list item's `enabled`, `event_channel_hash`,
`select_hash` (`RP_UI_EVENT_RANK_ITEM`), `prompt_enabled`, `prompt_visible`.

A kit item: `textureTxd`, `textureName`, `unlocked`, `owned`, `item_token_count`,
`item_token_visible`, `item_token_enabled` (the token price badge), the accept prompt
(`dynamic_list_item_prompt_text`, `_prompt_enabled`, `_prompt_visible`, `_select_hash`
`RP_UI_EVENT_KIT_INVENTORY_ITEM`) and the held prompt (`dynamic_list_item_prompt_option_raw_text`,
`_enabled`, `_visible`, `_select_hash` `RP_UI_EVENT_SELECT_UNLOCK_INVENTORY_ITEM_VIA_TOKEN`).

The header of both pages shows the game's wallet (`playerInfo.wallet.cashBalance`,
`goldBalance`, `roleTokenBalance`), a code container outside the script datastore: the resource
doesn't write it (see open questions).

### Events

| Event | Hash | Does |
| --- | --- | --- |
| `ITEM_FOCUSED` | `RP_UI_EVENT_ROLE_CARD` | writes the card's tooltip; marks the role seen |
| `ITEM_FOCUSED` | `RP_UI_EVENT_RANK_ITEM`, `RP_UI_EVENT_KIT_INVENTORY_ITEM` | writes the item's details, tooltip, XP line and large picture |
| `ITEM_SELECTED` | `RP_UI_EVENT_ROLE_CARD` | writes that role's page (the flow moves to it by itself) |
| `ITEM_SELECTED` | `RP_UI_EVENT_ROLE_CARD_UNLOCK_ROLE` | unlocks the role (held prompt) |
| `ITEM_SELECTED` | `RP_UI_EVENT_KIT_INVENTORY_ITEM` | claims or buys the kit item (accept prompt) |
| `ITEM_SELECTED` | `RP_UI_EVENT_SELECT_UNLOCK_INVENTORY_ITEM_VIA_TOKEN` | unlocks the kit item with tokens (held prompt) |
| `ITEM_SELECTED` | `RP_UI_EVENT_PROGRESSION_BACK_OUT` | back to the cards: the picture goes, the cards are written again |
| `TAB_PAGE_INCREMENT` / `_DECREMENT` | `RP_UI_EVENT_TAB_FILTER_ROLE_SUBGROUP` | refills both lists for the tier the tab moved to |

The game's `RP_UI_EVENT_KIT_BUNDLE_ITEM` and `..._BUNDLE_ITEM_VIA_TOKEN` are the same for item
bundles; the resource has no bundles, so it sends only the inventory item hashes.

## Roles, ranks and kit items

`NativeRoles.AddRole(definition)` adds a role from a client script, or replaces the one with its
id, and gives its handle; the role goes when that resource stops. Every key has a default, can be
in the definition, and has `role:Set<Key>` / `role:Get<Key>` (and `Set`, `Get`, `Update`). A
value of the wrong kind is refused with a warning.

| Role key | Default | What |
| --- | --- | --- |
| `style` | `false` | one of the game's roles: its name, description, tooltip, pictures and rank-up title, unless the role sets its own |
| `name`, `description`, `tooltip`, `lockedTooltip`, `rankUp` | `false` | texts |
| `image`, `badge` | `false` | `{ dictionary, texture }` |
| `order` | `0` | the cards' order |
| `rankCount` | `5` | 1-200, rounded up to full tabs of five |
| `tiers`, `kits` | `false` | the tabs' tier and kit names over the game's |
| `locked`, `new` | `false` | the card's lock and star |
| `rank` | `0` | the card's rank, the page's title and ruler |
| `progress`, `progressMin`, `progressMax`, `progressText` | `0`, `0`, `0`, `false` | the card's bar and its line |
| `totalText` | `false` | the page's total line, hidden when `false` |
| `unlockPrice`, `unlockText` | `false` | the locked card's held Unlock prompt (`{}`, `{ cash }` or `{ gold }`) and its text |

Ranks (`role:GetRank(n)`, or `ranks = { [n] = keys }`): `status` (`"complete"`, `"current"`,
`"locked"`), `progress`, `progressMin`, `progressMax`, `progressText`, `given`, and the reward's
`label`, `description`, `tooltip`, `icon`, `image`, `retail`. A rank with no label and no icon
shows no reward, and its tile never shows the lock or the tick. A rank's tile shows the lock
until its `status` is `"complete"`.

Kit items (`role:AddKitItem(def)`, `role:GetKitItem(id)`, or `kit = { ... }`): `id`, `rank`,
`unlocked`, `owned`, `price` (`{}` claims, `{ cash }` / `{ gold }` buys, `false` has no accept
prompt; `{}` by default), `tokens` (a number, or `false`), `label`, `description`, `tooltip`,
`icon`, `image`, `retail`.

Display rules that stay in the resource (allowed UI mapping): the card's tooltip is the locked
tooltip while `locked`; prompts show only on an `unlocked`, not `owned` item; the focused rank's
line is the game's text for its `status` unless `progressText` is set; tooltips default to the
resource's texts for what the properties show.

## Client API

| Call | Does |
| --- | --- |
| `NativeRoles.AddRole(def)`, `GetRole(id)`, `GetRoles()` | role handles |
| `role:GetRank(n)`, `role:AddKitItem(def)`, `role:GetKitItem(id)`, `role:GetKitItems()`, `role:Remove()` | |
| `role:ShowRankUp(rank)` | the game's rank-up toast; its prompt opens the page on that rank |
| `NativeRoles.Open(options?)` | `role` (open on its page), `interrupts`; returns `false` and `"open"`, `"busy"`, `"disabled"`, `"noRoles"`, `"unknownRole"`, `"stopped"` or an interrupt |
| `NativeRoles.Close()`, `IsOpen()`, `SetDebug(on)`, `GetGameText(key)` | |
| `NativeRoles.AddEventHandler(name, handler)` | `open`, `close` (`reason`), `focus` (`role`, `rank`, `item`), `page` (`role`), `unlock` (`role`), `claim`, `buy`, `tokens` (`role`, `item`), `start` (native-roles started again) |

Action events carry `event:Refuse(text)`, which shows the text as the tooltip until the focus
moves: in red on the role cards, plain (markup dropped) on a role's page.

## Server API

`server_script "@native-roles/server/api.lua"`: `NativeRoles.OpenFor(player, options?)` and
`NativeRoles.CloseFor(player)`. Everything else is set on the client.

## Config

`config.lua` (client): `toasts` (`rankUp`), `sounds` (`unlock` when
a role is unlocked and `take` when an item is owned while the screens are open, `toast`),
`screenEffect` (`MP_RewardsExposureLoop`, which the game's script plays on the role's page), and
It also sets the `"menu"` interrupts preset, which leaves pause off as the pause menu opens
the screens.

## What happens on each action

| Player does | Resource |
| --- | --- |
| Open (tile, toast, `Open`) | writes the cards, launches or takes over the app, `open` |
| Focus a card | writes its tooltip, `focus` with the role |
| Accept a card | writes its page, `page` |
| Hold Unlock on a locked card with `unlockPrice` | `unlock` |
| Focus a rank or kit item | writes its name, description, tooltip, retail line, rank line, large picture, `focus` |
| Accept an unlocked kit item | `claim` (free price) or `buy` |
| Hold the token prompt | `tokens` |
| Change tier | refills both lists |

Nothing changes until a handler sets a property; the screens redraw on the next frame.

## Texts

The game's own texts first: the five roles' names, descriptions and tooltips (`RP_ROLE_*`,
`RP_RS_*`), the tiers and kits (`RP_ROLE_SUBGROUP_*`, `RP_*_KIT`), `RP_XP`, `RP_RANK_COMPLETE`,
`RP_RANK_LOCKED`, `RP_RANK_XP`, `RP_RP_ITEM_OWNED_TOOLTIP`, `RP_RP_UNLOCK_WITH_TOKEN`,
`RP_INPUT_UNLOCK`, `RP_PROMPT_UNLOCK_ROLE`. The texts the game words for one role ("Unlocks when
you reach Trader Rank 3") and the ones with `~1p~` (the title, the retail line) are the
resource's own, in `native-roles/locales/en.lua` (English only). The example's own texts (the
total line, refusals) are in its own locale.

## Resource layout

```
native-roles/
  fxmanifest.lua       dependency native-lib, client only
  config.lua           toasts, sounds, screen effect, and every setting native-lib reads
  client/styles.lua    the game's five roles: texts and pictures
  client/state.lua     roles, ranks and kit items with their keys, tab sizes, the session
  client/texts.lua     names, tiers, prices, rank lines
  client/render.lua    the cards and the role's page, through NativeLib.Bind
  client/toasts.lua    the rank-up toast, whose prompt opens the role's page
  client/events.lua    the UI event handlers, the action events and refusals
  client/app.lua       open, close, taking over the game's launches, interrupts
  client/bridge.lua    exports and net events
  client/api.lua       NativeRoles and the handles, for other resources
  server/api.lua       OpenFor and CloseFor
[examples]/example-roles/   three roles; its server keeps XP, rewards, unlocks, items, a wallet
                            and an inventory (KVP + memory); its client sets every property
tests/native-roles/          the offline tests (tests/example-roles/ for the example)
docs/site/roles/             the docs site section
```

## Testing

- **Offline** (`tests/native-roles/`, `tests/example-roles/`): every definition and setter refusal, every property to its
  datastore field, nothing worked out from another property, every action event and its
  refusal, stale prompts sending nothing, the toast, the tier tab, the game's own launch,
  interrupts, OpenFor/CloseFor, a consumer's roles going when it stops, then example-roles
  (XP, rewards, claiming, refusals, unlocking, KVP) and a restart.
- **In game**: RO1-RO73, answered 2026-10-29 and logged in `docs/notes/in-game-results.md`.

## Open questions

1. **The game's script.** Answered 2026-10-29: no script threads run and the cards show only the
   resource's roles (RO1-RO3).
2. **Entries.** Answered 2026-10-29: Senexis chose `default` always, with no setting (RO5-RO6
   skipped); it opens as before (RO62).
3. **Opening on a role.** Asking for `to_role_details` right after the launch left the cards
   showing (RO45, RO48, RO49). The game's script asks for its links only once the app is active,
   running and not transitioning (`NativeLib.App.CanTransition`), so the resource now waits for
   that, up to 2 s, and traces when the app refuses. Answered 2026-10-29: it opens on the role's
   page, also from the toast (RO63-RO65).
4. **Wallet.** Answered 2026-10-29: the header shows zeros, as in the other suite screens; RedM
   gives no way to write it (RO14).
5. **Submenus.** A card's submenu prompt can only follow the flow's two links, which launch the
   game's collectors and naturalist apps; nothing fills those in RedM, so cards have no submenu.
6. **Bundles.** The kit can show item bundles (`RP_UI_EVENT_KIT_BUNDLE_ITEM`); the resource only
   has single items for now.
7. **Card textures.** Answered 2026-10-29: pictures written as hashes show (RO7, RO29). Lock
   Breaker was blank because the example named a texture that doesn't exist; it is
   `consumable_lock_breaker` now.
8. **Locked cards.** Answered 2026-10-29: locked cards aren't dimmed, only locked, and can still
   be selected (RO13).
9. **The new star.** The card's star (`IMGTitleStar`, `generic_textures` `STAR`) has no color
   binding in the card widget, so it stays white as the game draws it (RO17). The example takes
   the star off when the role's page opens, not when the card is focused, because the first card
   has the focus as soon as the app opens (RO10).
10. **Rank-up toast icon.** The game's rank-up toast uses `toasts_mp_generic` with `MP_ROLES_<ROLE>`
    (startup_mp); `toast_mp_roles` doesn't exist, so the icon was blank (RO44). A style has its
    role's icon; a role without a style shows the Trader's. Answered 2026-10-29: the icons show
    (RO66).
