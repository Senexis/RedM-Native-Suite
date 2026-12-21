# native-lobby

Status: **built**, tested. The in-game runs (LO1-LO51, the LO47-LO48 retest and LP1-LP47) were on
2026-11-29 ([in-game-results.md](../notes/in-game-results.md)); what they showed is under
[In-game answers](#in-game-answers). No test set is left.

`native-lobby` shows the game's lobbies menu, the pre-match lobby Red Dead Online opens before a
showdown or a mission (`net_mc_vs_mission_intro`). The core is UI only: a handle for each fixed
element (the main page's rows, the prompts, the timers, the game options, the player options),
lists the resource gives (teams, players, outfits and each side page's rows), the side pages'
tabs, the weapon loadout's slots, the lobby's own keys, Open and Close, and an event for
everything the player does. It matchmakes nothing, keeps no teams and starts no match.
`example-lobby` plays a team shootout lobby on it.

## The game's UI

The app is `lobbies_menu` (`LAUNCH_UIAPP_BY_HASH_WITH_ENTRY(LOBBIES_MENU, DEFAULT_ENTRY)`), with
the flow `pm_flow_lobby_launcher` (`Flows/pm_flow_lobby_launcher_ymt.xml`) and its state machine
`LOBBIES_MENU`. The script asks for `TO_LOBBY` once the app runs; the main page's activity is
`LOBBY_MAIN`. `pm_flow_lobby` (`Flows/pm_flow_lobby_ymt.xml`) holds the pages and
`lobby/pm_flow_lobby_player_options` the player options. The frame is `sidemenus/host_lobby`,
the same frame the mission info screen uses ([missioninfo.md](missioninfo.md)): both read
`lobby_data`, so only one of the two shows at a time.

The script's datastore roots, each a container of `ScriptDatastoreRoot`:

| Root | What it holds | native-lobby |
| --- | --- | --- |
| `lobby_data` | The title, subtitle, footer, wallet and ammo, the start and teams lock timers, the team tab (`filterCount`, `filterIndex`, `team_name`, `team_member_count`), Ready Up, the queue, the nominate tip and mission card, the details photo | Every field |
| `lobby_main_menu_data` | Each main page row's `_visible` and `_enabled`, the teams and roles steppers (containers of their own), Join Team, the backfill toggle's text, the invites badge, the nominate icon | Every field |
| `lobby_player_data` | `Player_List_Root_<n>`, the players page's list (`pm_dynamic_player_entry` rows); the invite players page shows the same list, with its own tabs (`filterCount`, `filterIndex`, `invite_filter`), `show_gamercard_visible`, and a second counter and pair of arrows (`player_list_count_displayed`, `player_list_display_manual_scroll_lines`, `display_scroll_arrow_top`, `_bottom`, `player_list_current_index`, `player_list_total_count`) that the game's script turns off, the left / right prompt (`dynamic_list_item_prompt_dpad_left_right_text`, `_enabled`, `_visible`) and the empty list's text (`player_list_info_text`, a text key); the players page's Show Stable prompt (`show_stable_text`, `show_stable_visible`) | Every field but the list's `Size`; the list holds the players or the invitees, after the row picked last; the second counter and arrows are off |
| `lobby_player_options` | The player options page's rows (invite, kick and its vote count, add and remove friend, profile, report, mute) and the sub header (`menu_sub_header_player`) with the player's name and rank badge (`secondary_raw_text_entry`, `end_img_*`) | Every field |
| `lobby_details_data` | `job_description`, `playercount_requirement` | Every field |
| `lobby_game_options` | One stepper container per game option (`target_wins`, `target_score`, `time_limit`, `time_of_day`, `weather`, `camera_lock`, `timecycle`) | Every field |
| `lobby_outfits_data` | `Outfit_List_Root_<n>`, the outfits list (`pm_dynamic_text_and_end_image` rows) | Every field |
| `lobby_stable_data` | `lobby_stable_collection` (`pm_lobby_stable_horse_entry` rows), the tabs (`filterCount`, `filterIndex`, `filter_raw_text`) and the `horse_rpg_stats` panel (`horse_rpg_stat_type` `HRS_IT_STATS`/`HRS_IT_INFO`, the stats view has the speed and acceleration bars with their min and max and the handling text line; the info view has the type, breed, coat and gender text lines) | Every field (the panel follows the focus) |
| `lobby_starting_inventory_data` | `inventory_collection` (`pm_dynamic_text_and_end_image` rows) and the panel: `description_title` (a text key), `contents`, the cash price (`item_use_cash_price`, `item_dollar_price`, `item_cents_price`), the gold price (`item_use_gold_price`, `item_gold_price`), `item_is_affordable`, `item_info_visible` | Every field (the panel follows the focus) |
| `weapon_loadout_types_data` | Each slot's `secondaryText_<slot>` and `bEnabled_<slot>`, and `weapon_loadout_type_collection`, the weapons page's list (`pm_dynamic_text_and_end_image` rows) | Every field |
| `lobby_purchases_data` | `lobby_purchases_collection` (`lobby_purchases_list_item` rows), the tabs (`filterLabel` a text key) and the panel: `item_description`, `item_desc_visible`, `item_icon_visible` (shows the effects), the `item_effect` container (`menu_item_effects_container`, the RPG effect icons), `lobby_purchase_refill_price` (cents), its `_visible`, `_enabled` and `_text` (a text key) | Every field; `item_effect` as native-lib writes the shop's effects |
| `nominate_mission_data` | `nominate_mission_collection` (`pm_dynamic_text_header_multiline` rows, widget `0xC64D1515`: a 64 x 64 `LARGE_IMAGE` (`main_img_texture_dic`, `_texture`, tinted by `tertiary_color`), `IMG_OVERLAY_TICK` (`menu_textures` `MENU_ICON_TICK`) over its bottom right, one multiline rich `HEADER_TEXT` in `PM_TEXT_TITLE_COLOR_STATIC` (`raw_text_entry` or `text_label_entry`, colored by `main_color`), the select prompt `prompt_text`; no focus hash) and the tabs (`filterIndex`, `filterCount`, `filterLabel`; the tab bar hides at a `filterCount` of 0). The screen `0x7E42651D` (`lobby_nominate`) shows `MP_LOBBY_NOMINATE_NO_BOOKMARKS` while the list's `Size` is 0 | Every field; a mission's title and text go in the one text, joined by `~n~`; `color` and the image's tint are keys |
| `invite_data` | `invite_collection` (`pm_invite_item` rows), the tabs (`filter`), `invite_count` | Every field but `CURRENT_INVITE_DETAILS` (the details page the lobby's flow doesn't have) |

A stepper row is a `dynamic_list_item_*` container: `enabled`, `visible`, `main_color`,
`event_channel_hash`, `raw_text_entry`, and the stepper fields `option_stepper_items` (a string
or hash array), `option_stepper_visible`, `option_stepper_text_enabled`,
`option_stepper_current_hash`, `option_stepper_max_index`, `option_stepper_current_index`,
`left_chevron_enabled`, `right_chevron_enabled` and `option_stepper_index_change_ui_event_hash`.
The UI writes `option_stepper_current_index` back as the player turns it, and `filterIndex` as
they switch tabs. The widgets bind no max index: the `option_stepper` behaviour (`Wrap`,
`MaxIsInclusive` false) counts its `OptionsArray`, bound to `option_stepper_items`, and shows
`CurrentOption` through a `Text` binding.

Every stepper's array is a hash array of label hashes (made with `Bind.GetLabel`). The teams row
(`pm_dynamic_text_and_option_stepper_with_select`) and the game options take one, and show and
wrap. The position row (`roles`, `pm_dynamic_text_and_string_option_stepper`) is the one the game
gives a string array (`net_mc_vs_mission_intro` `func_1955` adds a string array unless its hash
flag is set, and `func_918` fills it, the only use of `_0xC900CEC8A172375B` in the game's
scripts). Filled with texts or with text keys, the row showed no value and stepped past its last
value without wrapping (LO39, LO47, LO48): the stepper had nothing it could count. It now takes a
hash array like the others. The row's widget binds `option_stepper.Value` and `CurrentOption`
`CONNECTION_MODE_ONE_WAY_TO_SOURCE` (the teams row's are `TWO_WAY`): the UI writes the index it
shows and never reads one, and starts at 0. native-lobby turns that row's array so that the value
picked sits at the index the UI shows (0 when the lobby opens, then the one the UI wrote last), and
reads a turn back through the same offset. As the stepper wraps, the values still come in order.
In game (LO47-LO48, round 4) the row shows **Any**, steps through Front Line, Flank and Back Line,
wraps to Any and back to Back Line: the hash array and the rotation work, and the widget starts at
index 0 on open.

`lobby_data`, `lobby_details_data` and `lobby_player_data` are shared with the mission info
screen, which removes them once it closes. native-lobby forgets every field it wrote each time
the lobby opens (`Bind.ForgetAll`) and writes them all again.

The main page's rows are a fixed `Instancing` list with no index binding, and the fixed rows
(players, inventory, stable, ...) have no container: their UI events carry datastore 0 and are
found by their hash. The game keeps the list's focus between opens; the game's script never
sets it.

Texts the UI reads through a `Text` property take a text key, not raw text: `kick_label`,
`add_friend_string`, `remove_friend_string`, `mute_text`, `game_start_timer_text` and
`toggle_backfill_text`. native-lobby writes a label key made with `Bind.GetLabel` for those.

## The game's events

| Event | Channel | Hash | native-lobby |
| --- | --- | --- | --- |
| `ITEM_FOCUSED` | `MAIN_LOBBY_HOST` | A row's `NET_UGC_LOBBY_UI_EVENT_FOCUS_*` | `focus`, and the footer shows the row's tooltip |
| `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | `NET_UGC_LOBBY_UI_EVENT_READY_UP`, `_JOIN_TEAM`, `_SHOW_STABLE` | `ready`, `joinTeam`, `showStable` |
| `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | `NET_UGC_LOBBY_UI_EVENT_CHOOSE_ALERT_SCREEN` | Requests the `exitAlert`'s transition: `TO_VERIFY_EXIT_SOLO`, `_POSSE_LEADER`, `_POSSE_MEMBER` or `1037078506` |
| `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | `NET_UGC_LOBBY_UI_EVENT_EXIT_LOBBY`, `_EXIT_WITH_POSSE` | `exit` with `posse`, then closes |
| `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | `NET_UGC_LOBBY_UI_EVENT_INVITE_PLAYER`, `_VOTE_TO_KICK`, `_ADD_FRIEND`, `_REMOVE_FRIEND`, `_VIEW_PROFILE`, `_MUTE_PLAYER` | `action` with the player picked |
| `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | A row's focus hash | `select` with the row |
| `ITEM_FOCUSED`, `ITEM_SELECTED` | `PLAYER_MENU` | `-443656498` (players), `153098848` (outfits) | `focus`, `select` with the player or outfit, found by its container |
| `TAB_PAGE_INCREMENT`, `_DECREMENT` | both | `NET_UGC_LOBBY_TEAMS_FILTER_EVENT` | Reads `filterIndex`, shows that team, `team` |
| `-1151569080` (name unknown) | both | A stepper's change hash | Reads the stepper's index; `team`, `position` or `option` |
| `ITEM_FOCUSED`, `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | `NET_UGC_LOBBY_UI_EVENT_SELECT_WEAPON_LOADOUT_TYPE`, with the slot's place (0-5) as its number | `focus`, or `select` with the `slot` (its weapons show) |
| `ITEM_FOCUSED`, `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | `NET_UGC_LOBBY_UI_EVENT_STARTING_INVENTORY_SELECT`, `_SELECT_WEAPON_LOADOUT_WEAPON` | `focus`, `select` with the `item` or `weapon` (and `slot`), found by its container |
| `ITEM_FOCUSED`, `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | `NET_UGC_LOBBY_UI_EVENT_PURCHASES_SELECT_ITEM` (hold), `_REFILL_ITEM_TYPE` (hold Buy Max) | `focus`, `buy` with `max` |
| `ITEM_SELECTED` | `MAIN_LOBBY_HOST` | `NET_UGC_LOBBY_UI_EVENT_INVITE_ALL_PLAYERS`, `_VIEW_PROFILE` on the invite players page | `inviteAll`, `profile` with the `invitee` |
| `ITEM_FOCUSED`, `ITEM_SELECTED` | `PLAYER_MENU` | `1582020365` (horse), `1733453449`/`-1023243955` (mission), `PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT` (invite), `2063464981` (invitee) | `focus`, `select` |
| `ITEM_SELECTED` | `PLAYER_MENU` | `-2069910617` (a horse row's Info prompt) | Turns the stable panel's `view`, `view` |
| `ITEM_SELECTED` | `PLAYER_MENU` | `PLAYER_MENU_INVITE_ITEM_R3_EVENT`, `_DELETION_EVENT` | `profile`, `delete` with the `invite` |
| `TAB_PAGE_INCREMENT`, `_DECREMENT` | both | `MAIN_LOBBY_HOST_STABLE_FILTER`, `NET_UGC_LOBBY_PURCHASE_FILTER_EVENT`, `_NOMINATE_FILTER_EVENT`, `_INVITE_FILTER_EVENT`, `PLAYER_MENU_INVITE_ITEM_FILTER_EVENT` | Reads `filterIndex` (or steps when the UI wrote none), shows that tab, `tab` |

## Core API

`@native-lobby/client/api.lua` defines `NativeLobby`:

- `Open(definition)`, `Close()`, `IsOpen()`. A definition holds the lobby's own keys, `rows`,
  `prompts`, `timers`, `options`, `actions`, `pages` and `slots` by id, the lists `teams`,
  `players`, `outfits`, `horses`, `items`, `weapons`, `purchases`, `missions`, `invites` and
  `invitees`, and `interrupts`.
- `GetRow`, `GetPrompt`, `GetTimer`, `GetOption`, `GetAction`, `GetPage`, `GetSlot` for the fixed
  elements, and `GetTeam`, `GetPlayer`, `GetOutfit`, `GetHorse`, `GetItem`, `GetWeapon`,
  `GetPurchase`, `GetMission`, `GetInvite`, `GetInvitee` for the lists' items. Each handle has `Set(key, value)`,
  `Set(table)`, `Set<Key>(value)`, `Update(patch)`, `Get(key)`, `Get<Key>()`, and `Remove()` for
  a list's item. `NativeLobby.unset` gives a key back to its default.
- `NativeLobby.Set`, `Update`, `Get` and `Set<Key>`/`Get<Key>` for the lobby's own keys.
- `SetTeams`, `GetTeams`, `AddTeam`, `RemoveTeam`, and the same for every other list.
- `AddEventHandler(name, handler, options)`: `open` (with a before phase), `close`, `focus`,
  `select`, `action`, `ready`, `joinTeam`, `showStable`, `team`, `position`, `option`, `exit`,
  `tab`, `view`, `buy`, `inviteAll`, `profile`, `delete`.
- `GetGameText(key)`, `SetDebug(on)`.

The keys of each element are on the docs site ([The Main Page](../site/lobby/menu/main.md),
[Teams & Players](../site/lobby/menu/players.md), [Options & Outfits](../site/lobby/menu/options.md),
[Stable & Inventory](../site/lobby/menu/stable.md), [Loadout & Purchases](../site/lobby/menu/loadout.md),
[Missions & Invites](../site/lobby/menu/missions.md)). The lobby itself changes only the stepper
the player turned, the team or tab it shows, the loadout slot whose weapons show, the stable
panel's view and which list the players page shows; every other change is a setter the resource
calls. The side panels (stable, starting inventory, purchases) show the row focused.

## The example

`/lobby [solo|posse]` opens a shootout lobby with you and five sample players on two teams.
Ready Up toggles you; the sample players ready up one per `readyDelayMs`; once everyone is ready
the start timer counts down from `countdownSeconds` and the lobby closes. Join Team moves you
onto the team shown while it has room and you aren't ready. The game options, position and
outfits print what you pick (the outfit gets the tick), the player options fit the player picked
(no kicking yourself, Mute turns into Unmute), and Matchmaking toggles its label. The side pages
keep what you pick (the horse, starting item, each slot's weapon and the nominated mission, which
fills the nominate tip and mission card with its picture, turns the Nominate row's
`menu_icon_exclamation_mark` into the tick and the nominate page's footer from "No mode
nominated" into "Nominated: name"), the purchases and the Marksman Kit spend
`startingCash` (shown in the footer), invites leave once accepted or deleted, and invited players
get a tick. The Marksman Kit costs its price while it is chosen and gives it back when another
item is picked. The horses have a type and a handling text. The teams lock timer counts down
`teamsLockSeconds` from the open, then reads **Locked** (still lit: a dimmed timer hides its
time), dims the teams stepper and hides Join
Team. The game details page shows `map_card_story_clay2_rhodes` (the picture the game's own
mission intro writes to the same fields), and the missions show `map_card_story_*` cards. Each `/lobby` starts a fresh lobby:
you on the Sheriffs, nobody ready, the cash back.

## In-game answers

From the in-game sets of 2026-11-29 (LO1-LO31, LP1-LP35):

- The lobby opens in free roam with the title and subtitle at the top left, the rows on the left,
  and **Ready Up**, **Select** and **Quit** at the bottom right. `main_title`, `sub_title` and
  `main_footer` take raw text. `TO_LOBBY` works without the game's handshake.
- The main page has 15 rows in the order of `lobby_main` and shows eight at a time, with
  **n of 15** under them and an empty area below (the nominate tip, mission card and details
  photo's places). Every `MP_LOBBY_*` label and tooltip loads outside Red Dead Online, in
  English.
- The steppers work as written, and `-1151569080` is the change event. Join Team shows on another
  team and moves you; Ready Up dims the teams stepper.
- The players page has a tab per team, names in the team's color and the rank shield with its
  number. The player options page shows its six options; a row's label and dimming follow the
  setters. Its header's rank badge was empty: the lobby now writes the player's rank and icon.
- The game details page shows the description and player count, under an empty picture area
  (the `photo`'s place). The game options page shows the four steppers with the game's labels.
- The right panel shows **Game Start** and the teams lock timer, gray, and the team's count. The
  lock timer read **Posse Locks**: native-missioninfo's `lockTimerText` replaces the game's
  **Teams Lock In** (`TEAMS_LOCK_TIMER`) for the whole game while it is set. The start timer
  counts down once all six are ready, and the lobby closes.
- On the main page, Back is a hold (`fwuiInputMessageBackHold`, about 1.8 s) that opens the leave
  alert; a tap does nothing. The solo alert is the game's `VERIFY_EXIT_LOBBY` (**Are you sure you
  want to exit?**) under **ALERT**; the posse leader's adds the posse line, with **Exit Alone**,
  **Exit With Posse** and **Cancel**. `exit` comes with `posse`.
- Every side page opens from its row and shows its rows. The loadout pages' header is the
  lobby's subtitle; the starting inventory page has no subtitle line, and its **Price** line shows
  with the panel, empty without a price. The stable's panel shows the core rings, the bars and a
  **Handling** text line (no bar); Info is on Tab. The purchases show the sale mark, the
  description, **Restock** and both buy prompts.
- The nominate row is `pm_dynamic_text_header_multiline`: one text, the picture's place at the
  left and a tick, but no second text and no new mark. The lobby now puts the text on a second
  line, and the `new` key is gone. With one tab, the tab bar shows no arrows.
- The invites page reads `invite_data` from the lobby: profile, delete and accept work, and the
  empty text shows. The invite players page showed a bare "of" counter and two pairs of arrows:
  the lobby now turns the script's own counter and arrows off, as the game's script does.
- `native_lobby_trace 1` printed nothing: native-lobby had no trace lines. It now traces the
  open, the close, each UI event and each event it sends.
- `restart native-lobby` closes the lobby with no error; example-lobby stops with it (a hard
  dependency).

From round 2 (LO33-LO46, LP37-LP47):

- The trace prints the open, each UI event (channel, event, hash, number, datastore, element), the
  events sent and the close with its reason. The Players row's events carried element "none"
  (datastore 0, as the row has no container): the trace now names the row found by its hash.
- Without readying, the bots ready to **Ready Up (5/6)** and no countdown starts.
- The position stepper showed only its arrows, and stepped past its last value to index 5: its
  string array held the texts, and the row shows a text key. It now holds label keys.
- After the mission info screen had shown, every later lobby lost its title, subtitle, footer,
  start timer and team name, and the HUD's money showed: the screen removes the shared
  containers, and native-lobby wrote only fields that changed since its last write. Each open now
  writes everything.
- Every lobby after the first opens focused on the row focused when the last one closed, even
  after a restart of native-lobby: the game's, not changed.
- The player options header shows the rank badge (**[24]**) and a ready player's tick; kick and
  add friend send `action`; the outfits tick; the matchmaking row turns its label.
- Mounted, the lobby doesn't open (`mounted`, with the game's "You can't use this while
  riding."); mounting with it open closes it at once (`interrupt`, `mounted`). Stopping the
  example closes it.
- The stable's Handling and Type lines, the starting inventory's refund, buying and Buy Max (a
  hold of about 2 s; 1.5 s doesn't fire), an unaffordable item's grayed price, the invite players
  page (no extra counter or arrows) and an invited player's tick all work. `~n~` breaks a nominate row's
  line. The loadout slots send their place, 0 to 5, as the event's number.
- This build's pause menu player page has no Invites page (LP47 not applicable).

From round 3 (LO47-LO51):

- The Players row's UI event names `row players`.
- After the mission info screen opens and closes, the next lobby shows everything again
  (SHOOTOUT, Team Shootout, Sheriffs 3/4, Cash: $50.00, every row), and focused Team this time.
- An unready player's rank shows (Colter Hayes 57, Ada Whitlock 12) next to yours (24).
- The position stepper still showed only its arrows and stepped to an index 5 with no value, with
  text keys in its string array as with texts: the stepper counts and shows a hash array only. It
  now holds label hashes, turned to the value picked (see [The game's UI](#the-games-ui)).
- The timers at the top right sit under the HUD's clock.

From round 4 (LO47-LO48):

- The position stepper shows **< Any >**, steps to Front Line, Flank and Back Line, wraps to Any,
  and steps left from Any to Back Line. The hash array of label hashes and the one way rotation
  work, and the widget starts at index 0 on open, as native-lobby assumes. (The trace was off, so
  the F8 index lines weren't read.)

Queued (not run yet):

- Players page (both team tabs) and Invite Players: no line under the player and invitee rows
  and no empty slot left of the names. The rows (`pm_dynamic_player_entry`) write
  `dynamic_list_item_extra_img_one_visible`, `_main_img_visible` and `_status_icon_visible`
  false, which hide `BOTTOM_SPLIT_IMAGE`, `PAN_Pedshot` and `STATUS_ICON`.
- Not fixable from the datastore, as the screens draw them (compare with the game): Purchases'
  `Separator_Bottom` and Starting Inventory's `Price_Separator_Bottom` (`SCROLLER_LINE`) sit right
  over `sidemenu_pm_lobby`'s unbound footer divider (both screens put a star row above them, so
  they always reach the footer); the Stable page's only line above `horse_rpg_stats` is the
  list's `list_scroll_arrow_down` (row 3, no visibility binding); the invite rows'
  `LARGE_IMAGE` slot has no visibility binding, and the Invites page's sub header is its
  `menu_filter` (`invite_data.filter`), empty unless the page has tabs.
- Starting Inventory, a free kit (Default, Gamble in `/lobby`): the Price line reads $0.00. Its
  grid shows with the description (`item_info_visible`) and has no field of its own, so the
  value is written rather than the line hidden. The game never shows the panel without a price
  (`net_mc_vs_mission_intro` func_299): Default writes `item_info_visible` false, Gamble shows
  "MP_LOBBY_GAMBLE_DESCRIPTION" with a $5.00 cash price, a kit shows "Contents" with its gold
  price. example-lobby does the same (Default without a panel, Gamble $5.00).
- The stacked lines are the game's too: Starting Inventory's `Price_Separator_Bottom` shows with
  every panel the game writes, and Purchases' `Separator_Bottom` is unbound, so it sits on the
  footer divider whatever func_423 / func_595 / func_596 write (ammo rows: price only; provisions
  and consumables: description and effect icons, price hidden; Restock all and Clean all:
  description and price).

## Open questions

The nominate page, from the UI files (2026-12-01), against native-lobby:

- Reached: the row (picture, tick, one rich text, its color, the picture's tint, the select
  prompt), the tabs, the empty text, the main page's nominate row and icon, the tip, the card
  (header, picture, text) and the queue line (`nom_lobby_queue`, `nominated_queue_*`).
- Not in the UI: vote counts, the job's creator and rating have no field; the game can only put
  them in the row's one rich text.
- Answered from the scripts (2026-12-02, build 1491, `net_mc_vs_mission_intro`):
  - Tabs: one per mode with a bookmarked job, in the order Showdown, Race, Elimination, Takeover
    (`func_880`: `MP_LOBBY_NOMINATE_C_SHOWDOWN`, `_RACE`, `_ELIMINATION`, `_TAKEOVER`, written
    with `_DATABINDING_WRITE_DATA_HASH_STRING` to `filterLabel`, 0x801AB918). `filterCount` is the
    number of those modes (`func_877`), so 0 without bookmarks, and the label is then 0
    (`func_1279`). Turning the tab refills the list with that mode's jobs (`func_641`, `func_879`).
  - Row (`func_1133` → `func_1445` → `func_1780`): `dynamic_list_item_raw_text_entry` is the job's
    name alone (`func_1075`, a substring of the UGC name), the secondary text empty, every color
    `COLOR_WHITE`, the picture `mp_nominated_playlist` + the mode icon (`func_820`:
    `menu_icon_mp_playlist_shootout`, `_races`, `_takeover`, and `_elimination` for
    `ugc_type_dm_exc`), the tick and `enabled = false` on the nominated job. Extra per-row ints:
    `dynamic_list_nominate_mission`, `dynamic_list_subType`, `dynamic_list_maxPlayers`.
  - Pictures: `mp_nominated_playlist` is the mode icons' dictionary (`ui_textures_mp.rpf`, six
    128 x 128 icons: elimination, featured, races, shootout, special, takeover), which
    `pm_flow_lobby` loads; no job photos.
  - Markup: the scripts write the plain name (no color tags or icons). The card header is the
    label `MP_LOBBY_NOMINATE_HEADER_HAS_NOMINATION` "~_~Nominated" (or `_LEADER_` "~_~Nominated
    By Posse Leader"); what `~_~` draws is unchecked.
  - Card and tip (`func_594`, on `item_focused`): only while the Nominate row is focused. No
    nomination: tip `MP_LOBBY_NOMINATE_LEADER_NO_NOMINATION` / `_LEADER_NO_BOOKMARKS` /
    `_MEMBER_NO_NOMINATION`, card hidden; nominated: tip hidden, card header as above, text the
    job's name (`func_821`), `nominated_mission_info_txd` `mp_nominated_playlist`,
    `nominated_mission_info_txt` the mode icon. Any other row hides both and shows
    `details_photo`. The footer gets `MP_LOBBY_NOMINATE_FOOTER_*` ("Your nomination is in the
    queue", "Your nomination is next", "No mode nominated"); picking a row writes "Nominated: name"
    (`MP_LOBBY_NOMINATED_CURRENT_MISSION_TOOLTIP`, `func_653`) and the main page's nominate icon
    (`generic_textures` / `tick`; `menu_textures` / `menu_icon_exclamation_mark` before a
    nomination, `func_1275`).
  - Queue line: build 1491 never writes `nominated_queue_*`. Build 1355 (`func_676`) wrote
    `NOMINATED_QUEUE_NONE` "Nominated Mode Position: N/A" or `NOMINATED_QUEUE_NUM` "Nominated Mode
    Position: ~1~/~2~" in the nominated series playlists (activity types 10-13).
- native-lobby shows the tip and card only while the Nominate row is focused and hides the
  photo then. example-lobby follows the game: mode tabs with the game's labels, the name alone on
  the row, the mode icons, the tip before a nomination and the card after. In-game check open:
  the `mp_nominated_playlist` icons outside Red Dead Online, the `MP_LOBBY_NOMINATE_C_*` labels,
  and whether returning from the nominate page focuses the Nominate row again.
