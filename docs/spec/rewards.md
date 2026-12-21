# native-rewards

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-rewards` shows the game's own rewards page (the Red Dead Online season pass: five ranks
per page, a free reward and two VIP rewards per rank, the VIP pages, and the pause menu's Progress
tile) for any server. It is a rebuild of `Senexis/RedM-Native-Rewards` (reference only). **It only
facilitates the UI**: the pass, each rank, each reward and the tile are handles with one setter per
field the game's UI reads (every data binding of the screens and widgets below has one), and every
player action is an event with the handles that changes nothing until a handler sets it. Dates,
XP, ranks, claims, money and saving are the server's, as `example-rewards` shows.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [The pass, ranks, rewards and tile](#the-pass-ranks-rewards-and-tile)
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
-- client: set the pass with what never changes
local pass = NativeRewards.SetPass({
    name = "Frontier Pass",
    vipName = "Frontier VIP Pass",
    rankCount = 20,
    ranks = { [1] = { free = { label = "Arrows", icon = { "inventory_items", "ammo_arrow" } } } },
})

-- then every property from the server's state, one at a time
pass:SetVip(state.vip)
local rank = pass:GetRank(1)
rank:Set({ progressMin = 0, progressMax = 500, progress = state.xp })
rank:GetReward("free"):Update({ locked = false, prompt = "claim" })
NativeRewards.GetTile():Update({ enabled = true, text = "Rank 1" })

-- the player's actions arrive as events
NativeRewards.AddEventHandler("claim", function(event)
    if MyServer.Claim(event.reward.rank, event.reward.track, event.reward.slot) then
        event.reward:Update({ owned = true, prompt = false })
    else
        event:Refuse("You can't claim this yet.")
    end
end)
```

## The game UI

The UI is the game's `rewards` UI app. Everything below was read from the UI files
(`rewards_launcher_flow`, the `season_rewards_*` screens and widgets, the pause menu's
`mpProgress` tile) and the game's own scripts (`net_season_rewards_*`, `net_main_offline`).

### App, entries and transitions

