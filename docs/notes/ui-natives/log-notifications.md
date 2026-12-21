# Log notifications, invites and toasts over menus

How the pause menu's Log gets its "Log Updated" toast, its Notifications tab and the MP invites,
and how a toast draws over a menu. Sources: the decompiled `script_rel` and `script_mp_rel`
scripts and the UI XML (`Flows`, `Screens`, `Widgets`), and the in-game run of 2026-12-03, which
wins where it differs. Paths below are under the extracted game data; line numbers are those of
the decompiled `.c` files.

## Opening the player menu

- **SP:** `UiApps.Launch("player_menu", "sp")` opens the Log directly, with the tabs Tasks,
  Challenges, Notifications and Invites (Q and E switch). The script's own menu ids map to flow
  entries in `player_menu.c:332-342`: 0 `sp`, 3 `sp_notifications`, 4 `sp_post_office`, 5
  `sp_missions`. In game `sp_notifications` still opened on Tasks.
- **MP:** `UiApps.Launch("player_menu", "mp")` opens the root list (Players, Invites, Telegrams,
  Pinned, Log, Daily Challenges, ...); Down four times and Enter opens Log (tabs Tasks and
  Notifications). `mp_invites` opens the Invites list directly.
- Both menus read the same UiLog data and the same notification list: what a script adds shows in
  both. The MP menu keeps a removed entry listed until it is reopened; the SP menu drops it at
  once. Neither menu shows the cached objective, the pinned flag, the completed flag, the
  completion rating or the Total Take rows (MP's Pinned stays "No Pinned Items"; MP titles the
  objective page "Mission Rating" whatever the rating call says).
- A `UiLog.PostNotification` in the same tick as a `player_menu` launch is dropped when there are
  two or more of them (one survives); a `Wait(0)` between the posts and the launch fixes it.

## The "Log Updated" toast

Adding or updating an entry raises nothing by itself: no UILOG native posts a toast, plays a
sound or sets a "new" marker (verified in game; the entry widgets bind no unseen field). The
scripts post the toast themselves, straight after the UILOG calls (`gang3.c:32463-32547`,
`player_menu.c:3700-3800`):

