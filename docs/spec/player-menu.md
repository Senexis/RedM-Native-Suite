# native-playermenu

Status: **built but for a remainder**, tested against the mock only. The root page, Camp &
Properties, the camp pages, Stables with the horse and vehicle lists, Online Options, Jobs, Quick
Join, the emote, walk style and gun spinning lists, the players list, the player options, the
posse pages, the moonshine, telegram playlist, telegram mission, animal sighting and bounty replay menus, Free Roam
Missions and the minigame menus are built; the screens no flow reaches are the
[remainder](#remainder). No in-game run yet: the [in-game checks](#in-game-checks) are queued.

`native-playermenu` shows the game's Red Dead Online player menu (the side menu the player opens
with the player menu key in free roam): the root page and the pages under it. The core is UI only:
one handle per page with a key per field the page's screen reads, Open and Close, and an event
for what the player does. It runs no camp, posse, matchmaking or character creator; a resource
answers the events. `example-playermenu` fills the built pages with a sample camp, options,
playlists, posses, a stable and the mission menus and prints what the player picks.

Plan: [ui-fields/plan.md](../notes/ui-fields/plan.md) work package 14 (group B2, 414 fields in
31 containers).

## Why a resource of its own

The pages belong to no existing resource. `native-lobby` shows the pre-match lobbies menu, a
different app (`lobbies_menu`) whose flow (`pm_flow_lobby`) only borrows the player menu's row
templates and its `PLAYER_MENU` channel; `native-roles` shows role progression (`role_progression`
app). The player menu is its own app, `player_menu`, with its own state machine and containers
(`player_menu_data`, `camp_data`, `options_data`, `job_list_data`, the posse containers, ...),
which no suite resource writes. A new resource keeps one owner per app, as the suite does
elsewhere.

## The game's UI

The app is `player_menu`. The MP script `player_menu` launches it with
`LAUNCH_UIAPP_WITH_ENTRY("player_menu", entry)` (`func_3`), the entry picked from a table
(`func_24`: `mp`, `mp_camp_selection`, `mp_emote_types`, ...). The launcher flow
`pm_launcher_flow` (`playermenu_main`) has an entry per page a script can open straight on:

| Entry | Lands on | native-playermenu |
| --- | --- | --- |
| `mp` | The root page (`pm_flow_mp` `default_entry`) | `main` |
| `mp_camp_selection` | The camp size and location pages (`camp_options`) | `campSize` |
| `mp_emote_types` | The emote types page | `emotes` |
| `mp_matchmaking` | The root page. The launcher's `mp_matchmaking` state enters `pm_flow_mp` at its `matchmaking` entry, which targets `pm_root_index_mp.playermenu_mp_matchmaking_host`; update_4's `flow_mp.ymt` has no such state, so the flow stops at the root. The Quick Join screen's flow (`pm_flow_matchmaking`, data_0's `flow_mp_jobs.ymt`) and its scene (`sidemenus/player_menu/mp/matchmaking`) are loaded by no flow, so no entry shows it | `matchmaking` |
| `mp_moonshine_selection` | The moonshine shack locations | `moonshine` |
| `mp_telegram` | The telegram playlists (`pm_flow_mp` `telegram_entry`, the state `pm_telegram` under the root page) | `telegrams` |
| `cloud_drop_mission_info` | The telegram missions | `cloudDrop` |
| `mp_animal_sighting_missions` | Legendary Animal Sightings (`shop_harriet` launches it by this hash, `0xE4509CBF`) | `animalSightings` |
| `mp_legendary_bounty_replay_menu` | The legendary bounty replays | `bountyReplay` |
| `mp_gfh_missions_menu` | Free Roam Missions (`pm_flow_mp` state `mp_gfh_missions_menu`) | `gfhMissions` |
| `mp_minigame`, `mp_minigame_landing`, `mp_minigame_jip_landing` | The minigame menu, its landing and join in progress landing pages (`pm_flow_minigame`) | `minigame`, `minigameLanding`, `minigameJoin` |
| `mp_invites` | The invites (`pm_invites_index`) and the invite details card (`pm_invite_details`) | `invites` |
| `sp` | The single player Log (`pm_flow_sp` `default_entry`, `sp/log_root`, activity `pm_log`) | `log` |
| `mp_weapon_locker`, `mp_missions`, `mp_minigame_invites`, `mp_minigame_invite_players`, `mp_moonshine_property_player_invite` | Their pages | Not built |

The state machine is also `player_menu`: the MP script asks for transitions with
`UI_STATE_MACHINE_REQUEST_TRANSITION(player_menu, ...)` (`func_151`), such as `to_posse_list` from
the posse wrapper.

The frame is `sidemenus/player_menu/sidemenu_pm`: the header (`player_menu_data.header_text`, raw
text) and the footer tooltip (`footer_tooltip_text` raw, `footer_tooltip_color` a color hash).
Each page's sub header binds `ui_apps.player_menu.current_activity`, which the engine fills.

The MP script titles each screen itself: `func_28` reads the app's activity each frame
(`_GET_UIAPP_CURRENT_ACTIVITY_BY_HASH(PLAYER_MENU)`, the screen's `uiScreenBehavior` ID such as
`pm_players`), maps it to a menu id (`func_355`, -1 for a screen it doesn't know) and, when the
id changes, `func_53` → `func_370` writes `header_text` with `func_1067`'s var string for that id
(POSSE_HEADER, PLAYERS_HEADER, OWNED_HORSES_HEADER, CAMP_HEADER, ...). An unknown screen leaves
the header as it was. native-playermenu does the same from `Pages.SCREENS`; the table is on the
docs' root page.

The containers are made by the freemode script (`net_main_offline` and `net_main_tlg_offline`):
`func_2227` (`player_menu_data`), `func_2225` (`job_list_data`), `func_2232`
(`player_menu_stables`), `func_4194`/`func_4195` (posse), `func_4199` to `func_4201` (camp),
`func_4206` (`options_data`). The MP `player_menu` script answers the events (`func_29`, a loop
over the `player_menu` channel: `ITEM_FOCUSED`, `ITEM_SELECTED`, `ITEM_UNFOCUSED` and the stepper
change event `0xBB5C7348`, which reads the stepper's
`dynamic_list_item_option_stepper_index_change_ui_event_hash` and `_current_hash`).

### Rows

Every script-filled row is the game's dynamic list item (`func_2559` names its 98 fields):
`func_5828` writes the base (`enabled`, `visible`, `main_color`, `link`, `event_channel_hash`,
`select_hash`, `focus_hash`, the select and option prompts), `func_5814` adds a stepper's
(`raw_text_entry`, `option_stepper_items` a hash array of label hashes, `_current_index`,
`_max_index`, `_current_hash`, the chevrons, `_index_change_ui_event_hash`), `func_5823` a two
field row's (`raw_text_entry`, `secondary_raw_text_entry`, `secondary_text_visible`,
`secondary_color`) and `func_4212` a list row's (`pm_dynamic_text_and_end_image`). These are the
fields native-lobby writes for the same templates ([lobby.md](lobby.md)); native-playermenu
writes them the same way.