| | |
| --- | --- |
| App | `rewards` (`LAUNCH_UIAPP_BY_HASH_WITH_ENTRY`) |
| Event channel | `ui_event_channel_rewards` |
| Entries | none (the season page), `rewards_vip_startpoint` (the VIP purchase page; backing out goes to the season page), `rewards_vip` (the purchase page alone), `rewards_vip_info` (the pass's info page alone) |
| Transitions | `to_vip_pass_welcome` (after buying VIP), `to_vip_pass_purchase` (a VIP reward's link) |

The pause menu's Progress tile launches the app itself (with no entry, or `rewards_vip_info`),
and so does a toast's prompt (with the toast's entry). While the app isn't open, a watch
(`NativeLib.Watches`) notices such a launch and takes it over, or closes it when nothing is
set or an interrupt applies. Events read while the app isn't open show in the
`native_rewards_trace` convar's output; a toast's `FEED_MESSAGE_INTERACTED` is kept so the page
opens on the toast's rank.

### Datastore

The root container is `season_rewards_data`:

| Field | Kind | What |
| --- | --- | --- |
| `season_vip_pass_owned` | bool | the player has the VIP track (gold frame, VIP header) |
| `tooltipRawText` | string | the focused reward's tooltip; a refusal shows here in red |
| `infoScreenPage` | int | the VIP page: 0 purchase, 1 welcome, 2 info |
| `infoScreenBgTextureDict/Texture`, `infoScreenBgGradientTextureDict/Texture`, `infoScreenLogoTextureDict/Texture` | string | the VIP page's pictures |
| `infoScreenTitle` | label | the VIP page's title |
| `infoScreenBody1`, `infoScreenBody2` | string | its text; a refused VIP purchase shows in red in Body2 |
| `infoScreenBuyPromptText`, `infoScreenBuyPromptEnabled` | string, bool | the purchase prompt |

Under `progressPage`:

| Field | Kind | What |
| --- | --- | --- |
| `rank_list` (`rank_entry`), `vip_list` (`vip_entry`) | lists | five free rewards and ten VIP rewards (two rows of five) |
| `tabIndex`, `tabCount`, `tabName`, `startRank` | int, int, string, int | the page of five ranks, and the column to focus |
| `titleName`, `pass_more_info_label` | string, label | the header and the info link |
| `label`, `description` | label | the focused reward's name and description |
| `retailPrice`, `retailPriceColor`, `retailPriceLockVisible` | string, string, bool | the focused reward's price line |
| `rank_xp_text/visible/enabled`, `rank_total_xp_text/visible/enabled` | | the focused rank's XP line and the pass's total |
| `rank_slot_0`-`rank_slot_5`, `rank_slot_N_enabled` | string, bool | the ruler above the rewards (the rank before the page's first, then its five) |
| `largeTextureName`, `largeTextureTxd`, `largeTextureAlpha` | hash, hash, int | the focused reward's large picture, faded as the game fades it |
| `are_textures_loading` | bool | written `false` once the icons are requested |

Each reward container (`free_item_1`-`5`, `vip_item_1`-`10`) has `xpMax`, `xpValue`, `locked`,
`owned`, `textureTxd`, `textureName` and the dynamic list item's fields: `enabled`,
`event_channel_hash`, `select_hash`, `raw_text_entry`, `prompt_visible`, `prompt_enabled` and,
for VIP rewards, `link`.

Each reward has one prompt control (`selectableBuyTierControl` on `rewards_rank_item`,
`selectableJoinClubControl` on `rewards_vip_item`), held on Accept (`fwuiInputMessageAcceptHold`),
with `RawHintText`, `StartEnabled`, `HintVisible`, the event's channel and hash (and on VIP rewards
the flow link) bound to the dynamic list item's fields. So the season page's prompts are the
focused reward's one prompt, the Pass Info link (`hotkeyPassMoreInfo`, Toggle) and Back, as in Red
Dead Online; the purchase page has its own buy prompt (`confirmPrompt`).

In game the hint bar showed the other row's prompt of the focused column (free focused: the VIP
reward's Buy VIP; VIP focused: the free reward's Claim), while a tap of Accept still used the
focused reward's. So only the focused reward carries its prompt: on every focus the others' text,
`HintVisible`, hash and link are written empty in place (their `StartEnabled` stays, as the
control may read it only on insert), and with nothing focused every reward shows its own. Rows go
in with their own prompts; the page notes each row's prompt fields as it inserts it and inserts a
list again when one of its rows' own prompt fields changed (abilities found `StartEnabled` read
only on insert, AB64), before an open and on every write while open; a focused free reward keeps
its column through `startRank`. With `native_rewards_trace` on, the client prints every UI event
(type, hash, reward), each list's rows with their prompts as they go in, and the focused reward's
prompt.

The pause menu's tile is the `mpProgress` container: `progressRewardsTileTextureDictionary/Texture`,
`progressRewardsTileOverlay*`, `progressRewardsTileHasVip`, `progressRewardsTilePromptEnabled`,
`progressRewardsRankText(Color)` and `toolTip`.

### Events

| Event | Hash | Does |
| --- | --- | --- |
| `ITEM_FOCUSED` / `ITEM_UNFOCUSED` | | writes the focused reward's details |
| `ITEM_SELECTED` | `SR_UI_EVENT_RANK_ITEM`, `SR_UI_EVENT_VIP_ITEM` | a reward's `claim` prompt: the `claim` event |
| `ITEM_SELECTED` | `SR_UI_EVENT_RANK_ITEM_RANK_SKIP`, `SR_UI_EVENT_VIP_ITEM_RANK_SKIP` | a reward's `skip` prompt: the `skip` event |
| `ITEM_SELECTED` | `SR_UI_EVENT_SCREEN_VIP_PURCHASE`, `..._WELCOME`, `..._MORE_INFO` | writes that VIP page, the `info` event |
| `ITEM_SELECTED` | `SR_UI_EVENT_BUY_VIP_PASS` | the `buyVip` event; `to_vip_pass_welcome` once a handler sets `vip` |
| `TAB_PAGE_INCREMENT` / `_DECREMENT` | `SR_UI_EVENT_TAB_FILTER_PROGRESS` | refills both lists for the page the tab moved to |
| `FEED_MESSAGE_INTERACTED` | the toast's hash, the rank as its int | moves to the toast's rank |

