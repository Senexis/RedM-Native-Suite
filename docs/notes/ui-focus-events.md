# UI Focus Events

Which UI events the screens our resources drive send as the player moves the focus or picks
something, and whether the resource maps each one to a public event. Taken from the exported UI
files (screens, widgets, flows); the in-game check lines are at the end.

## How a row's event reaches script

- A player menu row is a template the launcher flow (`pm_launcher_flow`) declares. Its
  `ScriptSelectEventHash` and `ScriptEventSelectUIChannel` properties set the hash and channel
  of the widget's `selectableScriptEventBehavior`. The input3 widgets (`list_item`,
  `pm_dynamic_text_item`, `pm_dynamic_horse_list_item`, `pm_dynamic_player_entry`, ...) set
  `OP_TRIGGER_FLAGS_ON_FOCUS OP_TRIGGER_FLAGS_ON_SELECT`: the same hash is sent as
  `ITEM_FOCUSED` on focus and `ITEM_SELECTED` on Accept. The steppers
  (`pm_dynamic_text_and_option_stepper`, `list_item_two_fields_non_interactable`) set
  `OP_TRIGGER_FLAGS_ON_FOCUS` only. Widgets without flags (`list_item_icon`, `jobs_list_item`,
  `pm_dynamic_text_item_custom`, the emote row) use the default; in game the emote rows send
  focus with it, so the default includes focus.
- So a "focus" hash is the row's select hash: there is no separate focus hash on these rows.
  `ScriptFocusEventHash` / `ScriptEventFocusUIChannel` exist only in the character creator and
  wardrobe screens, which no resource drives.
- A dynamic row (a list our code fills) binds `dynamic_list_item_select_hash` and
  `dynamic_list_item_event_channel_hash`; `dynamic_list_item_focus_hash` is bound only by the
  core (non-input3) `list_item` widget, whose `focusableScriptEventBehavior` sends it. The
  player menu maps dynamic rows by the event's datastore (the row's container), not by hash.
- Flow wrapper states (`<State><Channel>` with an `ITEM_SELECTED` `<Event>`) send their hash when
  the flow enters them and wait for script to request a link.