1. `UILOG_SET_PENDING_DETAILS_ID(1, entryId)` after the entry is built.
2. One `_UI_FEED_POST_SAMPLE_TOAST` through `func_244` (`player_menu.c:6886-6906`): data
   duration -2, soundset `Mission_Complete_Sounds`, sound `Mission_Complete_Enter`, app
   `PLAYER_MENU`, entry `SP_MISSIONS`, prompt `COL_CTX_PLAYER_LOG` ("Hold ~INPUT_FEED_INTERACT~
   for details"); display title "Log Updated" (`COL_ALL_LOG_UPDATED`), the entry's name as the
   body, an icon such as `toast_log_blips` / `BLIP_RC_TREASURE_HUNTER`.

In game the toast shows at the top left, the prompt replaces the body after about 1 s, a stinger
plays about 1 s after the post, and holding F1 opens the player menu on the entry's Mission
Brief. The entry hash must be `SP_MISSIONS`: with `sp` the hold opens the Tasks list instead. A
toast with both sound slots 0 played no stinger.

## The Notifications tab

`_UILOG_POST_NOTIFICATION` fills `Log.Notifications.List`, the persisted twin of a toast; the
game posts it next to the toast (SP level-ups `gang3.c:83204`, MP `net_main_offline.c:127033`).
The row is `Widgets/sidemenu/notification_item_ymt.xml`: `title`, `body`, `texture`, `txd`,
`color`, `transition`, `selectable`.

- Newest first, in the SP and the MP Log alike; it works with the menu open or closed.
- Kind (+32): 1 rows show a Select hint, 4 rows are not selectable.
- Id (+40) of a kind 1 row picks the link Select runs: 1 opens Statistics > Progression
  (health), 2 the same screen for stamina, -1 the "PLAYER" character select (back out with
  Back; do not use it). The script's flow links are `to_notifications_weapon_details` and
  `to_game_invite_details` (`flow_sp_ymt.xml:96-101`).
- Delete (F) removes the focused row at once; Delete All needs a hold of Space and leaves "You
  have no pending notifications". The engine owns the list: the code events
  `SELECT_NOTIFICATION` and `DELETE_ALL_NOTIFICATIONS` on `UI_EVENT_CHANNEL_NOTIFICATIONS`
  (`log_root_ymt.xml:795-810`) reach no script, and no native clears or removes a row.
- To post a notification without a toast, call only the native; to show only a toast, skip it.
- The MP root's Invites entry is gated in script by `UNLOCK_IS_UNLOCKED(FEATURE_PM_NOTIFICATIONS)`
  (`player_menu.c:13175`, `func_468`), which writes `player_menu_data.player_menu_invites_enabled`.
  In RedM `UnlockIsUnlocked` is true for every hash, a made-up one included, and
  `UnlockSetUnlocked(hash, false)` does not change it, so the unlock cannot gate anything. The
  visible gate is the bool: with `player_menu_invites_enabled` false (and
  `player_menu_invites_icon_visible` false for the badge) the Invites row is greyed out, with
  both true it is white with the badge; without a `player_menu_data` container it is white with
  the badge. native-playermenu already writes both bools.

## MP invites through `invite_data`

Invites are not UILOG: they are a script-built databinding list, `ScriptDatastoreRoot.invite_data`
(`net_main_offline.c:62971-62986`, item build `func_2383` at `:68199-68259`). The datastore does
not exist in RedM unless a script creates it; the run built it with the Databinding natives:

- container `invite_data`: string `invite_count`, UI item list `invite_collection`, bool
  `isLastFocusedInviteFromPlayer`, container `current_invite_details` (`title`, `txd`, `texture`);
- one row container per invite: `dynamic_list_item_enabled`, `dynamic_list_item_visible`,
  `dynamic_list_item_raw_text_entry`, `dynamic_list_item_secondary_raw_text_entry`,
  `dynamic_list_item_main_img_texture_dic`, `dynamic_list_item_main_img_texture` (hashes),
  `inviteSupportsDetailsView`, `dynamic_list_item_prompt_r3_visible`,
  `dynamic_list_item_prompt_r3_text`;
- the row inserted with `InsertUiItemToListFromContextStringAlias(list, 0, "pm_invite_item", row)`.

It shows in the SP Log > Invites tab (icon, two lines, hints View Profile (Tab), Delete (F),
Select) and in the MP Invites list. The events arrive on the UI channel `PLAYER_MENU` as
ITEM_SELECTED (-1203660660), read with `UiEvents`:

| Input | int | hash | datastore |
| --- | --- | --- | --- |
| Select (details view off) | 0 | `PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT` (290710310) | the row container |
| View Profile (Tab) | 0 | `PLAYER_MENU_INVITE_ITEM_R3_EVENT` (110545328) | 0 |
| Delete (F) in the list | 3 | `PLAYER_MENU_INVITE_ITEM_DELETION_EVENT` (-2111588953) | 0 |
| View (details view on) | 0 | `PLAYER_MENU_INVITE_ITEM_VIEW_DETAILS` (1685218753) | the row container |
| Accept on the details screen | 2 | `PLAYER_MENU_INVITE_ITEM_SELECTION_EVENT` (1376722231) | 0 |
| Decline on the details screen | 2 | `..._DELETION_EVENT` | 0 |

Focus also sends ITEM_FOCUSED (-1740156697) and -632467210 with the row.

- **The script must remove rows.** Delete and Decline only raise the event; the row stays until
  the script calls `RemoveBindingArrayItemByDataContextId(list, row)` (the game does this, then
  lowers `invite_count`).
- With `inviteSupportsDetailsView` true the SP hint reads "View" but the screen does not change
  (the SP flow has no `view_invite_details` link); in MP, View opens the game invite details
  screen with `current_invite_details`, Decline (F), Accept and Back. Accept stays on the screen.
- Who handles the events (MP `player_menu.c`): list Select, `..._SCRIPT_EVENT`, runs `func_132`
  (`:5027`), which accepts by `invite_script_type` (6 job, 16/17 gang, 20 player, 10 posse, 1
  session, 19 clan) and then removes the row (`func_605`, `:17037`); Decline, `..._DELETION_EVENT`,
  runs `func_134` (`:5142`) and the same removal. The datastore of the deletion event is 0 in game,
  so a Lua handler remembers the row from ITEM_FOCUSED, as the script does. The details Accept,
  `..._SELECTION_EVENT`, has **no handler in any SP or MP script**: it arrives as int 2 with
  datastore 0 and the screen stays, so a Lua handler treats it as accept for the row stored on
  focus or on VIEW_DETAILS (native-playermenu maps it to `invites.accept`).
- The invite toast: link hash 778915895 with prompt `NM_TI_ACCEPT_INVITE` shows "Hold F1 to
  accept Invite", but holding does nothing and no event arrives (it is not an app link in
  RedM). App `PLAYER_MENU` with entry `mp_invites` and prompt `NM_TI_VIEW_INVITE` opens the MP
  Invites list: use that for a working "view invite" toast. The prompt text shows literally, so
  pass resolved text, not the label key.

## Toasts over menus

The game has two toast feeds on the same channel (`kFeedChannel_Toast`):

- The ordinary `ToastMessageFeed` (`Widgets/hud/feeds/toast_feed_ymt.xml`), instanced in the
  HUD movie (`Screens/hud/hud_ymt.xml:79`, Depth 10) under the visibility slot
  `HUD_VISIBILITY_SLOT_FEED_TOAST`. The pause menu and the player menus hide it: a toast posted
  meanwhile stays queued (state 1) and shows after the menu closes.
- The LHM feed `LHMToastMessageFeed` (`lhm_toast_feed_ymt.xml`), instanced in a second movie view,
  `HudTopMost` (`hud_ymt.xml:906-923`, `TopDraw = true`, Depth 1), under
  `HUD_VISIBILITY_SLOT_FEED_LHM_TOAST` with `CategoryFilterFlags` Invite and FME. The Rewards,
  Coupons and Role Progression hosts instance the same pair (`attach_toast_feed_ymt.xml`).

In game, display slot +0 = 1 (`highPriority = true` in `Feed.PostToast`, a feed message category,
see [feed-categories.md](feed-categories.md)) alone routes a toast
to the over-menu layer: it drew over the pause menu, the SP player menu and the MP player menu,
at the top left on a darker background, while the same toast with 0 stayed hidden. The invite
event fields, the app link and the prompt made no difference. The scripts set +0 to 1 only on
invite toasts, so the engine probably tags that as the Invite category (inferred). Holding F1
on a priority toast with app `PLAYER_MENU` / entry `mp_invites` while the MP menu is open
switched the open menu to the Invites list and dismissed the toast.

## Unknown

- Whether the engine shows a "new" badge or count for unseen entries or notifications (no
  binding found, none seen).
- Whether the Notifications list is capped, and whether it persists across sessions.
- The feed's hold-to-accept for link hash 778915895 (nothing handles it in RedM).
- Whether a toast with sound slots 0 is silent in every case (one recording).