The game's season texts (`SEASON_REWARDS_LABEL_*`) come from parsed season data, which RedM
doesn't load, so every text on the page is the resource's own.

## The pass, ranks, rewards and tile

Every key maps to one field; the docs site's [The Pass, Ranks & Rewards](../site/rewards/pass/passes.md)
lists the defaults.

| Handle | Key | Field |
| --- | --- | --- |
| pass | `vip` | `season_vip_pass_owned` |
| pass | `title` (else `name`) | `titleName` |
| pass | `moreInfo` (else "{name} Info") | `pass_more_info_label` |
| pass | `tooltip` | `tooltipRawText` with nothing focused (or a reward without one) |
| pass | `rankCount` | `tabCount` (rounded up to pages of five) |
| pass | `tabs[page]` (else "Ranks a-b") | `tabName` |
| pass | `rulerStartText`, `rulerStartEnabled` | `rank_slot_0` and its `_enabled` on the first page |
| pass | `totalText`, `totalVisible`, `totalEnabled` | `rank_total_xp_text/visible/enabled` |
| pass | `purchase/welcome/info` `Title`, `Body`, `Text` | `infoScreenTitle`, `infoScreenBody1`, `infoScreenBody2` |
| pass | `purchaseImage`, `welcomeImage`, `infoImage`, `gradientImage`, `logoImage` | `infoScreenBg*`, `infoScreenBgGradient*`, `infoScreenLogo*` |
| pass | `buyText`, `buyEnabled` | `infoScreenBuyPromptText/Enabled` (purchase page only) |
| pass | `ends` | `{date}` in the resource's own VIP page texts |
| pass | `name`, `vipName`, `color`, `toastImage` | the resource's own texts, the toasts' title, color and icon |
| rank | `rulerText`, `rulerEnabled` | `rank_slot_N`, `rank_slot_N_enabled` |
| rank | `progress`, `progressMin`, `progressMax` | its three rewards' `xpValue`, `xpMax` |
| rank | `progressText`, `progressEnabled` | `rank_xp_text`, `rank_xp_enabled` while one of its rewards is focused |
| reward | `icon` | `textureTxd`, `textureName` |
| reward | `locked`, `owned`, `enabled` | `locked`, `owned`, `dynamic_list_item_enabled` |
| reward | `prompt`, `promptText`, `promptEnabled` | `dynamic_list_item_select_hash`, `_raw_text_entry`, `_prompt_visible`, `_prompt_enabled`, and `_link` on VIP slots for `buyVip` |
| reward | `label`, `description` | `label`, `description` while focused |
| reward | `tooltip` | `tooltipRawText` while focused |
| reward | `priceText`, `priceColor`, `priceLock` | `retailPrice`, `retailPriceColor`, `retailPriceLockVisible` while focused |
| reward | `image` | `largeTexture*` while focused, faded as the game fades it |
| tile | `image`, `overlay`, `overlayVisible`, `vip`, `enabled`, `text`, `color`, `tooltip` | `mpProgress.progressRewardsTile*`, `progressRewardsRankText(Color)`, `toolTip` |

The rest are the resource's own bookkeeping: `tabIndex` and `startRank` (the page and the column
an open, a toast or the tab moves to), `infoScreenPage` (the VIP page the UI moved to),
`are_textures_loading`, `rank_xp_visible` (a reward is focused) and the lists' rows.

