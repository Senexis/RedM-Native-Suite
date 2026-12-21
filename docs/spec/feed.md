# Feed messages (NativeLib.Feed)

Status: **built**; the in-game test set [testing/feed.md](../testing/feed.md) hasn't run yet.

What `NativeLib.Feed` posts, the structs each native takes, and what is still unknown. Every fact
below comes from the game's scripts (`script_mp_rel` and `script_rel`: every call of every feed
native, with the values its callers pass) or the feed widgets in `Widgets/hud/feeds/`. Senexis's
research notes (transactions, toasts, sticky feeds, 2026-10-31) were checked against them
afterwards; where the scripts don't back a note up, it is listed under
[What the notes say that the scripts don't](#what-the-notes-say-that-the-scripts-don-t). The
library keeps every option the notes found (`immediate`, `highPriority`, the rank-up icon's
color, `quality`, held buttons, `onCleared`), so the feed's whole surface is there.

None of these go through a databinding: each native takes a data struct and a display struct
of 8-byte slots and returns the message's id. The structs are bigger than the decompiler shows;
the sizes below are the ones the scripts' locals reserve. Every post also takes `dataSlots`,
`displaySlots` and `flags`, so the unknown slots below can be tried without a library change.

## Natives and better names

The database names that start with `_` are guesses. What each one does in the scripts, and the
name we suggest:

| Hash | Database name | Suggested name | Our call |
| --- | --- | --- | --- |
| `0x26E87218390E6729` | `_UI_FEED_POST_SAMPLE_TOAST` | `UI_FEED_POST_TOAST` | `Feed.PostToast` |
| `0xC927890AA64E9661` | `_UI_FEED_POST_SAMPLE_NOTIFICATION` | `UI_FEED_POST_DUAL_LAYER_TOAST` (an icon over a background) | `Feed.PostToast` with `background` |
| `0xAFF5BE9BA496CE40` | `_0xAFF5BE9BA496CE40` | `UI_FEED_POST_COLLECTOR_TOAST` (app `COLLECTORS`, a category hash after the flags) | `Feed.PostToast` with `collection` |
| `0x38838A646FB30AAE` | `_UI_FEED_POST_SAMPLE_TOAST_WITH_APP_LINK` | `UI_FEED_POST_COMPENDIUM_TOAST` (only the naturalist trade-in toasts post it) | `Feed.PostToast` with `appLink` |
| `0x18D6869FBFFEC0F8` | `_0x18D6869FBFFEC0F8` | `UI_FEED_POST_TIP_TOAST` (only the story's shop robbery tips post it, with `robbery_tip_wipe_on`) | `Feed.PostToast` with `tip` |
| `0x3F9FDDBA79117C69` | `_UI_FEED_POST_RANKUP_TOAST` | `UI_FEED_POST_BADGE_TOAST` (the badge is any text) | `Feed.PostRankUp` |
| `0xB249EBCB30DD88E0` | `_UI_FEED_POST_SAMPLE_TOAST_RIGHT` | `UI_FEED_POST_TRANSACTION` | `Feed.PostTransaction` |
| `0x860DDFE97CC94DF0` | `_UI_FEED_POST_ONE_TEXT_SHARD` | as it is | `Feed.PostShard` |
| `0xA6F4216AB10EB08E` | `_UI_FEED_POST_TWO_TEXT_SHARD` | as it is | `Feed.PostShard` with a line |
| `0x02BCC0FE9EBA3529` | `_UI_FEED_POST_THREE_TEXT_SHARD` | as it is | `Feed.PostShard` with two lines |
| `0x8D1249BD28791878` | `_UI_FEED_POST_GAME_UPDATE_SHARD` | as it is | `Feed.PostGameUpdate` |
| `0x2024F4F333095FB1` | `_UI_FEED_POST_MISSION_NAME` | as it is | `Feed.PostMissionName` |
| `0x893128CDB4B81FBB` | `_UI_FEED_POST_RETICLE_MESSAGE` | as it is | `Feed.PostReticleMessage` |
| `0xC48152BC6B3E821C` | `_UI_FEED_POST_VOICE_CHAT_FEED` | as it is | `Feed.PostVoiceChat` |
| `0x049D5C615BD38BAD` | `_UI_FEED_POST_HELP_TEXT` | as it is | `Feed.PostHelp` |
| `0xB2920B9760F0F36B` | `_UI_FEED_POST_FEED_TICKER` | `UI_FEED_POST_TICKER`; gives the ticker's id; clearing it early with `Feed.Remove` is (unverified) | `Feed.PostTicker` |
| `0x4E88A65968A55C78` | `_0x4E88A65968A55C78` | `UI_FEED_FIND_HELP_TEXT` (a struct of 2 slots, the text in slot 2; gives the notice's id, which the scripts clear) | `Feed.FindHelp` |
| `0x0FD07141AD048AAE` | `_0x0FD07141AD048AAE` | unknown; the same struct, only `beat_animal_attack` calls it | `Feed.FindMessage` |
| `0x6035E8FBCA32AC5E` | `_UI_FEED_CLEAR_ALL_CHANNELS` | as it is | `Feed.ClearAll` |
| `0xB7223B91CD6B7E07` | `_0xB7223B91CD6B7E07` | unknown; the scripts hold a shard back while it gives false on the shards channel | `Feed.IsChannelReady` |
| `0x6D85126F6CCF02C9` | `_0x6D85126F6CCF02C9` | unknown; called once, on the reticle channel with 7 and true, before the channel is cleared | `Feed.SetChannelValue` |
| `0x339E16B41780FC35` | `_UI_STICKY_FEED_CREATE_WARNING_MESSAGE` | as it is | `Feed.PostAlert` |
| `0x9F2CC2439A04E7BA` | `_UI_STICKY_FEED_CREATE_ERROR_MESSAGE` | as it is | `Feed.PostAlert`, `style = "error"` |
| `0x815C4065AE6E6071` | `_UI_STICKY_FEED_CREATE_DEATH_FAIL_MESSAGE` | as it is | `Feed.PostAlert`, `style = "death"` |
| `0xBC6F454E310124DA` | `_UI_STICKY_FEED_UPDATE_MESSAGE` | as it is | `Feed.UpdateAlert` |
| `0x07954320D77F6A3D` | `_UI_STICKY_FEED_GET_MESSAGE_STATE` | as it is; 0 to 6, 4 or lower still shows (the other states' meaning is (unverified)) | `Feed.GetAlertState`, `Feed.IsAlertShowing` |
| `0xC5C395C60B542A3C` | `_UI_STICKY_FEED_IS_CHANNEL_ACTIVE` | as it is | `Feed.IsStickyChannelActive` |

## The data struct (13 slots)

Every feed post but the alerts starts with it. What the scripts' callers pass, across every call:

| Slot | What | The scripts |
| --- | --- | --- |
| 1 | Duration (ms) | -2 (the feed's own) in most toasts and every shard; 8000, 5000, 4000 in others; transactions always 450 |
| 2, 3 | Sound set, sound name (strings) | `Mission_Complete_Sounds`/`Mission_Complete_Enter` (story toasts), `HUD_Toast_Soundset`/`Toast_On` (online toasts), `Transaction_Feed_Sounds`/`Transaction_Positive` or `_Negative`, `Honor_Display_Sounds`; often 0 |
| 4 | Show at once (`immediate`, per the notes) | Toasts: 0, or 1 on the story's Mission Complete toasts. Transactions: 0 |
| 5, 6 | UI app and entry the prompt launches (hashes) | `PLAYER_MENU`/`SP_MISSIONS`, `STATS_MENU`, `help_menu`, `REWARDS`, `COLLECTORS`/`COLLECTORS_BAG_DETAILS`; -1 for no entry |
| 7 | Interaction text | "Hold ~INPUT_FEED_INTERACT~ for details", "... to view Invite"; the toast templates' `TXT_InteractiveText` |
| 8, 9 | Unknown | Never set |
| 10 | UI event channel (hash) | `PLAYER_MENU`, `GAMEPLAY` |
| 11 | Databinding entry the event carries | The invite's entry in the player menu's list |
| 12 | The event's hash | `778915895` (invites), `1511356879`, `1126679425` (ability cards) |
| 13 | The event's int | |

The prompt's event arrives on its channel with the event in slot 1, the int in slot 2, the hash in
slot 3 and the entry in slot 4, as `player_menu` reads it.

## Display structs

**Toast (8 slots):** 1 feed message category index (the `category` option, 0 to 7; `highPriority` writes 1, as invite toasts; 0 elsewhere; 8 and above never show), 2 title, 3 text, 4 0, 5 icon
dictionary hash, 6 icon texture hash, 7 icon color hash (`COLOR_VIP` on the season pass rank-up
toast, `COLOR_WHITE` by default), 8 unknown (1, but 0 when the icon is a ped headshot).

**Dual-layer toast (10 slots):** 1-6 as a toast, 7 background dictionary hash, 8 background
texture hash, 9 background color hash, 10 as a toast's slot 8. The scripts' only one is the ability
card toast: icon dictionary `370323314` (name unknown) with `ABILITY_CARDS_ICON_*`, background
`ABILITY_CARDS_BACKGROUND` in `ABILITY_CARD_<CATEGORY>_TIER_<n>`.

`hud/feeds/toast/toast_feed` gives the plain toast two enter animations: `Toast_Enter`
(`StandardToastMessage`), which scrolls `PAN_BodyText` up by its height from `TXT_Body` to
`TXT_InteractiveText`, and `SingleToast_Enter` (`NonInteractiveToastMessage`), which doesn't. The
dual-layer toast has only `DualLayerTextureToastMessage`, whose `Dual_Layer_Toast_Enter` always
scrolls; no other feed lists it. So without a prompt `Feed.PostToast` writes the dual-layer toast's
`interactionText`, or its text again, to data slot 7, and the second line never goes empty.

**Rank-up (8 slots):** as a toast, slot 4 the badge text (the rank as a string; the template's
`TXT_RankLevel`). The scripts never set slot 7; the library puts the icon's color there, as a toast's.

**Transaction (7 slots):** 2 text, 3 icon dictionary (a string, not a hash: the template's
converter picks the icon's style from it, `HUD_TRANSACTION_INVENTORY_ITEM`, `_WEAPON`, `_AMMO` or
`_ITEM_TYPE`), 4 icon texture hash, 5 1 for an item lost or bad honor, 6 color hash, 7 quality stars (`quality`, per the notes; always 0 in the scripts).
The template also has an `IMG_TransactionQuality` image from the `blips` dictionary, which shows
only with a texture.

**Shards (7 slots):** 2 heading, 3 first line, 4 second line. One text: slot 2. **Game update
(3 slots):** 2 text, 3 color hash (the leader's posse color). **Voice chat (3 slots):** 2 the name,
3 its color. **Mission name (3):** 2 text. **Reticle message (3):** 2 text, 3 1 for the special
template (races' points) or 0 for the simple one.

## Trailing arguments

| Native | Arguments after the structs | The scripts pass |
| --- | --- | --- |
| Toast, dual-layer, rank-up, tip | two booleans | 1, 1 (0 as the second once) |
| Collector | two booleans, then the collector's category hash | 1, 1, `WEEKLY_COLLECTABLES` |
| Compendium (app link) | two booleans, then a third | 1, 1, 0 |
| Two-text shard | two booleans | 1, 1 |
| Three-text shard | three booleans | 1, 1, 1 |
| Transaction | one boolean | 1 (0 in a few) |
| Every other post | one boolean | 1 (0 in races' reticle messages) |

## When a post gives id 0

The game refuses a post (id 0, nothing shows) when its channel's post condition in
`data/ui/feeds/timedchannels.ymt` fails, or when no feed widget on screen reads the channel.
Two of ours hit this outside Red Dead Online (in-game round 2: FD4, FD45 printed id 0):

- **Game updates** post on `kFeedChannel_ScoretimerMessage` (12; the events clear 12 when they
  end). Its widget, `scoretimer_message_feed` (template `PNL_GameUpdateContent`, texture
  `SHARD_GAME_UPDATE`, animations `GameUpdate_Enter`/`_Exit`), is instanced only by
  `mp_hud/central_info_scene`, which `scoretimer_preloader_flow` loads: the score timer native-hud
  shows. The events post theirs (`func_530` in `fme_archery`: duration -2, no sound, flag 1, the
  struct exactly as ours) while their timer shows. So a game update needs a native-hud HUD on
  screen; `example-feed`'s `update` shows a timer first and posts until the scene takes it.
- **Voice chat** posts on `kFeedChannel_VoiceChat`, whose post condition is
  `audio.voice.voiceChatEnabled` = true: the Settings, Audio, Voice Chat setting (profile stat
  `AudioVoiceEnabled`). With voice chat off the post gives 0.

`_0x4E88A65968A55C78` (find a notice) gave 0 for a notice posted as a literal var string (FD46):
the scripts post and find their notices by text key (`bathing` passes `"BATH_GOTO_BATH"` to both),
so a literal isn't matched. `Feed.PostHelp` now keeps each notice's id by its text and
`Feed.FindHelp` answers from that first, calling the native only for other texts.

## Sticky alerts (data 19 slots)

| Slot | What | The scripts |
| --- | --- | --- |
| 1, 2 | Sound set, sound name | `""` or `DEATH_FAIL_RESPAWN_SOUNDS`/`TITLE_SCREEN_ENTER`, `HUD_PENALTY_SOUNDSET`/`HUD_FAIL` |
| 3 | Unknown | 0, or 4 on the story's mission-fail screen |
| 4, 8, 12, 16 | The four buttons' text hashes | `IB_OK`, `IB_EXIT`, `IB_YES`, `IB_NO`, `IB_ACCEPT`, `IB_CANCEL`, `MG_CFG_CANCEL`, `INPUT_FRONTEND_CANCEL`, the mission-fail screen's "Retry Checkpoint" and others: any text key |
| 5, 6, 9, 10, ... | Unknown | Always 0 |
| 7, 11, 15, 19 | Held button (`held`, per the notes) | 0, or 1 on every button of the story's mission-fail screen |

Display (4 slots): warning 1 0, 2 unknown (0, or 2 on one jail warning), 3 title, 4 text; error 1
0, 2 title, 3 text; death 1 0, 2 title.

The scripts read the buttons from `INPUT_STICKY_FEED_ACCEPT`, `_CANCEL`, `_X` and `_Y` (accept,
back, option, optionAlt), or from UI events: `WARNING_FEED` (warnings), `STATUS_ALERT_FEED` (the
online tutorial), as `ITEM_SELECTED` with the alert's id in slot 2 and
`UI_STICKY_FEED_BUTTON_TYPE_ACCEPT`, `_BACK`, `_OPTION` or `_OPTION_ALT` in slot 3. They ignore a press in the alert's first 250 ms, and clear the alert themselves after
one. No script reads `STICKY_FEED_CLEARED`.

## Not built

- The transport feed (`transport_feed`, channel 8): no script posts to it; the game fills it.
- The score timer messages and the ticker with an icon (`ticker_with_icon_template`): no native
  found that posts them.

## What the notes say that the scripts don't

The library keeps each of these as an option; the test set checks them in game
([docs/testing/feed.md](../testing/feed.md)):

| Note | The scripts |
| --- | --- |
| Toast data slot 4 shows the toast at once instead of queuing it | Set to 1 only on the story's Mission Complete toasts |
| Toast display slot 1 is a feed message category index | 0, and 1 only on invite toasts; in game 1 draws over menus (see ui-natives/feed-categories) |
| Rank-up display slot 7 is the icon's color | Never set (it is on a toast) |
| Rank-up toasts play the rank-up sound as well | Nothing in the scripts shows it |
| Transaction display slot 7 is 0-3 quality stars | Always 0; the template's quality image is a `blips` texture |
| Transaction icon sizes (96x96, 96x48, 32x32) | The template only gives each dictionary's style; the sizes are in the styles |
| Sticky alert slots 7, 11, 15 and 19 make a button held | 1 only on the mission-fail screen's buttons |
| A literal button text shows blank | The slot takes a hash, so a text needs a text key |
| The title shows in capitals | Nothing in the scripts shows it |
| A death alert has no sound without one | Every death alert in the scripts gives one, so they don't show it |
| `STICKY_FEED_CLEARED` says the game cleared an alert | No script reads it |
| The app link toast's last argument is a hash (a naturalist tab) | It is a boolean: 0 |
| Ability card toast textures `toast_mp_ability_combat` and `toast_mp_ability_bg` in `hud_toasts` | The scripts' card uses `ABILITY_CARDS_ICON_*` and `ABILITY_CARDS_BACKGROUND` in dictionary `370323314` |
| Button texts `IB_RESTART` | No script uses it (`IB_RETRY` exists) |

What the notes got right, and the scripts confirm: the data struct's duration, sounds, app, entry,
interaction text and script event (channel, entry, hash, int); the toast's title, text, icon and
icon color; the badge; the dual layer's background and its color; the transaction's text,
dictionary as a string, texture, negative and color; the alerts' four button slots and their
order, the displays' title and text slots, the `ITEM_SELECTED` event with the alert's id and the
button's type, and that the alert stays until the script clears it.

## Open questions

1. Toast data slot 4 and display slot 1: what do 1 and 0 change?
2. Toast display slot 8 (10 with a background): what does 0 do with a dictionary texture?
3. The sticky alert's slot 3 (4) and the buttons' slots 7, 11, 15, 19 (1): what do they change
   on the mission-fail screen?
4. Transaction display slot 7: does a number show the quality image?
5. The trailing booleans of every post (the scripts pass 1): what does 0 change?
6. `0x18D6869FBFFEC0F8`: what the tip toast shows differently from a toast.