- Info and description blocks the game changes per focused row are datastore fields script
  writes on focus: `camp_size_data.camp_size_description_text` / `camp_size_daily_price`
  (camp size), `player_menu_data.footer_tooltip_text` (every page's footer),
  `emote_types_data.emote_specific_description`, `BountyHunterReplayMenu.descriptionText`,
  `gfh_missions_data.item_description*`, the stable stats block, the posse panels, the telegram
  mission details. native-playermenu writes the ones that follow a list row (emote details,
  posse panels, stable stats, telegram details, Free Roam Missions descriptions) itself; the
  fixed rows' texts (camp size, footer) are keys the owner sets from its `focus` handler, as
  example-playermenu does for the camp size.

## native-playermenu

Channel `PLAYER_MENU` (and `GFH_MENU` for Free Roam Missions). Every hash the screens below
send, the page / item of the `focus` / `select` event native-playermenu sends for it. Screens
`0x9128213C` and `0xD3690E27` are Free Roam Missions and the gun spinning page (hashed names).

| Screen | Kind | Hash | Channel | Event page / item |
| --- | --- | --- | --- | --- |
| log_mission_details | prompt | `UI_EVENT_REPLAY_MISSION_FROM_LOG` | UI_EVENT_CHANNEL_MISSION | **no** (other channel) |
| log_mission_details | prompt | `UI_EVENT_ABANDON_CHECKPOINT` | UI_EVENT_CHANNEL_MISSION | **no** (other channel) |
| log_notification_game_invite | prompt | `PLAYER_MENU_INVITE_ITEM_SELECTION_EVENT` | PLAYER_MENU | invites / accept |
| log_notification_game_invite | prompt | `PLAYER_MENU_INVITE_ITEM_DELETION_EVENT` | PLAYER_MENU | invites / delete |
| camp | row | `PLAYER_MENU_CAMP_SET_LOCATION_FOCUS_EVENT` | PLAYER_MENU | camp / location |
| camp | row | `PLAYER_MENU_FLAG_STATUS_SCRIPT_EVENT` | PLAYER_MENU | camp / flag (stepper) |
| camp | row | `PLAYER_MENU_CAMP_STATS_SCRIPT_EVENT` | PLAYER_MENU | camp / stats |
| camp_and_properties | row | `PLAYER_MENU_CAMP_ROOT_SCRIPT_EVENT` | PLAYER_MENU | camp / open |
| camp_and_properties | row | `PLAYER_MENU_UI_MOONSHINE_ROOT_FOCUS_EVENT` | PLAYER_MENU | moonshine / open |
| camp_size | row | `PLAYER_MENU_CAMP_SET_SIZE_SMALLEST_SCRIPT_EVENT` | PLAYER_MENU | campSize / small |
| camp_size | row | `PLAYER_MENU_CAMP_SET_SIZE_LARGEST_SCRIPT_EVENT` | PLAYER_MENU | campSize / large |
| custom_job | prompt | `PLAYER_MENU_CUSTOM_JOB_START_EVENT` | PLAYER_MENU | jobs / customJob |
| emote_selector_types | row | `PLAYER_MENU_EMOTE_TYPES_GREET_EVENT` | PLAYER_MENU | emotes / greets |
| emote_selector_types | row | `PLAYER_MENU_EMOTE_TYPES_ANTAGONIZE_EVENT` | PLAYER_MENU | emotes / taunts |
| emote_selector_types | row | `PLAYER_MENU_EMOTE_TYPES_ACTION_EVENT` | PLAYER_MENU | emotes / actions |
| emote_selector_types | row | `PLAYER_MENU_EMOTE_TYPES_REACTION_EVENT` | PLAYER_MENU | emotes / reactions |
| horse_defaults | row | `PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_RACE_FOCUS_EVENT` | PLAYER_MENU | horses / specialtyRace |
| horse_defaults | row | `PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_COOP_FOCUS_EVENT` | PLAYER_MENU | horses / specialtyCoop |
| horse_defaults | row | `PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_COMPETITIVE_FOCUS_EVENT` | PLAYER_MENU | horses / specialtyCompetitive |
| horse_defaults | row | `PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_FREEROAM_FOCUS_EVENT` | PLAYER_MENU | horses / specialtyFreeroam |
| horses | prompt | `PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT` | PLAYER_MENU | horses / swapStats |
| invite_players | prompt | `PLAYER_MENU_PLAYER_LIST_INVITE_ALL_PLAYERS_EVENT` | PLAYER_MENU | players / inviteAll |
| invites | prompt | `PLAYER_MENU_INVITE_ITEM_DELETION_EVENT` | PLAYER_MENU | invites / delete |
| invites | prompt | `PLAYER_MENU_INVITE_ITEM_FILTER_EVENT` | PLAYER_MENU | invites / filter |
| jobs | row | `PLAYER_MENU_MATCHMAKE_HARDCORE_EVENT` | PLAYER_MENU | jobs / hardcore |
| jobs | row | `PLAYER_MENU_MATCHMAKE_CAPTURE_EVENT` | PLAYER_MENU | jobs / capture |
| jobs | row | `PLAYER_MENU_MATCHMAKE_SHOOTOUT_EVENT` | PLAYER_MENU | jobs / shootout |
| jobs | row | `PLAYER_MENU_MATCHMAKE_PSN1_EVENT` | PLAYER_MENU | jobs / psn1 |
| jobs | row | `PLAYER_MENU_MATCHMAKE_PSN2_EVENT` | PLAYER_MENU | jobs / psn2 |
| jobs | row | `PLAYER_MENU_MATCHMAKE_FEATURED_001_EVENT` | PLAYER_MENU | jobs / featured |
| jobs | row | `PLAYER_MENU_MATCHMAKE_ADVERSARY_SMALL_EVENT` | PLAYER_MENU | jobs / showdownSmall |
| jobs | row | `PLAYER_MENU_MATCHMAKE_ADVERSARY_MEDIUM_EVENT` | PLAYER_MENU | jobs / showdown |
| jobs | row | `PLAYER_MENU_MATCHMAKE_ADVERSARY_LARGE_EVENT` | PLAYER_MENU | jobs / showdownLarge |
| jobs | row | `PLAYER_MENU_MATCHMAKE_ELIMINATION_MEDIUM_EVENT` | PLAYER_MENU | jobs / elimination |
| jobs | row | `PLAYER_MENU_MATCHMAKE_ELIMINATION_LARGE_EVENT` | PLAYER_MENU | jobs / eliminationLarge |
| jobs | row | `PLAYER_MENU_MATCHMAKE_RACE_EVENT` | PLAYER_MENU | jobs / race |
| jobs | row | `PLAYER_MENU_MATCHMAKE_NOMINATED_EVENT` | PLAYER_MENU | jobs / nominated |
| jobs | row | `PLAYER_MENU_MATCHMAKE_DEBUG_PLAY_SERIES_1_EVENT` | PLAYER_MENU | jobs / debug1 |
| jobs | row | `PLAYER_MENU_MATCHMAKE_DEBUG_PLAY_SERIES_2_EVENT` | PLAYER_MENU | jobs / debug2 |
| jobs | row | `PLAYER_MENU_MATCHMAKE_DEBUG_PLAY_SERIES_3_EVENT` | PLAYER_MENU | jobs / debug3 |
| jobs | row | `PLAYER_MENU_MATCHMAKE_STORY_EVENT` | PLAYER_MENU | jobs / story |
| jobs | row | `PLAYER_MENU_MATCHMAKE_SERIES_ON_CALL_EVENT` | PLAYER_MENU | jobs / onCall |
| jobs_elimination | row | `PLAYER_MENU_MATCHMAKE_ELIMINATION_MEDIUM_EVENT` | PLAYER_MENU | jobs / elimination |
| jobs_elimination | row | `PLAYER_MENU_MATCHMAKE_ELIMINATION_LARGE_EVENT` | PLAYER_MENU | jobs / eliminationLarge |
| jobs_showdown | row | `PLAYER_MENU_MATCHMAKE_ADVERSARY_SMALL_EVENT` | PLAYER_MENU | jobs / showdownSmall |
| jobs_showdown | row | `PLAYER_MENU_MATCHMAKE_ADVERSARY_MEDIUM_EVENT` | PLAYER_MENU | jobs / showdown |
| jobs_showdown | row | `PLAYER_MENU_MATCHMAKE_ADVERSARY_LARGE_EVENT` | PLAYER_MENU | jobs / showdownLarge |
| legendary_bounty_replay | prompt | `PLAYER_MENU_REPLAY_BOUNTY_TRANSLATE_SCRIPT_EVENT` | PLAYER_MENU | bountyReplay / read |
| manage_hierarchy | prompt | `PLAYER_MENU_VIEW_POSSE_FOCUS_EVENT` | PLAYER_MENU | posse / hierarchy |
| minigame_jip_landing | prompt | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_CONTINUE_FROM_JIP_EVENT` | PLAYER_MENU | minigame / continue |
| minigame_jip_landing | prompt | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_EXIT_TO_FREEROAM_EVENT` | PLAYER_MENU | minigame / leave |
| minigame_landing | prompt | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_HOST_PRIVATE_EVENT` | PLAYER_MENU | minigame / hostPrivate |
| minigame_landing | prompt | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_PUBLIC_BUY_IN_EVENT` | PLAYER_MENU | minigame / publicBuyIn |
| minigame_landing | prompt | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_RULES_EVENT` | PLAYER_MENU | minigame / rules |
| moonshine_property | row | `PLAYER_MENU_MOONSHINE_LOCATION_ROOT_SCRIPT_EVENT` | PLAYER_MENU | moonshine / propertyLocation |
| moonshine_property | row | `PLAYER_MENU_MOONSHINE_INVITE_ROOT_SCRIPT_EVENT` | PLAYER_MENU | moonshine / propertyInvite |
| mp_options | row | `PLAYER_MENU_OPTIONS_KILL_SELF_EVENT` | PLAYER_MENU | options / respawn |
| mp_options | row | `PLAYER_MENU_EMOTES_ROOT_SCRIPT_EVENT` | PLAYER_MENU | options / emotes |
| mp_options | row | `PLAYER_MENU_WALK_STYLES_ROOT_SCRIPT_EVENT` | PLAYER_MENU | options / walkStyles |
| mp_options | row | `PLAYER_MENU_GUN_SPINNING_ROOT_SCRIPT_EVENT` | PLAYER_MENU | options / gunSpinning |
| mp_options | row | `PLAYER_MENU_HOSTILITY_FOCUS_EVENT` | PLAYER_MENU | options / hostility |
| mp_options | row | `PLAYER_MENU_CHARACTER_CREATOR` | PLAYER_MENU | options / changeAppearance |
| player_options | prompt | `PLAYER_MENU_PLAYER_OPTIONS_MUTE_SELECT_EVENT` | PLAYER_MENU | playerOptions / mute |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_KICK_POSSE_MEMBER_SELECT_EVENT` | PLAYER_MENU | playerOptions / kickFromPosse |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_INVITE_TO_POSSE_SELECT_EVENT` | PLAYER_MENU | playerOptions / inviteToPosse |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_INVITE_TO_SESSION_SELECT_EVENT` | PLAYER_MENU | playerOptions / inviteToSession |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_JOIN_SESSION_SELECT_EVENT` | PLAYER_MENU | playerOptions / joinSession |
| player_options | row | `PLAYER_MENU_VIEW_ABILITY_LOADOUT_FOCUS_EVENT` | PLAYER_MENU | playerOptions / viewAbilityLoadout |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_VIEW_POSSE_FOCUS_EVENT` | PLAYER_MENU | playerOptions / viewPosse |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_ADD_FRIEND_SELECT_EVENT` | PLAYER_MENU | playerOptions / addFriend |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_REMOVE_FRIEND_EVENT` | PLAYER_MENU | playerOptions / removeFriend |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_MESSAGE_SELECT_EVENT` | PLAYER_MENU | playerOptions / message |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_REPORT_FOCUS_EVENT` | PLAYER_MENU | playerOptions / report |
| player_options | row | `PLAYER_MENU_PLAYER_OPTIONS_GAMERCARD_SELECT_EVENT` | PLAYER_MENU | playerOptions / gamerCard |
| player_report | row | `PLAYER_MENU_PLAYER_REPORT_CHEATING_SELECT_EVENT` | PLAYER_MENU | playerOptions / reportCheating |
| player_report | row | `PLAYER_MENU_PLAYER_REPORT_ABUSIVE_CHAT_SELECT_EVENT` | PLAYER_MENU | playerOptions / reportAbusiveChat |
| player_report | row | `PLAYER_MENU_PLAYER_REPORT_DISRUPTIVE_BEHAVIOUR_SELECT_EVENT` | PLAYER_MENU | playerOptions / reportDisruptive |
| player_report | row | `PLAYER_MENU_PLAYER_REPORT_OFFENSIVE_BEHAVIOUR_SELECT_EVENT` | PLAYER_MENU | playerOptions / reportOffensive |
| player_report_cheating | row | `PLAYER_MENU_PLAYER_REPORT_CHEATING_SCRIPT_EVENT` | PLAYER_MENU | playerOptions / reportCheatingSubmit |
| player_report_offensive | row | `PLAYER_MENU_PLAYER_REPORT_OPN_SELECT_EVENT` | PLAYER_MENU | playerOptions / reportOffensiveName |
| player_report_offensive | row | `PLAYER_MENU_PLAYER_REPORT_OHN_SELECT_EVENT` | PLAYER_MENU | playerOptions / reportOffensiveHorseName |
| posse_create | row | `PLAYER_MENU_POSSE_CREATE_CAMP_FOCUS_EVENT` | PLAYER_MENU | posseCreate / camp |
| posse_create | row | `PLAYER_MENU_POSSE_CREATE_POSSE_NAME_EVENT` | PLAYER_MENU | posseCreate / name |
| posse_create | row | `PLAYER_MENU_POSSE_SELECTION_EVENT_CREATE_POSSE` | PLAYER_MENU | posseCreate / submit |
| posse_join_list | prompt | `PLAYER_MENU_NAVIGATION_POSSE_CREATE_ENTER_EVENT` | PLAYER_MENU | posses / create (wrapper) |
| posse_join_list_empty | prompt | `PLAYER_MENU_NAVIGATION_POSSE_CREATE_ENTER_EVENT` | PLAYER_MENU | posses / create (wrapper) |
| posse_member_positions | prompt | `PLAYER_MENU_PLAYER_OPTIONS_PROMOTE_PLAYER_DEPUTY_EVENT` | PLAYER_MENU | posse / promote |
| posse_member_positions | prompt | `PLAYER_MENU_PLAYER_OPTIONS_DEMOTE_PLAYER_MEMBER_EVENT` | PLAYER_MENU | posse / demote |
| posse_options | row | `PLAYER_MENU_VIEW_POSSE_JOIN_EVENT` | PLAYER_MENU | posse / join |
| posse_options | row | `PLAYER_MENU_VIEW_POSSE_ACTIVATE_EVENT` | PLAYER_MENU | posse / reform |
| posse_options | row | `PLAYER_MENU_VIEW_POSSE_REJOIN_EVENT` | PLAYER_MENU | posse / rejoin |
| posse_options | row | `PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_MEMBERS` | PLAYER_MENU | posse / members |
| posse_options | row | `PLAYER_MENU_VIEW_POSSE_VERSUS_EVENT` | PLAYER_MENU | posse / versus |
| posse_options | row | `PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_SETTINGS` | PLAYER_MENU | posse / settings |
| posse_options | row | `PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_PLAYER_INVITE` | PLAYER_MENU | posse / invite |
| posse_options | row | `PLAYER_MENU_POSSE_SETTINGS_LEAVE_POSSE_EVENT` | PLAYER_MENU | posse / abandon |
| posse_options | row | `PLAYER_MENU_POSSE_SETTINGS_DEACTIVATE_POSSE_EVENT` | PLAYER_MENU | posse / standDown |
| posse_settings | prompt | `PLAYER_MENU_NAVIGATION_BACK_POSSE_SETTINGS_SCRIPT_EVENT` | PLAYER_MENU | posseSettings / back |
| posse_settings | row | `PLAYER_MENU_POSSE_TYPE_FOCUS_EVENT` | PLAYER_MENU | posseSettings / type |
| posse_settings | row | `PM_POSSE_SETTINGS_BUTTON_CAMP` | PLAYER_MENU | posseSettings / camp |
| posse_settings | row | `PLAYER_MENU_POSSE_SETTINGS_POSSE_NAME_EVENT` | PLAYER_MENU | posseSettings / rename |
| posse_settings | row | `PLAYER_MENU_POSSE_SETTINGS_DISBAND_POSSE_EVENT` | PLAYER_MENU | posseSettings / disband |
| posse_settings | row | `PLAYER_MENU_POSSE_SETTINGS_ABANDON_POSSE_EVENT` | PLAYER_MENU | posseSettings / abandon |
| root_minigame_options | prompt | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_EXIT_TO_FREEROAM_EVENT` | PLAYER_MENU | minigame / leave |
| root_minigame_options | prompt | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_GAME_BUY_IN_EVENT` | PLAYER_MENU | minigame / buyIn |
| root_minigame_options | row | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_PLAYERS_EVENT` | PLAYER_MENU | minigame / players |
| root_minigame_options | row | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_GAME_DETAILS_EVENT` | PLAYER_MENU | minigame / details |
| root_minigame_options | row | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_RULES_EVENT` | PLAYER_MENU | minigame / rules |
| root_minigame_options | row | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_INVITE_PLAYERS_EVENT` | PLAYER_MENU | minigame / invitePlayers |
| root_minigame_options | row | `PLAYER_MENU_INVITES_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / invites |
| root_minigame_options | row | `PLAYER_MENU_LOG_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / log |
| root_minigame_options | row | `PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_EXIT_TO_FREEROAM_EVENT` | PLAYER_MENU | minigame / leave |
| root_options | prompt | `PLAYER_MENU_CANCEL_MATCHMAKING_SCRIPT_EVENT` | PLAYER_MENU | main / cancelMatchmaking |
| root_options | row | `PLAYER_MENU_PLAYERS_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / players |
| root_options | row | `PLAYER_MENU_INVITES_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / invites |
| root_options | row | `PLAYER_MENU_TELEGRAM_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / telegrams |
| root_options | row | `PLAYER_MENU_PINNED_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / pinned |
| root_options | row | `PLAYER_MENU_LOG_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / log |
| root_options | row | `PLAYER_MENU_DAILY_CHALLENGES_SCRIPT_EVENT` | PLAYER_MENU | main / dailyChallenges |
| root_options | row | `PLAYER_MENU_POSSE_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / posse |
| root_options | row | `PLAYER_MENU_UI_CAMP_AND_PROPERTIES_ROOT_FOCUS_EVENT` | PLAYER_MENU | main / campAndProperties |
| root_options | row | `PLAYER_MENU_STABLES_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / stables |
| root_options | row | `PLAYER_MENU_JOBS_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / jobs |
| root_options | row | `PLAYER_MENU_OPTIONS_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / options |
| root_options | row | `PLAYER_MENU_EXIT_TO_FREEROAM_ROOT_SCRIPT_EVENT` | PLAYER_MENU | main / quitRow |
| stable_horses | row | `PLAYER_MENU_STABLE_HORSES_FOCUS_EVENT` | PLAYER_MENU | horses / horses |
| stable_horses | row | `PLAYER_MENU_STABLE_HORSE_SPECIALTY_FOCUS_EVENT` | PLAYER_MENU | horses / specialty |
| stable_horses | row | `PLAYER_MENU_STABLE_HORSE_ACCESS_FOCUS_EVENT` | PLAYER_MENU | horses / access (stepper) |
| stable_horses | row | `PLAYER_MENU_STABLE_HORSE_CARGO_ACCESS_FOCUS_EVENT` | PLAYER_MENU | horses / cargoAccess (stepper) |
| stable_horses | row | `PLAYER_MENU_STABLE_LEADING_FOCUS_EVENT` | PLAYER_MENU | horses / leading (stepper) |
| stable_horses | row | `PLAYER_MENU_STABLE_HORSE_DISMOUNT_FOCUS_EVENT` | PLAYER_MENU | horses / dismount |
| stable_vehicles | row | `PLAYER_MENU_STABLE_VEHICLES_FOCUS_EVENT` | PLAYER_MENU | vehicles / vehicles |
| stable_vehicles | row | `PLAYER_MENU_STABLE_VEHICLE_ACCESS_FOCUS_EVENT` | PLAYER_MENU | vehicles / access (stepper) |
| stable_vehicles | row | `PLAYER_MENU_STABLE_VEHICLE_DISMOUNT_FOCUS_EVENT` | PLAYER_MENU | vehicles / dismount |
| stables | row | `PLAYER_MENU_STABLE_HORSES_SCRIPT_EVENT` | PLAYER_MENU | stables / horses |
| stables | row | `PLAYER_MENU_STABLE_VEHICLES_SCRIPT_EVENT` | PLAYER_MENU | stables / vehicles |
| vehicle_defaults | row | `PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_RACE_FOCUS_EVENT` | PLAYER_MENU | vehicles / specialtyRace |
| vehicle_defaults | row | `PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_COOP_FOCUS_EVENT` | PLAYER_MENU | vehicles / specialtyCoop |
| vehicle_defaults | row | `PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_COMPETITIVE_FOCUS_EVENT` | PLAYER_MENU | vehicles / specialtyCompetitive |
| vehicle_defaults | row | `PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_FREEROAM_FOCUS_EVENT` | PLAYER_MENU | vehicles / specialtyFreeroam |
| vehicles | prompt | `PLAYER_MENU_VEHICLE_SWAP_STATS_SELECTION_EVENT` | PLAYER_MENU | vehicles / swapStats |
| log_root | prompt | `PLAYER_MENU_INVITE_ITEM_DELETION_EVENT` | PLAYER_MENU | invites / delete |
| log_root | prompt | `PLAYER_MENU_INVITE_ITEM_R3_EVENT` | PLAYER_MENU | invites / profile |
| 0x9128213C | prompt | `GFH_MISSION_MENU_UI_DETAILS` | GFH_MENU | gfhMissions / details |
| 0x9128213C | prompt | `GFH_MISSION_MENU_UI_OPTION_STEPPER_EVENT_DIFFICULTY_CHANGED` | GFH_MENU | `change` gfhMissions / difficulty |
| 0x9128213C | prompt | `GFH_MISSION_MENU_UI_FILTER_CHANGE_EVENT` | GFH_MENU | `change` gfhMissions / tabs |
| 0xD3690E27 | prompt | `PLAYER_MENU_GUN_SPINNING_PREVIEW_EVENT` | PLAYER_MENU | gunSpinning / preview |

The flows' wrapper states:

| Flow | Kind | Hash | Channel | Event page / item |
| --- | --- | --- | --- | --- |
| flow_mp | flow wrapper | `PLAYER_MENU_NAVIGATION_POSSE_SCRIPT_EVENT` | PLAYER_MENU | posses / open (wrapper) |
| flow_mp | flow wrapper | `PLAYER_MENU_NAVIGATION_POSSE_CREATE_EXIT_EVENT` | PLAYER_MENU | posseCreate / back (wrapper) |
| flow_mp | flow wrapper | `PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_BACKOUT_EVENT` | PLAYER_MENU | posse / back (wrapper) |
| flow_mp | flow wrapper | `PLAYER_MENU_CHARACTER_CREATOR_LAUNCH` | PLAYER_MENU | options / changeAppearanceConfirm |
| flow_mp | flow wrapper | `PLAYER_MENU_NAVIGATION_LOG_TASK_CHECKLIST_EVENT` | PLAYER_MENU | log / checklist (wrapper) |
| flow_mp | flow wrapper | `PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN` | PLAYER_MENU | main / quitPrompt (wrapper) |
| flow_mp | flow wrapper | `PLAYER_MENU_EXIT_TO_FREEROAM_EVENT` | PLAYER_MENU | main / quit |
| flow_mp_camp | flow wrapper | `PLAYER_MENU_NAVIGATION_CAMP_LOCATION_SCRIPT_EVENT` | PLAYER_MENU | camp / setLocation (wrapper) |
| flow_mp_player_options | flow wrapper | `PLAYER_MENU_PLAYER_OPTIONS_CLEANUP_EVENT` | PLAYER_MENU | playerOptions / back (wrapper) |
| flow_mp_player_options | flow wrapper | `PLAYER_MENU_PLAYER_OPTIONS_POSSE_OPTIONS_SELECT_EVENT` | PLAYER_MENU | playerOptions / openPosse (wrapper) |
| flow_mp_posse_options | flow wrapper | `PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT` | PLAYER_MENU | posse / open (wrapper) |
| flow_mp_posse_options | flow wrapper | `PLAYER_MENU_POSSE` | PLAYER_MENU | posse / startInfighting |
| flow_mp_posse_options | flow wrapper | `PLAYER_MENU_POSSE_VERSUS_INFIGHTING_SWAP_TEAM_EVENT` | PLAYER_MENU | posse / swapTeam (wrapper) |
| flow_mp_posse_options | flow wrapper | `PLAYER_MENU_POSSE_SETTINGS_RAISE_LOWER_FLAG_EVENT` | PLAYER_MENU | posseSettings / flag (wrapper) |
| flow_mp_posse_options | flow wrapper | `PLAYER_MENU_POSSE_SETTINGS_PERSISTENCE_TOGGLE_EVENT` | PLAYER_MENU | posseSettings / persistence (wrapper) |
| flow_mp_stable_horses | flow wrapper | `PLAYER_MENU_HORSES_SELECTION_EVENT` | PLAYER_MENU | horses / open (wrapper) |
| flow_mp_stable_horses | flow wrapper | `PLAYER_MENU_HORSE_ACCESS_SELECTION_EVENT` | PLAYER_MENU | horses / accessMenu |
| flow_mp_stable_horses | flow wrapper | `PLAYER_MENU_HORSE_DISMOUNT_SELECTION_EVENT` | PLAYER_MENU | horses / dismount (wrapper) |
| flow_mp_stable_vehicles | flow wrapper | `PLAYER_MENU_VEHICLES_SELECTION_EVENT` | PLAYER_MENU | vehicles / open (wrapper) |
| flow_mp_stable_vehicles | flow wrapper | `PLAYER_MENU_VEHICLE_ACCESS_SELECTION_EVENT` | PLAYER_MENU | vehicles / accessMenu |
| flow_mp_stable_vehicles | flow wrapper | `PLAYER_MENU_VEHICLE_DISMOUNT_SELECTION_EVENT` | PLAYER_MENU | vehicles / dismount (wrapper) |

The rows native-playermenu writes itself are mapped by their container, whatever hash they
send: the players list (`0x0F0D84B7`), the posse list (`0x11C818C4`), Posse Versus' modes
(`0x3111D25C` select, `0x538A2EAA` focus), the emote rows (`0xB1F126F9`, their Favor and Show
All prompts `0x45E9EB2C` and `0xE103B3B1`), camp locations (`0x5F8C83CD`), the stable lists
(`0xB98E36D6`, `0x8F535831`), the mission cards and the steppers (`STEPPER_CHANGED` sends
`change`). The players list's left / right prompt is `0x89016CD2`.

Not handled:

- `UI_EVENT_REPLAY_MISSION_FROM_LOG`, `UI_EVENT_ABANDON_CHECKPOINT` (log mission details) go on
  `UI_EVENT_CHANNEL_MISSION`, which the menu doesn't read; the Log's pages are the game's.
- The poker index's Rules row and the landing page's Rules prompt send `minigame` / `rules`, but
  no flow link follows: the game's script opens the rules (the `help_articles_collection`
  datastore holds poker articles). Needs scripts.
- `PLAYER_MENU_HORSE_ACCESS_SELECTION_EVENT` and `PLAYER_MENU_VEHICLE_ACCESS_SELECTION_EVENT`
  wrappers and `PLAYER_MENU_POSSE` (start infighting) have no link in their flow: the event
  fires, nothing moves the flow on. Needs scripts.
- `PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN` links `to_verify_exit_posse_member` when the `main`
  page's `quitAlert` is `"posseMember"`, else `to_verify_exit_solo`; the game's `player_menu`
  picks the posse one while the player is in a posse they don't lead alone.

## The other resources

The same pass over every other resource's screens (the screens binding a datastore container
the resource's code names) found their focus handled by event kind and datastore rather than by
hash: native-rewards, native-roles, native-locker and native-satchel read `ITEM_FOCUSED` /
`ITEM_UNFOCUSED` and `TAB_PAGE_*` on their own channel; native-lobby names its
`NET_UGC_LOBBY_UI_EVENT_FOCUS_*` hashes. Each resource's UI focus reaches its owner:

| Resource | UI focus event | Passed on as |
| --- | --- | --- |
| native-abilities | `ITEM_FOCUSED` on `abilities` | `focus` |
| native-crafting | `ITEM_FOCUSED` on `CRAFTING_MENU` | `focus` |
| native-emotes | `ITEM_FOCUSED` `EMOTES_MENU_SLOT` | `focus` |
| native-fasttravel | `ITEM_FOCUSED` on the location rows | `focus` |
| native-quickselect | `ITEM_FOCUSED` on the wheels and slots | `wheel` / `slot` |
| native-map | `ITEM_FOCUSED` / `ITEM_UNFOCUSED` `BLIP` | `hover` |
| native-map | `ITEM_FOCUSED` / `ITEM_UNFOCUSED` `ZONE`, `TOWN`, `DISTRICT` | `zone` (zone, town and district under the cursor) |
| native-stats | `ITEM_FOCUSED` `PAUSE_UI_COMPLETION_PROGRESS_ITEM_FOCUS` | `native-stats:completionFocus` (row index, row) |
| native-shop, native-business | `ITEM_FOCUSED` on the shop menu's channel | `onFocus` and `focus` (shop), `onFocus` (trader menu) |
| native-lobby | `NET_UGC_LOBBY_UI_EVENT_FOCUS_*` | `focus` |
| native-locker, native-satchel, native-rewards, native-roles | `ITEM_FOCUSED` on their channel | `focus` |

native-catalog, native-ledger and native-bounties move their focus in script (no UI focus event)
and raise it themselves. Hashes their screens send that no code names, all prompts rather than
focus events:

| Resource | Screen | Hash | Channel |
| --- | --- | --- | --- |
| native-rewards | rewards/rewards_vip | `SR_UI_EVENT_BUY_VIP_PASS_BACK` (Back prompt) | `UI_EVENT_CHANNEL_REWARDS` |
| native-rewards | rewards/rewards_details | `SR_UI_EVENT_TAB_FILTER_PROGRESS` (tab filter; read as `TAB_PAGE_*`) | `UI_EVENT_CHANNEL_REWARDS` |
| native-roles | role_progression/role_progression_details | `RP_UI_EVENT_TAB_FILTER_ROLE_SUBGROUP` (tab filter; read as `TAB_PAGE_*`) | `UI_EVENT_CHANNEL_ROLE_PROGRESSION` |
| native-locker | weapon_locker/weapon_locker_main | `WEAPON_LOCKER_UI_EVENT_WEAPONS_FILTER` (tab filter; read as `TAB_PAGE_*`) | `WEAPON_LOCKER_MENU` |
| native-satchel | satchel/satchel_menu_root | `CATEGORY_CHANGED` (tab filter; read as `TAB_PAGE_*`) | `SATCHEL_MENU` |
| native-stats | pause/indices/root_index | `PAUSE_UI_PHOTO_MODE`, `PAUSE_MENU_HUB_ROOT_SCRIPT_EVENT` | `PAUSE_MENU` |

## In-game checks

- `/playermenu`, move down the root rows: each prints `Focused main <item>` (invites, telegrams,
  pinned, log, dailyChallenges, posse, campAndProperties, stables, jobs, options, quitRow), none
  `Focused nil nil`.
- Root > Quit to Free Roam: the confirm alert shows (`Selected main quitPrompt`); Yes prints
  `Selected main quit`.
- `/playermenu poker`: Invites and Log print `Focused minigame invites` / `Focused minigame log`;
  Rules prints `Focused minigame rules` (no page opens: expected).
- `/playermenu camp`: moving between Small and Large Camp changes the description and the daily
  fee before selecting.
- Root > Camp & Properties: Camp prints `Focused camp open`; Stables > Vehicles: its rows print
  `Focused vehicles vehicles` / `access` / `dismount`.
- Players > a player > Report: each reason prints `Focused playerOptions report...`.
- Map: with a `NativeMap.AddEventHandler("zone", print)` handler, moving the cursor from the
  Heartlands into Valentine prints a table with `townName = "VALENTINE"` and `districtName =
  "HEARTLANDS"`; moving off the land prints one with no fields.
- Stats Total Completion page: with an `AddEventHandler("native-stats:completionFocus", print)`
  handler, moving down the rows prints each row's index and table.