## Client API

| Call | Does |
| --- | --- |
| `NativeRewards.SetPass(def)`, `GetPass()`, `ClearPass()` | the pass's handle; it goes when the resource that set it stops |
| `pass:GetRank(n)`, `rank:GetReward(track, slot?)` | rank and reward handles (`reward.rank`, `.track`, `.slot`) |
| `NativeRewards.GetTile()` | the tile's handle; reset when the resource that set it last stops |
| `handle:Set(key, value)`, `handle:Set<Key>(value)`, `handle:Set(table)`, `handle:Update(table)`, `handle:Get(key)`, `handle:Get<Key>()` | every key |
| `pass:ShowRankUp(rank, options?)`, `pass:ShowNewPass(options?)` | the toasts, in the pass's `color`; `options.text`, and `options.page` for the new pass |
| `NativeRewards.Open(options?)` | `page` (`vip`, `buy`, `info`), `rank`, `interrupts`; returns `false` and `"open"`, `"busy"`, `"disabled"`, `"noPass"`, `"unknownPage"`, `"stopped"` or an interrupt |
| `NativeRewards.Close()`, `IsOpen()`, `SetDebug(on)`, `GetGameText(key)` | |
| `NativeRewards.AddEventHandler(name, handler)` | `open`, `close` (`reason`), `focus` (`rank`, `reward`), `page` (`page`), `info` (`page`), `claim`, `skip` (`rank`, `reward`), `buyVip`, `start`; every event has `pass` |

Action events carry `event:Refuse(text)`, which shows the text in red as the tooltip until the
focus moves, or under the purchase page's text.

## Server API

`server_script "@native-rewards/server/api.lua"`: `NativeRewards.OpenFor(player, options?)` and
`NativeRewards.CloseFor(player)`. Everything else is set on the client.

## Config

`config.lua` (client): `sounds` (`claim` when a reward is owned and `vip` when the VIP track is
given while the page is open, `toast`), and `screenEffect`. It also sets the
library settings it needs (the `"menu"` interrupts preset, which leaves pause off as the pause
menu opens the page). The old tile timings and toast switches went to the example.

## What happens on each action

| Player does | Resource |
| --- | --- |
| Open (tile, toast, `Open`) | writes the page, launches or takes over the app, `open` (and `info` on a VIP entry) |
| Focus a reward | writes its name, description, tooltip, price line, its rank's line, the large picture, `focus` |
| Use a reward's `claim` or `skip` prompt | `claim` or `skip` |
| Use a VIP reward's `buyVip` prompt | the game's link to the purchase page; `info` |
| Use the purchase page's buy prompt | `buyVip`; once a handler sets `vip`, the welcome page |
| Change page | refills both lists, `page` |
| A toast's prompt | moves to its rank |

Nothing changes until a handler sets a property; the page redraws on the next frame and the tile
right away.

## Texts

The game's season texts (`SEASON_REWARDS_LABEL_*`) come from season data RedM doesn't load, so the
texts a resource leaves unset are the resource's own (`native-rewards/locales/en.lua`, English
only): the info link, the tabs, the prompts, the VIP pages (with `{name}`, `{vipName}`, `{date}`)
and the toasts. A text a resource sets shows as it is. The example's own texts (the title, the
lines, the tooltips, the tile, refusals) are in its own locale.

## Resource layout

```
native-rewards/
  fxmanifest.lua       dependency native-lib, client only
  config.lua           sounds, screen effect, and every setting native-lib reads
  client/state.lua     the pass, its ranks and rewards, the tile, with their keys; the session
  client/texts.lua     the resource's own texts for keys left unset
  client/render.lua    the page and the tile, through NativeLib.Bind
  client/toasts.lua    the new-pass and rank-up toasts
  client/events.lua    the UI event handlers, the action events and refusals
  client/app.lua       open, close, taking over the game's launches, interrupts, the tile loop
  client/bridge.lua    exports and net events
  client/api.lua       NativeRewards and the handles, for other resources
  server/api.lua       OpenFor and CloseFor
[examples]/example-rewards/   a pass of twenty ranks; its server keeps the dates, XP, VIP, claims,
                              a wallet and an inventory (KVP + memory); its client sets every
                              property and the tile
tests/native-rewards/          the offline tests; tests/example-rewards/ for the example
docs/site/rewards/             the docs site section
```