The screens' fixed rows and captions are game labels. The launcher flow loads `PMNU` (the root,
stables, Online Options links); the rest are in blocks Red Dead Online's scripts load as it starts
and RedM doesn't, so they read empty: `nmnu` (`NET_CAMP_*` on the camp and camp size pages,
`NM_MW_POSSE_*` on the posse pages and the posse panel's Leader / Reputation / Type,
`HOSTILITY_LEVEL`, `NM_PW_*` player options, `NM_PLAYLIST_*` jobs, `NM_FR_*` Online Options,
`NM_CAMP_DAILY_FEE`, `NM_CAMP_PRICE`, `POSSE_VERSUS_SUBH`, `BOUNTY_REPLAY_SUBH`), `gfhi` (the bounty
replays' `GFH_READ`) and `shop` (the animal sightings' `HARRIET_MISSION_LAUNCHING_HIDEOUT`). `Open`
loads `NMNU`, `GFHI` and `SHOP` before it launches the app and deletes, on close, those it loaded.

### Pages

Each page is a scene in `pm_flow_mp` or one of its sub flows. Fixed rows (`list_item`) carry a
`ScriptSelectEventHash` they send on `PLAYER_MENU` and bind their `Enabled`/`Visible` to a bool;
script rows are containers.

| Page (scene) | Containers | Fields | Built |
| --- | --- | --- | --- |
| Frame (`sidemenu_pm`), root (`root_options`) | `player_menu_data` (header, footer, each row's `_enabled`, invites badge, daily challenges focus, quit), `job_list_data.jobs_text`/`select_prompt_visible`, `match_data.cancel_matchmaking_visible` | 26 | `main` |
| Camp & Properties (`camp_and_properties`, `moonshine_property`) | `player_menu_data.player_menu_camp_enabled`, `_moonshine_property_enabled`, `moonshine_property.invite_enabled`/`location_enabled` | 4 | `main` |
| Camp (`camp`, `camp_stats`) | `camp_data` (has camp, location and stats rows, the flag stepper), `player_menu_data.camp_*` (stats: district, size, daily fee, picture, description) | 12 | `camp` |
| Camp size (`camp_size`) | `camp_size_data` (two sizes, description, daily fee) | 5 | `campSize` |
| Camp location (`camp_location`) | `camp_location_data` (the district list, picture, price), `posse_general_data.posse_subheader_label`/`_nav_visible` (its header) | 7 | `campLocation` |
| Stables (`stables`) | `player_menu_stables` (horses and vehicles rows) | 4 | `stables` |
| Stable lists (`stable_horses`, `stable_vehicles`, `horses`, `vehicles`, `horse_options`, `horse_defaults*`, `vehicle_*`) | `stable_data` (the lists, the access steppers, the stats block and rings) | 90 | `horses`, `vehicles` (86; 4 [remainder](#remainder)) |
| Online Options (`mp_options`) | `options_data` (respawn, voice, session and passive steppers, hostility, change appearance, details panel, price footer), `walk_options_enabled`, `gun_spinning_enabled`, `emote_types_data.emote_options_enabled` | 40 | `options` |
| Emotes (`emote_selector_types`, `emote_selector_specific_emotes`) | `emote_types_data` (the type's name, the emote list, the details panel) | 5 | `emotes` |
| Walk styles (`walk_style_selector`), gun spinning (`gun_spinning_selector`, `0xD3690E27`) | `player_walk_types_data.player_walk_types_collection`, `gun_spinning_types_data` (the tricks, the Preview prompt) | 3 | `walkStyles`, `gunSpinning` |
| Jobs (`jobs`, `jobs_showdown`, `jobs_elimination`) | `job_list_data` (each playlist's `Enabled`/`Visible`, details photo, Social Club prompt) | 40 | `jobs` |
| Quick Join (`matchmaking`) | `match_data.match_data_entries` | 1 | `matchmaking` |
| Posse (`posse_main`, `posse_join_list(_empty)`, `posse_create`, `posse_options`, `posse_settings`, `posse_member_*`, `view_current_posse`, `manage_hierarchy`, `posse_versus*`) | `posse_settings_data` 27, `posse_create_data` 21, `posse_options_data` 12, `posse_general_data` 3 more, `posse_select_data` 5, `posse_player_data` 3, `posse_versus_data` 1, `player_menu_data.posse_title_name` | 73 | `posses`, `posse`, `posseSettings`, `posseCreate` (60; 13 [remainder](#remainder): base archive only or unreachable) |
| Players (`players_pages`, `invite_players`, `player_options`, `player_report_cheating`) | `players_pages` 7, `player_data.player_collection`, `player_options_data` 17, `player_menu_data.player_sub_header` | 26 | `players`, `playerOptions` |
| Posse player invites (`0x104566D5`) | `player_data.player_category_name`, `player_Invite_collection` | 2 | [Remainder](#remainder) (no flow shows the screen) |
| Missions (`gfh_missions`, `cloud_drop_mission_*`, `animal_sighting_missions`, `legendary_bounty_replay`, `moonshine_properties`, `minigame_*`) | `gfh_missions_data` 22, `moonshine_property_data` 22, `cloud_drop_mission_data` 13, `minigame_data` 13, `AnimalSightingMissions` 3, `BountyHunterReplayMenu` 3, `bounty_data` 1 | 77 | `moonshine`, `telegrams`, `cloudDrop`, `animalSightings`, `bountyReplay`, `gfhMissions`, `minigame` (72; 5 [remainder](#remainder)) |

Script wrappers: some links pass through a flow state that sends an `ITEM_SELECTED` on
`PLAYER_MENU` and waits for the script to pick the next state. `pm_flow_camp`'s
`camp_location_list_script_wrapper` (`PLAYER_MENU_NAVIGATION_CAMP_LOCATION_SCRIPT_EVENT`) links on
`next`; the posse wrapper (`PLAYER_MENU_NAVIGATION_POSSE_SCRIPT_EVENT`) on `to_posse_list`,
`to_posse_options` or `to_posse_list_empty`. native-playermenu answers each wrapper it knows:
the camp one with `next`, the posse and stable ones as [Posse](#posse) and
[Stables](#stables) say.

### Lists

Quick Join, the walk styles, the tricks and the emotes are lists of rows the game's MP script
fills (`func_5817` in `net_main_offline`; `func_160`, `func_164`, `func_153` in `player_menu`):

- Quick Join: up to eight `match_data_entry` rows (`widgets/sidemenu/match_data_entry`, one raw
  `label` each) under `match_data.match_data_entries`. The game names them
  `Match_Making_Title_Root`, `_Players_Root`, ...; native-playermenu `Match_Entry_<n>`.
- Walk styles and tricks: `pm_dynamic_text_and_end_image` rows (`walk_type_<n>`, and
  `gun_spin_type_<n>` where the game writes `spin_type<n>`), the text, the `hud_textures` /
  `check` tick at the end and the row's index in `dynamic_list_item_walk_enum` /
  `_spin_enum`. A walk row sends `0x8ECB5A33`, a trick `0x0B2D6197` (names unknown). The game's
  labels are `PLAYER_WALK_TYPES_*` (12) and `KIT_EMOTE_TWIRL_GUN_VAR_A` to `_F` (6); Preview sends
  `PLAYER_MENU_GUN_SPINNING_PREVIEW_EVENT`.
- Emotes: the types page is fixed rows (`PLAYER_MENU_EMOTE_TYPES_GREET_EVENT`, `_ANTAGONIZE_`,
  `_ACTION_`, `_REACTION_`, each linking `to_emote_specific_type`); the script fills the list
  when a type is selected (`func_153`: the equipped kit emotes of the type's inventory slot).
  native-playermenu keeps a list per type and writes the picked type's, with its label key in
  `specific_type_display_name`. Each row is `pm_dynamic_text_and_end_image_and_corner_end_image`
  (`func_616`/`func_617`): the tick when equipped (select prompt `IB_EMOTE_EQUIP` /
  `_UNEQUIP`), the `multiwheel_emotes` / `emote_favorite` corner mark when it is the type's
  favorite (option prompt `IB_EMOTE_FAVOR` / `_UNFAVOR`, hash `0x45E9EB2C`), and the toggle
  prompt `IB_EMOTE_SHOW_EQUIPPED` / `_SHOW_ALL` (hash `0xE103B3B1`); the row sends
  `0xB1F126F9`. Focusing a row writes the details panel: `emote_specific_texture` (a texture of
  `multiwheel_emotes`, the panel's fixed dictionary), `emote_specific_description` (a label
  hash) and `emote_specific_visible`.

The emote wheel itself is `native-emotes` (the `multiwheel` app); these pages are the player
menu's emote manager, shown from the keys a resource sets.

### Players

The players list is `player_data.player_collection` with `pm_dynamic_player_entry` rows
(`Player_List_Entry_<n>`, `player_menu` `func_1578`), the row native-lobby writes for its own
players page. For the players page the game's script (`func_1575`, entry types 0 to 3) links a
row `to_player_options` and sends `0x0F0D84B7` with **Select**; the invite pages use other
hashes (`0x49427E70` with **Invite**), not built. `players_pages` holds the left / right prompt
(the game writes its channel and `0x89016CD2` as ints) and Invite All
(`PLAYER_MENU_PLAYER_LIST_INVITE_ALL_PLAYERS_EVENT`). The list's header is
`posse_general_data.posse_subheader_label` / `_nav_visible`, which the camp location page shows
too: native-playermenu writes the players page's keys there once the root's Players row
(`PLAYER_MENU_PLAYERS_ROOT_SCRIPT_EVENT`) is selected, and the camp location page's again on the
camp wrapper.

`player_options_data` (`net_main_offline` `func_4191`) has a container per option row
(`dynamic_list_item_enabled` / `_visible`), `voiceChatChannel` (with its
`secondary_raw_text_entry`), the Mute prompt (`player_options_prompt_mute_player_text` a label
hash, `_enabled`, `_visible`, sending `PLAYER_MENU_PLAYER_OPTIONS_MUTE_SELECT_EVENT`),
`view_ability_loadout_focused` (shows `ability_card_data`'s loadout cards) and
`report_data.report_player_text`. The sub header is `player_menu_data.player_sub_header`
(`widgets/core/menu_sub_header_player`), written from the player picked. Back passes through
`pm_player_options_back_cleanup_event` (`PLAYER_MENU_PLAYER_OPTIONS_CLEANUP_EVENT`), which
waits for the script's `next`; native-playermenu answers it. View Posse passes through
`PLAYER_MENU_PLAYER_OPTIONS_POSSE_OPTIONS_SELECT_EVENT` (answered with `next`; the players flow
exits on `posse_options` into `pm_flow_posse_options`, whose first state is the posse options
wrapper, answered with `next` too), so it lands on the posse options page.

The counter under the rows (`scroll_tip`) is the game's: `SCROLL_VIEWER.Navigable.FocusY` of
`ItemCount`. `root_options` binds `FocusY` through `rage__fwuiIndexValueConversion` (0-based to
1-based); `player_options` doesn't (nor do `player_report`, `player_report_cheating`,
`player_report_offensive`, `posse_versus`, `camp_size`, `walk_style_selector` and
`character_creator_main`), so it counts from 0. Seen 2026-12-02: 0 to 7 of 8 while moving, and
"2 of 8" on opening, the first shown row's index among all rows with kick and invite to posse
hidden. The Voice Chat row (`pm_dynamic_dual_text_item_non_selectable`, no `Visible` binding)
is always a ninth row past the 432 pixel list, so `HasItemsOutOfView` keeps the counter shown.
No field the core writes changes either, so it stays as the game shows it.

### Quit to Free Roam

The root page's Quit to Free Roam row passes through `choose_alert_screen_exit_event`
(`PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN`), whose links are the two confirm alerts:
`to_verify_exit_solo` (`NM_MW_VERIFY_EXIT_SOLO`) and `to_verify_exit_posse_member`
(`NM_MW_VERIFY_EXIT_POSSE_MEMBER`, which adds "You will be leaving your current Posse behind.").
The game's `player_menu` (func_29) picks the posse one while the player is in an active posse and
isn't its leader alone in it. native-playermenu links by the `main` page's `quitAlert` (`"solo"`,
the default, or `"posseMember"`) and sends `select` with `item` `"quitPrompt"` and that `alert`.

The game's footers on the access rows (`HORSE_ACCESS_FOOTER`, `CARGO_ACCESS_FOOTER`,
`VEHICLE_ACCESS_FOOTER`, or the `_OVERRIDDEN_` ones while content overrides the setting) and on
Posse Versus' infighting rows (`POSSE_VERSUS_INFIGHTING_FOOTER`, `_FFA_`, or the reason it can't
start: too few members, too few available, cannot fight here) come from game state, so
native-playermenu leaves them to the owner: the rows send `focus`, and `main`'s `footer` is the
line they show.

### Posse

`pm_flow_mp`'s Posse row links `to_posse` → `posse_main` → the posse wrapper; native-playermenu
links it by the `posses` page's `landing` (unset: `to_posse_list` with posses, else
`to_posse_list_empty`). The other wrappers it answers:

| Wrapper hash | Link |
| --- | --- |
| `PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT` (first state of `pm_flow_posse_options`) | `next` |
| `PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_BACKOUT_EVENT` | `to_posse_list` when the options were opened from a list row, else `to_player_menu` |
| `PLAYER_MENU_NAVIGATION_POSSE_CREATE_ENTER_EVENT` (Form a Posse prompt, list and empty page) | `to_posse_create` |
| `PLAYER_MENU_NAVIGATION_POSSE_CREATE_EXIT_EVENT` (both create page exits) | `next` |
| `PLAYER_MENU_PLAYER_OPTIONS_POSSE_OPTIONS_SELECT_EVENT` (View Posse) | `next` |

Focus: no field these screens bind moves the focus (the suite knows no native that does), and a
row hidden while it has the focus keeps it (seen 2026-12-02: Join hidden from its own `select` left no row focused; Down focused the first
row). native-playermenu keeps the hash the row focused or selected last sent (cleared by its
`ITEM_UNFOCUSED`); when a `Visible` key of `Pages.ROW_HASHES` hides that row, it requests the
page's refresh link (`Pages.REFRESH`). Only the posse options flow has one for its fixed rows:
`pm_posse_options_index_mp`'s `to_refresh` back to `pm_posse_options_script_wrapper`, which sends
`PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT` again; native-playermenu answers it with
`next` without a second `select` to the owner, and the screen built again focuses a shown row.
The jobs, player options and posse settings rows have no such link: there the hidden row keeps
the focus, and the trace names it.

The containers (`net_main_offline` `func_4192` to `func_4197`, `player_menu` `func_1539`):

- `posse_select_data`: `posse_collection` of `pm_dynamic_posse_entry` rows
  (`Posse_Entry_Root_<n>`: name, `overhead` / `overhead_leader` or `_deputy` icon in
  `COLOR_BLUE`, the `hud_textures` / `check` tick, the member count as secondary text while not
  ticked, select and focus `0x11C818C4`); native-playermenu links an enabled row
  `to_posse_options`. `subheader_raw_label` / `_nav_visible`, `create_posse_enabled` (the
  prompt's `StartEnabled`), `posse_list_empty_text` (raw).
- `posse_general_data.posse_description_panel` (the focused posse on the list, the picked
  player's on the player options) and `posse_options_data.posse_description_panel`: the
  `posse_description_panel` widget, `dynamic_list_item_visible`, `posse_leader_name_rawtext`,
  `posse_reputation_rawtext`, `posse_type_rawtext`, `posse_privacy_rawtext` (the hostility),
  `posse_hostility_level_secondary_color` and `posse_pedshot_collection`
  (`pm_dynamic_small_image` rows `Posse_Member_Pedshot_<n>`). `posse_member_count_text` is the
  Posse Members row's secondary text.
- `posse_options_data`: `subheader_raw_label` / `_nav_visible` and a container per row
  (`posse_join`, `_activate`, `_activate_m`, `_versus`, `_settings`, `_invite`, `_leave`,
  `_stand_down`) with `dynamic_list_item_enabled` / `_visible`.
- Posse Members (`view_current_posse`) shows `player_data.player_collection` and the shared
  `posse_general_data` header: native-playermenu writes the `posse` page's `members` and
  `membersTitle` there on `PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_MEMBERS`, and the players page's
  again on the Players row or Invite to Posse (`posse_players_invite` shows the same list). A
  focused member fills `posse_player_data.posse_member_description_panel`
  (`posse_position_rawtext`, `posse_reputation_rawtext`, `posse_hostility_rawtext`,
  `posse_hostility_level_secondary_color`, `dynamic_list_item_visible`).
- `posse_versus_data.posse_versus_collection`: `pm_dynamic_text_item` rows
  `Posse_Versus_Root_<n>`, select `0x3111D25C` when enabled (else `0x538A2EAA`), focus
  `0x538A2EAA`, `posse_versus_content_type` the row's index.
- `posse_settings_data`: the `posse_privacy_stepper`, `posse_outfit_stepper` and
  `posse_ff_stepper` (labels `POSSE_PRIVACY`, `NM_MW_OUTFIT_STYLE`,
  `NM_MW_POSSE_FRIENDLY_FIRE`; change `satchel_ui_script_option_stepper_event_posse_options_*`,
  focus `pm_posse_settings_button_*`), `posse_posse_name_raw_text`, `posse_type_text` (a label
  key string) and the row containers `posse_camp`, `_name`, `_disband`, `_abandon`. The name
  also goes to `player_menu_data.posse_title_name` (the hierarchy page's title).
- `posse_create_data`: `posse_persistence_stepper`, `posse_privacy_stepper`,
  `posse_friendly_fire_stepper` (change and focus
  `satchel_ui_script_option_stepper_event_posse_create_*`), the Camp and Name rows' raw texts and
  `_enabled`, the submit row's `_enabled` / `_visible` (`subbmit` as the game spells it) and the
  fee: `posse_create_cost_visible`, `_value` (cents, the `price` widget), `_value_visible`,
  `_text` (a label key string, `SHOP_FREE` in the game), `_text_visible`, `_enabled`.

### Stables

`stable_data` (`net_main_offline` `func_4213`, `func_4214`):

- The steppers `horse_access_options_root`, `horse_cargo_access_options_root`,
  `allow_leading_root`, `vehicle_access_options_root` (change
  `satchel_ui_script_option_stepper_event_horse_access_selection`, `_horse_cargo_access_`,
  `_horse_leading_`, `_vehicle_access_`), `dismountEnabled` (both index pages).
- `horseList` / `vehicleList`: `pm_dynamic_horse_list_item` / `pm_dynamic_vehicle_list_item`
  rows (`horse_<n>`, `vehicle_<n>`): name, the `blips` / `blip_horse_owned_active` (or
  `blips_mp` / `blip_mp_player_wagon_hitched`) icon, the `menu_textures` / `menu_icon_tick`
  tick, select and focus `0xB98E36D6` / `0x8F535831`, link `to_horse_options` /
  `to_vehicle_options` (no flow state has that link; the game writes it too). The specialty
  pages (`*_defaults_*_selection`) show the same lists.
- `horse_filter_name` / `vehicle_filter_name` (label key strings), `_filter_icons_visible`,
  `horse_name.value` / `vehicle_name.value`, `dismissHorseEnabled` / `dismissVehicleEnabled`,
  `horseSummary`, and the shared `dynamic_list_item_prompt_r3_visible`,
  `dynamic_list_item_stats_info_toggle_prompt_text` (`HORSE_INFO_LINK`),
  `shop_stats_block_visible`.
- The stats block, written for the focused row: `Scene.stats_block_visible` /
  `info_block_visible`, the six horse bars `Horse{Speed,Acc}{,Equipment,Capacity}Value` (0 to
  10, with `MinValue` 0 and `MaxValue` 10), the label lines `HorseHandling`, `HorseType`,
  `HorseBreed`, `HorseCoat`, `HorseGender`, `VehicleMaxSpeed`, `VehicleAcceleration`,
  `VehicleSteering`, `VehicleDescription`, and the horse rings `horseRpgStats.health` /
  `.stamina` in the HUD's attribute meter and core shape (`normalizedValue`,
  `unlockedMaxAsState`, `isMeterDepleted`, `overpowered`, `overpowerAboutToExpire`,
  `overpoweredState`, `itemPreview.*`, `<ring>Core.status.state`, `<ring>Core.itemPreview.*`).
  The third ring is `horse_rpg_bonding_item`: `horseRpgStats.bonding.bondingRankTexture`, a hash
  its converter turns into a `toast_rpg_level_bonding_horse` texture (`BLIP_HORSE_OWNED_BONDING_0`
  to `_4`, `BLIP_HORSE_TEMP_BONDING_0` to `_4`); it has no visibility binding, so 0 leaves an
  empty ring.
- The Info prompt (`selectableInfoToggle`, `uiInputMessageToggleExtraInfo`) sends
  `PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT` / `PLAYER_MENU_VEHICLE_SWAP_STATS_SELECTION_EVENT`
  on `PLAYER_MENU`; native-playermenu turns the stats block's view and sends `select` with `item`
  `view`. The specialty pages (`horse_defaults_*_selection`) have no such prompt.

Wrappers: `PLAYER_MENU_HORSES_SELECTION_EVENT`, `PLAYER_MENU_HORSE_DISMOUNT_SELECTION_EVENT` and
the vehicle ones link on `next`, answered. The access wrappers have no link and are left alone.

`native-lobby`'s stable page is the lobbies menu's own container (`lobby_stable_data`); the two
share nothing.

### Mission menus

- `moonshine_property_data` (`player_menu` `func_1688`): `moonshine_property_collection` of
  `pm_dynamic_text_and_end_image_hold` rows `Moonshine_Location_Root_<n>` (tick, hold prompt
  `IB_PURCHASE`, select `0x0FFA9CF8`), the district picture (`moonshine_district_image_texture`
  the dictionary, `moonshine_district_image` the texture) and `location_price_details`
  (native-lib's price detail, all 19 fields). The header is the shared `posse_general_data` one,
  shown from the page Open lands on.
- `cloud_drop_mission_data` (`short_update` `func_493`): `cloud_drop_mission_collection` of
  `pm_dynamic_large_image_and_stacked_text` cards (the game names them `Mission: <n>`;
  native-playermenu `Cloud_Drop_Mission_<n>`), select `0x7FFAA6C0`, focus `0xCADD03D1`, the
  title also in `dynamic_list_item_cloud_drop_mission_name` (`player_menu` reads it on select);
  `cloud_drop_mission_main_sub_header_rawtext` (and its label, 0), `cloud_drop_playlist_desc`
  (a label key string), `player_options_prompt_details_enabled`; the focused card fills the
  details page (`_details_sub_header` a label, `_details_texture_dictionary`, `_texture`,
  `_descirption_0` raw).
- The telegram playlists (`cloud_drop_mission_playlists`, `player_menu` func_275 and func_835):
  `cloud_drop_mission_playlist_collection` of `pm_dynamic_text_item` rows
  `listItemDataContainer.listitem<n>` with the link `to_mission_info` (`0x27C232D1`, 0 on a
  disabled row), select `0xE2DFBD4C`, the title also in `dynamic_list_item_mission_playlist_name`
  and the row's index in `dynamic_list_item_mission_hash` (as the game writes them);
  `cloud_drop_mission_playlists_sub_header_rawtext` (a var string of `TELEGRAM_MENU_SUBH` by
  default) and `cloud_drop_mission_playlists_subheader` (0, the game never adds it); the focused
  playlist's `description` in `telegram_playlist_desc` (raw; the game writes the playlist's UGC
  description there, func_997).
- `AnimalSightingMissions` (`shop_harriet` `func_895`): `listItems` cards in
  `listItemDataContainer.listItemData<n>` (select `0xB2F1A6F1`, `map_location` a district hash,
  `slot_idx`), `locationTexture` (a district name hash the screen converts to its
  `MAP_CAMP_LOCATION_*` picture) and `hideoutMissionPromptEnabled` (the prompt sends
  `LAUNCH_HIDEOUT_MISSION`).
- `BountyHunterReplayMenu` (`net_gun_for_hire_offline` `func_325`): `itemsList` of
  `pm_dynamic_text_item` rows in `listItemDataContainer.listItemData<n>` (select `0x1F48DB9B`,
  `dynamic_list_item_mission_hash`), `setDifficulty` (stars) and `descriptionText` (a label);
  the header is the shared one.

### Free Roam Missions

`gfh_missions_data` (`net_gun_for_hire_offline` `func_730`, filled by `func_1124` and
`func_1672` to `func_1674`, one function per tab) is the `gfh_missions` scene
(`pm_flow_mp` → `flow_mp_gfh_missions`, entry `mp_gfh_missions_menu`). Its screen sends on its
own channel, `GFH_MENU`, which `net_gun_for_hire_offline` `func_740` reads:

- `itemsList`: `pm_dynamic_large_image_and_stacked_text_with_hold` cards (`func_1854`: the
  game names them `Mission_<hash>`, native-playermenu `Gfh_Mission_<n>`), channel `GFH_MENU`,
  select and focus `0xAF7DE645` (the legendary tab `0x1FAFBC8D`), the telegram cards' fields
  (`func_2001`), `dynamic_list_item_mission_hash`, the hold prompt's
  `dynamic_list_item_prompt_text_raw` (`GFH_MISSION_MENU__LAUNCH_MISSION`) and
  `dynamic_list_item_prompt_enabled`. The game adds its own ints (description, unlock, giver
  slot); native-playermenu keeps the card's `id` instead.
- The tab filter (`menu_filter`): `filterCount` (0 hides it), `filterIndex` (the UI writes it
  back), `filterLabel` (a label). Turning it sends `0xD4E9057D` / `0x29EB385C` with
  `GFH_MISSION_MENU_UI_FILTER_CHANGE_EVENT`; the game rebuilds the list for the tab.
  native-playermenu shows the cards whose `tab` is the tab shown.
- The difficulty: a left / right prompt on the screen (`dynamic_list_item_prompt_dpad_left_right_`
  `enabled`, `_visible`, `_text`, `GFH_MISSION_MENU__DIFFICULTY`) sending the stepper change event
  with `GFH_MISSION_MENU_UI_OPTION_STEPPER_EVENT_DIFFICULTY_CHANGED` and the direction in its int
  (`func_1129`). The game shows the difficulty in `item_description2`.
- Details (`details_enabled`, `_visible`, `_text` a label) sends `GFH_MISSION_MENU_UI_DETAILS`;
  the game switches the first line to the honor description.
- The focused card's lines `item_description` / `item_description2` with `item_desc_visible` /
  `_visible2` (the game adds neither visible field), and the Capitale cost:
  `currency_price_visible`, `currency_price` (an int, as the game writes it),
  `capitali_value_enabled` (the style: grayed when false), `currency_text` (a label).

`gfh_mission_details` (`gfh_mission_details_*`, 4 fields) is a scene no flow state shows: the
[remainder](#remainder).

### Post office

`post_office_data` (`post_office_collection`, a UI item list made before the launcher entry
`mp_post_office` runs; flow_mp's `post_office` lands on the SP log) is read by
`sidemenus/player_menu/post_office`. Its creator converts `pm_dynamic_large_image_and_stacked_text`
to a `_new_input` template no flow loads, so native-playermenu inserts the rows as
`pm_dynamic_large_image_and_stacked_text_with_hold` (`Post_Office_<n>`): picture, title,
subtitle, the hold prompt in `dynamic_list_item_prompt_text_raw`, and a select hash of its own
(no script reads the page's events). An empty list shows `POST_OFFICE_EMPTY`.

### Minigame menus

`minigame_data` (`net_main_offline` `func_2228`) is read by the `pm_flow_minigame` scenes
(`pm_flow_mp` hosts it from the launcher entries `mp_minigame`, `_landing` and `_jip_landing`):

- `root_minigame_options`: `minigame_sub_header_raw_text` (raw), the buy-in prompt
  (`minigame_game_buy_in_raw_text`, `_visible`, `_enabled`, sending
  `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_GAME_BUY_IN_EVENT`), `minigame_ui_is_forced` (hides Back,
  shows Leave) and the picture; fixed rows Players, Game Details, Rules, Invite Players, Invites,
  Log and Quit, bound to the root page's `player_menu_data` bools.
- `minigame_details`, `minigame_landing` and `minigame_jip_landing`: the picture
  (`minigame_game_details_texture_dictionary`, `_texture`) and `minigame_game_details_body_text`
  (a label key string; the game's default `NET_MG_POKER_LEGAL_GAME_DETAILS`). The landing page adds
  the public game prompt (`minigame_game_landing_public_buy_in_raw_text`, `_visible`,
  `_enabled`) and Host Private Game (`minigame_game_landing_private_visible`, `_enabled`).
- The join in progress page's Continue sends
  `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_CONTINUE_FROM_JIP_EVENT`; its state links `continue` to
  the menu and the screen fires none. No MP script reads the hash; native-playermenu requests
  `continue`. Players (`PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_PLAYERS_EVENT`) shows the players
  page's list, as the root's Players row does.

## Core API

`@native-playermenu/client/api.lua` defines `NativePlayerMenu`:

- `GetPage(id)`: a page's handle (`main`, `camp`, `campSize`, `campLocation`, `stables`,
  `horses`, `vehicles`, `options`, `jobs`, `matchmaking`, `emotes`, `walkStyles`,
  `gunSpinning`, `players`, `playerOptions`, `posses`, `posse`, `posseSettings`, `posseCreate`,
  `moonshine`, `cloudDrop`, `animalSightings`, `bountyReplay`, `gfhMissions`, `minigame`). It
  has `Set(key, value)`, `Set(table)`, `Set<Key>(value)`, `Update(patch)`,
  `Get(key)`, `Get<Key>()`. `NativePlayerMenu.unset` gives a key back to its default. The last
  resource to set a key wins; keys stay while the menu is closed and are written when it opens.
- `Open(options)`: `options.page` is where it opens (`main` by default, `campSize`,
  `matchmaking`, `emotes`, `moonshine`, `cloudDrop`, `animalSightings`, `bountyReplay`,
  `gfhMissions`, `minigame`, `minigameLanding`, `minigameJoin`), and
  `options.interrupts` as in the other menus. Call it from a thread. `Close()`, `IsOpen()`.
- `AddEventHandler(name, handler)`: `opened`, `closed` (with `reason`), `focus` and `select`
  (`page`, `item`, `hash`: the row; a list row's `id`, an emote's `category`, on the player
  options page `player`, the id of the player picked, `landing` when the Posse row opens, and
  `alert` on Quit to Free Roam's confirm),
  `change` (`page`, `key`, `index`, `value`:
  a stepper the player turned, or the Free Roam Missions tab filter, `key` `tabs`; the
  difficulty with the focused mission's `id`) and `start` (native-playermenu started again).

Values: a text is raw text; an image is `{ dict, texture }`; money is dollars (`2.5` shows
$2.50); a stepper is `{ values = { ... }, index = 1, enabled = true, visible = true }`, its values
texts shown through label hashes, as native-lobby does; a list (the camp locations, the walk
styles, the tricks, an emote type's emotes) is `{ { id, label, checked, enabled }, ... }`, an
emote with `equipped`, `favorite`, `image` and `description`; a player is
`{ id, name, rank, color, icon, enabled }` (a posse member with `position`, `reputation`,
`hostility`, `hostilityColor`, and any player with `posse`, a description panel); Quick Join's
`lines` is `{ text, ... }`; the options and moonshine price is native-lib's price detail
(`{ cash = 5 }`, `{ gold = 2, was = 3 }`, `rank`, `affordable`, ...). A posse is
`{ id, name, members, icon = "leader" | "deputy", checked, enabled, details }`, a description
panel `{ leader, reputation, type, hostility, hostilityColor, pictures }`; a mission card
`{ id, title, subtitle, image, done, timed, enabled }` (with `details`, `location` or `mission`
on its page; on Free Roam Missions `tab`, `prompt`, `description`, `note`, `cost`, `affordable`); a horse or vehicle `{ id, name, subtitle, icon, checked, enabled, stats }`.

The menu changes only the stepper the player turned (its `index`), which emote type the list
shows, the emote details panel, the player the options are for, which players the shared list
shows, the posse, member, mission and stable details of the focused row, the stats block's view, and the links the
wrappers wait for; every other change (ticks, equipped, favorites, the emote filter, joining a
posse, the active horse) is the resource's.

## Remainder

Audited 2026-12-04 against the UI files, the scripts and the game (taking the flow's links with
`UI_STATE_MACHINE_REQUEST_TRANSITION` and loading flow blocks with `_UIFLOWBLOCK_REQUEST`). Free
Roam Missions, the minigame menus, the post office, the invites page, the telegram playlists
(`telegrams`) and the single player Log (`log`: `player_menu_root_filter_index` its starting tab,
`isLastFocusedInviteFromPlayer` from the focused invite's `profile`) are built. So are the posse
pages' last screens:

- Member positions (`posse_member_positions`): no row names the settings screen's
  `to_posse_member_positions` link and no game script requests it, so `NativePlayerMenu.Show`
  takes it (`"positions"`, only from `pm_posse_settings`). `posse.positions` fills
  `posse_player_data.posse_player_and_text_collection` (`pm_dynamic_player_entry_and_text` rows
  `Posse_Position_Root_<n>`: name, color, `position` as the second line; the select hash is our own
  `PLAYER_MENU_POSSE_MEMBER_POSITION_SELECT_EVENT`, as no script writes these rows);
  `promoteEnabled` / `demoteEnabled` the prompts, whose events carry the last focused or selected
  member's `id`.
- Team Infighting (`posse_versus_infighting`): a mode with `infighting = true` writes the link
  `TO_VERSUS_INFIGHTING` (`net_main_offline` func_5811, content type 4). On the screen the players
  list shows the posse's `members` and the players_pages D-pad prompt becomes `changeTeam`
  (`NM_MW_POSSE_VERSUS_CHANGE_TEAM`, hash `PLAYER_MENU_POSSE_VERSUS_INFIGHTING_SWAP_TEAM_EVENT`,
  `player_menu` func_1093); leaving the screen writes the players page's prompt again.
- The vehicle specialty pages (`vehicle_defaults` and its four selections): `stable_vehicles` has
  no Specialty row, so `Show("vehicleSpecialty")` takes `to_specialty` from `pm_stable_vehicles`.
  Their fields are the horse specialty pages'.

- The root page's sub header for the local player (`player_menu` func_841 and func_1531): `main`
  `rank` writes the rank text and the `GENERIC_TEXTURES_TU` / `MP_RANK_SHIELD` badge (hidden
  without a rank), `status` the status icon (`OVERHEAD_NORMAL`, `OVERHEAD_SPEAKER`,
  `OVERHEAD_SPEAKER_OFF`, `OVERHEAD_LEADER`). The game picks them from voice chat and the posse;
  here the resource sets them.

Not buildable (UI fields plan C17 and C18):

- Base archive only, so the game never loads them: `posse_member_responsibilities`,
  `posse_member_earnings`, `posse_stats`, `player_menu/notifications`, `spawn_location`,
  `0x104566D5` (`mp/players_invite`) and the non-input3 `mp/horses`. In game the base-only flows
  (`player_menu/flow_mp_jobs`, `mount_selector`) give 0 from `_UIFLOWBLOCK_REQUEST`, and taking
  `to_posse_stats` hides the posse options and draws nothing, with Back gone.
- No state or link reaches them: `gfh_mission_details` (`0x9720CF4`; Details switches the
  description in place), `mp/bounty` (`0x18F1355F`, in no flow) and `input3/manage_hierarchy`
  (its state has no link; a transition by the state's name does nothing).
- The invite card's picture: `IMG_LOCATION` sizes itself to a texture no game script writes; it
  didn't show in game (see [invites](../site/playermenu/menu/invites.md)).

## In-game checks

Queued, none run (`/playermenu` in example-playermenu):

1. `/playermenu`: the menu opens on the root page with the example's header and footer; Online
   Options, Jobs, Stables, Posse and Camp & Properties open; the rows of pages not built
   (Invites, Telegrams and the others) show grayed. Expected: every row the game shows; the sub headers show the page
   names (engine).
2. Camp: the flag stepper shows Raised / Lowered and turning it prints `change`; Camp Stats shows
   the district, size, fee and picture. Set Camp Location goes on to the size page (the
   wrapper's `next`).
3. `/playermenu camp`: opens on the size page; Small Camp / Large Camp show the fee and
   description; picking one opens the location list with ticks and the price.
4. Online Options: the voice, session and passive steppers turn and print `change`; Hostility
   shows its value in its color; the details panel shows the picture, text and price; Respawn and
   Change Appearance print `select` (Change Appearance after its confirm alert).
5. Jobs: only the visible playlists show, disabled ones gray; picking one prints `select` with
   its playlist; the details photo shows.
6. `/playermenu join`: lands on the root page (the entry's target state is gone, see the
   entries table); seen in game 2026-12-01. The lines show on no page (check 19).
7. Online Options > Walking Style: five walk styles, Default ticked; picking Drunk ticks it and
   prints `Selected walkStyles drunk.`. Gun Spinning: four tricks with the Preview prompt;
   picking one ticks it.
8. `/playermenu emotes`: the four emote types; Greets lists three emotes with the details
   picture of the focused one. Equip ticks it (the prompt turns to Unequip); Favor (on an
   equipped emote) shows the corner mark; Show Equipped leaves the equipped ones only and turns
   to Show All.
9. Players: you, Sadie Adler and Charles Smith with their rank badges, under "All Players" with
   the arrows and the Filter prompt. Picking Charles opens his options with his name in the sub
   header, Game Voice Chat "Session" and the Mute prompt; Message prints
   `Selected playerOptions message for charles.`; Back returns to the list (the cleanup
   wrapper's `next`). The camp location page still shows its district title after.
10. Posse: lands on "Posses Nearby" with The Riders (3/7) and The Drifters; focusing one shows
    the panel (leader, reputation, type, hostility in green). Picking The Drifters opens its
    options with Join; Join ticks it on the list and Back returns to the list. Form a Posse
    shows the three steppers, Camp (your district), Name and the $2.00 admin fee; Form a Posse
    adds Your Posse and opens its options. Expected: each wrapper moves on with our link.
11. Posse options: Posse Members lists the members under "Posse Members" with the member panel
    of the focused one; picking one opens their options. Invite to Posse shows the players.
    Posse Versus lists Infighting. Settings shows the name, type and the privacy, outfit and
    friendly fire steppers.
12. Players > Charles > View Posse: prints `openPosse` for charles and lands on The Riders'
    options. Expected: the View Posse wrapper's `next`, then the options wrapper's `next`.
13. Stables > Horses > Owned Horses: Buck (ticked) and Dusty with their blips; focusing one
    shows the stat bars, the health and stamina rings and the info lines; picking Dusty ticks
    it. The access, cargo access and leading steppers turn and print `change`. Vehicles shows
    the Hunting Wagon with its text stats.
14. `/playermenu moonshine`: the two shack locations under "Moonshine Shacks" with the picture
    and the $25.00 price; holding Purchase on one ticks it. `/playermenu playlists` (or Telegrams
    on the root page): Featured Telegrams and Story Telegrams under TELEGRAMS, the focused one's
    description under the list; picking Story Telegrams opens the missions under its name with A
    Bad Lot only. `/playermenu telegrams`: the two
    missions as cards, Abe's Feud with the clock; Details on A Bad Lot shows its picture and
    text; picking it shows the tick. `/playermenu sightings`: the bear and elk cards, the map
    picture following the focused one, Start Poached Animals prints `hideout`.
    `/playermenu bounties`: the two bounties under "Legendary Bounties" with three stars;
    picking Yukon Nik turns them to four.

15. `/playermenu freeroam`: Free Roam Missions with the tab filter on "Free Roam Missions" and
    A Duel at Dawn with its Launch Mission hold prompt; focusing it shows its description and
    "Standard" under the list, and the difficulty prompt. Turning the difficulty prints `change`
    (Hardcore) and shows it; turning the tab shows Etta Doyle with its 15 Capitale cost; holding
    Launch on a mission prints `select` and ticks it. Expected: the menu reads `GFH_MENU`.
16. `/playermenu poker`: the poker menu with "Poker", the Valentine picture, the Players, Game
    Details, Rules and Invite Players rows and the buy-in prompt; Game Details shows the text.
    `/playermenu pokerlanding`: the picture, the text and the public game (Buy In $10.00) and Host
    Private Game prompts; using the buy-in hides it. `/playermenu pokerjoin`: Continue moves on
    to the poker menu (our `continue`), Quit prints `leave`.
17. `/playermenu`, Players: SleepyDuck3525, Sadie Adler and Charles Smith show no line under
    their rows. Expected: `pm_dynamic_player_entry`'s `BOTTOM_SPLIT_IMAGE` stays hidden
    (`dynamic_list_item_extra_img_one_visible` false on every row); the posse members and
    native-lobby's player and invitee rows the same.
18. Dividers, needs in-game check: Online Options with a row whose details have no price shows
    two lines over the footer. `mp_options`' `OPTION_DETAILS_PANEL` draws its `HorizontalDivider`
    with no binding (only the picture, text and `price_details` have one), right over the frame's
    `pm_footer_divider` (shown while `PLAYERS_LIST_SCROLL_VIEWER.HasItemsOutOfView` is false), so
    no field hides it. Compare with a row that has a price (one line, the price, the footer
    line). The game's script stacks them too: `player_menu` (mp) shows `price_details` only
    while Change Appearance is focused (func_29 case `0xA0FBD836`; func_367 → func_1067 clears it
    on leaving that row, Passive or Hostility), so every other row shows the two lines
    ([needs-scripts](../notes/needs-scripts-2026-12-01.md#10-dividers-what-the-game-writes)).
19. Dividers, needs in-game check: Quick Join (`/playermenu join`) shows a line under the
    lines, an empty block, then the footer's line; `matchmaking` (a stack panel of
    `match_data_entry`) has no divider, so the line comes from another attached screen or the
    host: dump the attached screens there. Moonshine Shacks' price (`shop_footer_price` at row 4
    of `moonshine_properties`) has no divider above it in the screen, unlike Camp Size's
    `CAMP_SIZE_DAILY_PRICE` (a divider shown while the page has rows), so the missing line
    matches the screen as written. The Daily Challenges page is not built.
    The game's lines: `net_main_offline` func_900, when matchmaking starts, writes the series
    (`NET_PLAYLIST_*` / `NM_BUCKET_*`) or mission name and `NM_PLAYLIST_MATCHMADE_PLAYERS`
    ("Matched Players: 1") and removes the other six rows; `player_menu` func_372 shows Exit
    Matchmaking while it runs. The example writes the same two lines. Seen 2026-12-02: the
    page reported for `/playermenu join` lists Jobs' playlists (Showdown Series, Race Series,
    Story Mission On-Call, Series Playlist On-Call), not the lines: no update_4 flow loads
    `sidemenus/player_menu/mp/matchmaking` (only data_0's unused `pm_flow_matchmaking` does), so
    the lines show nowhere, the game's own included. The line at mid-height is `jobs`' scroll
    arrow (`list_scroll_arrow_down`, `SCROLLER_LINE_DOWN` under its 432 pixel list) and the empty
    block its details photo (`job_list_data.details_photo_*`, unset). The game shows matchmaking
    on the root page instead, which `matchmaking`'s `active` key writes (check 21).
20. Quit to Free Roam: `/playermenu`, pick Quit to Free Roam: the alert reads "Are you sure you
    want to quit to Free Roam?" only. Posse > The Riders > Join, back to the root, Quit to Free
    Roam again: the alert adds "You will be leaving your current Posse behind.". Abandon the
    posse, Form a Posse (Your Posse, you alone): the plain alert again. Expected: the wrapper
    moves on with `to_verify_exit_solo` / `to_verify_exit_posse_member`; confirming prints
    `Selected main quit.`.
21. Matchmaking: `/playermenu`, Quick Join, pick Showdown Series, Back: the Jobs row reads "Quick
    Join [Matchmaking]" (`MATCHMAKING_ACTIVE_LINK`; if it shows the raw key, its text block isn't
    loaded) and the Exit Matchmaking prompt shows. Exit Matchmaking prints `Selected main
    cancelMatchmaking.` and the row reads "Quick Join" again with no prompt.
22. Focus: `/playermenu`, Posse > The Riders > Join: the options screen is built again and a
    shown row (Posse Versus or the first shown) has the focus box; the console prints one
    `Selected posse join.` and no second `Selected posse open.`. Up / Down move from there. Note
    which row gets the focus (the next shown, the first, or the one at Join's index).
23. `/playermenu log`: the single player Log in black and white under LOG, on its Invites tab
    (the fourth dot) with the example's three invites; View Profile shows on an invite with
    `profile` and hides on one without; Q turns to Notifications ("You have no pending
    notifications."). Seen 2026-12-04, b1491.
24. Pending in-game check: `/playermenu`, Posse > Form a Posse, then Posse Versus: Infighting
    opens TEAM INFIGHTING with Your Posse's members and Change Team on the D-pad prompt
    (pressing it prints `swapTeam`); Back, then the players list shows its own prompt again.
    Settings, then `/playermenu positions`: Member Positions lists you as Leader under the posse
    header, with Promote and Demote; Stables > Vehicles, then `/playermenu specialty`: SPECIALTY
    with the four rows. Check whether focusing a position row sends `focus` (the row's select
    behavior has no focus flag).
25. Pending in-game check: `/playermenu`: the root sub header shows your name with rank 24 in the
    rank shield after it and the normal status icon before it; Posse > Form a Posse, Back to the
    root: the leader icon. Players > Sadie, Back: the root shows your rank and icon again. Check
    the shield's size and the rank text's place against the game's own (Red Dead Online free
    roam), and the speaker icons with `main` `status` set from the console.

## Open questions

- Does the app open without the freemode script running (RedM)? The lobbies menu does
  ([lobby.md](lobby.md)), so it is expected.
- Does the camp wrapper move on with `next` from our transition, or does the flow need the
  script's own request first? If not, the location page needs `Open({ page = "campSize" })`.
- Do the walk style, trick and emote rows send the hashes `func_160`, `func_164` and `func_616`
  give them (`0x8ECB5A33`, `0x0B2D6197`, `0xB1F126F9`), and do the emote prompts send theirs with
  the row's container? If not, the events lose their `id`.
- Is the emote details picture's dictionary (`multiwheel_emotes`) loaded while the menu is open,
  or does it need a request? native-playermenu waits for it on Open when an emote has an image.
- Does the players page's filter prompt send `0x89016CD2` with the list's container (the screen
  has `IncludeBindingContext`)? native-playermenu reports it as `filter` either way.
- Whether the menu keeps its containers after it closes: the game's never removes them;
  native-playermenu removes them on close, as native-missioninfo does, so other resources see no
  stale data.
- The Posse row's landing: the game's script picks the page from the player's posse state;
  native-playermenu takes the `landing` key, else the list when posses are set. The Root row
  `posseEnabled` and View Posse start enabled, since their pages exist; a resource that runs no
  posses sets them off.
- A posse row links `to_posse_options` by itself (the game's row has no link and its script
  picks the next page); does the list move on with the link, and does the options wrapper's
  `next` come after it?
- Do the posse panels' `pm_dynamic_small_image` pictures (member head shots) show from a
  dictionary and texture a resource gives, or only from ped head shot textures?
- Are the animal sighting and bounty replay rows read from `listItemDataContainer` (as the game
  writes them) when the list itself holds no containers? native-playermenu writes them there.
- Does `locationTexture` take the district name's hash (`joaat("BIG_VALLEY")`), as the screen's
  converter keys read? The game writes `tall_trees`, lower case, which hashes the same.
- Does the Free Roam Missions difficulty event carry the focused card as its datastore
  (`IncludeBindingContext`), and its direction in the int as `func_1129` reads it?
  native-playermenu uses the card focused last and steps back on a negative int, forward
  otherwise. Does `filterIndex` hold the new tab when the filter event arrives?
- Does `currency_price` (an int the game writes, bound to a raw text) show the number?
- Does the game's script always fill `options_data.price_details` (and the trader's
  `Info.Price`) so the panel's unbound divider never sits on the footer's? Needs the scripts
  (`net_main_offline`, the trader menu), with the game closed.
- Does the join in progress page move on with our `continue` link? No MP script reads the
  Continue hash, so the game's own answer is unknown.
- Does the stats block show the focused horse when the list is the input3 one, and does the info
  toggle prompt send a hash (unknown)? native-playermenu switches the view from the horse's
  `stats.view` only.
- Needs the game's scripts (research with the game closed): does the MP `player_menu` script
  show Quick Join another way (a scene pushed by script, an older `flow_mp` with
  `playermenu_mp_matchmaking_host`), and did data_0's `flow_mp.ymt` hold that state?
- Needs scripts: how the game opens the poker rules from the minigame index's Rules row and the
  landing page's Rules prompt (`PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_RULES_EVENT`; no flow link,
  the poker help articles are in `help_articles_collection`); what answers the horse and vehicle
  access wrappers and Posse Versus' start infighting wrapper (`PLAYER_MENU_POSSE`), which have no
  link. Every hash the screens send and its event are in
  [ui-focus-events.md](../notes/ui-focus-events.md).