## Testing

- **Tests** (`tests/native-rewards/pass_test.lua`, `tests/native-rewards/app_test.lua`,
  `tests/example-rewards/rewards_command_test.lua`; CI step "Unit tests"): every definition and
  setter refusal, the three setter forms, every property to its datastore field, nothing worked
  out from another property, every action event and its refusal, stale and turned-off prompts sending nothing, the
  focused reward's prompt per state (claimable, claimed, locked VIP, empty) and rows inserted again
  when their prompt changed (open or closed), the VIP pages and the
  welcome move, the toasts, the page tab, the tile, the game's own launch, interrupts,
  OpenFor/CloseFor, a consumer's pass and tile going when it stops, then example-rewards (XP,
  claiming, refusals, the VIP track, dates and the tile, KVP) and a restart.
- **In game**: tested, see [in-game-results.md](../notes/in-game-results.md).

## In-game answers

Round 1 (RW1-RW55, 2026-10-29): the tile, the season page, its tabs, focus pictures, prompts,
claims, rank buying, the VIP pages and every entry, toasts, dates, interrupts and restarts work.
Changes after it:

- Buying a rank played no sound (RW23): the page now plays `Config.sounds.rank` when a rank's ruler
  lights while it is open.
- A prompt the wallet can't pay for should be disabled rather than refused (RW24, Senexis): the
  example sets `promptEnabled` and `buyEnabled` from the wallet the server sends.
- Gold prices show the game's gold bar icon (`℅`, as `SHOP_BUY_WITH_GOLD` writes it) rather than
  "Gold Bars" (RW30).
- A tile no resource set now says there are no active passes (RW44).
- Moving the pass's start ahead left the old progress (RW46): the example now counts passes, and
  a state from an earlier pass starts over.
- Restarting native-rewards also stops example-rewards, which depends on it (RW52); that is
  FiveM's dependency rule.
- Setting `vip` after backing out of the purchase page still moved to the welcome page (RW54, open
  question 3). Backing out sends no event (the flow's link is a plain backward link); the page
  now traces focus and the VIP page, and round 2 checks it.

Round 2 (RW56-RW64, 2026-10-29): all pass. The rank sound plays, prompts the wallet can't pay
show disabled and turn usable once it can, the gold bar icon shows, the tile says there are no
active passes, a new pass starts at rank 0 (moving the start back doesn't), and the toast's prompt
opens the demos again and keeps them open. Setting `vip` after backing out of the purchase page no
longer jumps to the welcome page (RW60).

Found 2026-12-02 (rank 7 without the VIP track): the free Rank 3 reward, ready to claim, showed
Buy Example VIP Pass rather than Claim, a tap of Accept claimed it and a hold opened the purchase
page; on opening, a locked VIP reward showed Claim. Inserting a list again when a row's prompt
changed (f48b3dce) didn't fix it: the hint bar shows the prompt of the other row in the focused
column. The page now hides every prompt but the focused reward's, traces the UI events and the
prompts, and the example gives an empty VIP slot no Buy VIP prompt. Waiting for an in-game check.

## Open questions

1. **Prompt hashes and links.** Answered (round 1): every prompt does what it says.
2. **Entries.** Answered (round 1): every entry opens as it should.
3. **Leaving a VIP page.** Answered (RW60): the season page shows again once a reward has the
   focus, and a `vip` set then stays on it.
4. **Gold prices.** Answered (RW30): the gold bar icon `℅`.
