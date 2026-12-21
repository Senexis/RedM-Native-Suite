# UI fields: coverage plan

A plan to raise how many of the game's `ScriptDatastoreRoot` UI fields the resources write, measured
by the tests. Data from 2026-12-01: `tests/run.lua --ui-paths` over the whole suite (186 test
files) and `tools/ui_fields.py` over the exported UI files. Game script evidence is from
codex-rdr2 `script_search` (build 1491, `script_rel` and `script_mp_rel`); screen reachability from
`ui_info`. Nothing here was checked in game.

## 1. Current numbers

| Scope | Fields | Covered | Uncovered | Covered % |
| --- | --- | --- | --- | --- |
| Under `ScriptDatastoreRoot` ([script-root.md](script-root.md)) | 3814 | 2942 | 872 | 77.1% |
| All roots ([README.md](README.md)), for reference | 7492 | 3242 | 4250 | 43.3% |

- After work packages 1 to 8 (section 3), which finish group A, 10 (B5 to B7), 12 (B8) and the three parts of 14 (B2: root, camp,
  stables index, options, jobs; Quick Join, emotes, walk styles, gun spinning, players, player options; posse, mission menus, stable lists); the rest of this section (per container table, triage) is as measured before them, with their rows marked done.
- 66 containers under the root have uncovered fields.
- [other-roots.md](other-roots.md) (engine roots) and [relative.md](relative.md) (code-bound
  contexts no path anchors) stay out of this plan's numbers.
- This refresh fixed two measuring bugs, so numbers differ from the last trees:
  - `tests/run.lua` had no `--ui-paths` flag after the move to luaunit; it now passes the paths
    file to every test process (`support.coverage.SetPathsFile`).
  - `tools/ui_fields.py` applied a `BehaviorSet` context twice, which made phantom
    `X.X` fields (`Tithing.CampFunds.CampFunds`, `gesturewheel.slot0.slot0`, ...): 63 fields
    fewer in all, 27 under the root.

### Per container

Owner = the resource whose code writes the container (none = no resource does). Triage codes are
explained in section 2.

| Container | Owner | Fields | Uncovered | Triage | Main screens |
| --- | --- | --- | --- | --- | --- |
| `CharacterCreationRoot` | none | 447 | 447 | out of scope (B1: the owner's own character creator repo) | `sidemenus/player_menu/mp/character_creator_appearance_teeth`, `sidemenus/player_menu/mp/character_creator_appearance_face` |
| `Journal` | native-translate, native-documents | 305 | 0 (was 287) | A0 13 done (WP 2), B8 274 done (WP 12) | `journal/content_pages`, `journal/content_gangtaketotal` |
| `Ledger` | native-ledger | 592 | 42 (was 128) | A0 84 done (WP 3), A1 2 done (WP 8), D10 42 | `ledger/ledger_root`, `ledger/ledger_pages_template` |
| `ScoreTimer` | none | 98 | 98 | D1 98 | `0xED148226`, `w:0xE711AAF5` |
| `stable_data` | native-playermenu | 90 | 4 (was 90) | B2 86 done (WP 14), C17 4 (old horses page, base archive only) | `w:sidemenu/pm/dynamic_horse_stats_block`, `sidemenus/player_menu/mp/stable_horses` |
| `GenericShop` | native-shop | 246 | 43 (was 72) | A2 29 done (WP 5), D11 30, D12 13 | `w:sidemenu/shops/generic/shop_short_item_horse_stats`, `sidemenus/shops/generic/menu_list` |
| `PostMatchAndLeaderboard` | native-leaderboard | 97 | 53 (was 55) | D13: 2 done (`results.timer`, unverified), 53 to C7 (A0 5 moved by WP 4) | `leaderboard_and_post_match/post_match_content`, `leaderboard_and_post_match/leaderboard_post_match_host` |
| `job_list_data` | native-playermenu | 42 | 0 (was 42) | B2 42, done (WP 14) | `sidemenus/player_menu/mp/jobs`, `sidemenus/player_menu/mp/jobs_elimination` |
| `Translate` | native-translate | 98 | 0 (was 41) | A0 41, done (WP 2) | `translate/translate_generic`, `translate/translate_catalogue` |
| `options_data` | native-playermenu | 37 | 0 (was 37) | B2 37, done (WP 14) | `sidemenus/player_menu/mp/mp_options` |
| `player_menu_data` | native-playermenu | 33 | 0 (was 33) | B2 done (WP 14; the SP log's starting tab with the `log` page) | `sidemenus/player_menu/mp/root_options`, `sidemenus/player_menu/mp/camp_stats` |
| `posse_settings_data` | native-playermenu | 27 | 12 (was 27) | B2 15 done (WP 14), C17 12 (responsibilities, base archive only) | `sidemenus/player_menu/mp/posse_settings`, `sidemenus/player_menu/mp/posse_member_responsibilities` |
| `Newspaper` | native-translate, native-documents | 50 | 0 (was 26) | A0 20 done (WP 2), B8 6 done (WP 12) | `translate/translate_newspaper`, `0x4B57C80F` |
| `ShelfItemInspection` | native-shelf | 24 | 0 (was 24) | B3 24, done (WP 11) | `shops/shop_browsing_detailed` |
| `gfh_missions_data` | native-playermenu | 22 | 4 (was 22) | B2 18 done (WP 14, Free Roam Missions), C18 4 (mission details, no state) | `0x9128213C`, `0x9720CF4` |
| `moonshine_property_data` | native-playermenu | 22 | 0 (was 22) | B2 22, done (WP 14) | `sidemenus/player_menu/mp/moonshine_properties` |
| `posse_create_data` | native-playermenu | 21 | 0 (was 21) | B2 21, done (WP 14) | `sidemenus/player_menu/mp/posse_create` |
| `lobby_purchases_data` | native-lobby | 31 | 0 (was 20) | A3 20, done (WP 6) | `sidemenus/player_menu/mp/lobby/lobby_purchases` |
| `FiveFingerFillet` | none | 18 | 18 | D21 18 | `0xBD1CBAE2` |
| `InfoBox` | native-shop | 26 | 0 (was 18) | A0 18, done (WP 5) | `sidemenus/shops/generic/horse_stats_info_card` |
| `player_options_data` | native-playermenu | 17 | 0 (was 17) | B2 17, done (WP 14) | `sidemenus/player_menu/mp/player_options`, `sidemenus/player_menu/mp/player_report_cheating` |
| `wanted` | native-wanted | 46 | 15 (was 17) | A0 2 done (WP 4), C1 15 | `hud/hud` |
| `cloud_drop_mission_data` | native-playermenu | 13 | 0 (was 13) | B2 done (WP 14; the telegram playlists page `telegrams` covers the last 3) | `0x34A8118A`, `0x8E20D9EB` |
| `minigame_data` | native-playermenu | 13 | 0 (was 13) | B2 13, done (WP 14, poker pages) | `sidemenus/player_menu/mp/root_minigame_options`, `sidemenus/player_menu/mp/minigame_landing` |
| `posse_options_data` | native-playermenu | 12 | 0 (was 12) | B2 12, done (WP 14) | `sidemenus/player_menu/mp/posse_options` |
| `weapon_locker` | native-locker | 26 | 12 | D15 12 (10 to C6) | `w:sidemenu/weapon_locker/weapon_stats`, `sidemenus/weapon_locker/weapon_locker_main` |
| `progress` | native-stats | 11 | 0 (was 11) | B6 11 done (WP 10) | `pause_completion_detail` |
| `PlayerWardrobeRoot` | none | 10 | 10 | C16 10 (was B4) | `sidemenus/player_menu/wardrobe/player_wardrobe_menu_wrapper`, `sidemenus/player_menu/wardrobe/player_wardrobe_item_style_menu` |
| `hub_coupons_data` | native-hub | 9 | 0 (was 9) | D2 9 done (unverified) | `coupons/coupons_details` |
| `WantedPosterDeadOrAlive` | native-documents | 9 | 0 (was 9) | D3 9 done (unverified) | `0xAB51A0F8`, `0xE0318133` |
| `invite_data` | native-lobby, native-playermenu | 14 | 1 (was 8) | D14 6 done, `isLastFocusedInviteFromPlayer` done (the `log` page, WP 14), D9 1, C (engine-owned; in game 2026-12-04) | `sidemenus/player_menu/log_common/log_notification_game_invite`, `sidemenus/player_menu/mp/invites` |
| `WantedPosterChainGang` | native-documents | 8 | 0 (was 8) | D3 8 done | `wantedposters/wantedchaingang` |
| `WantedPosterRTL` | native-documents | 8 | 0 (was 8) | D3 8 done (unverified) | `wantedposters/poster_marstonblueprints`, `wantedposters/wantedridethelightning` |
| `hub_root` | native-hub | 7 | 0 (was 7) | D2 7 done (unverified) | `hub/hub_details` |
| `lobby_game_options` | native-lobby | 21 | 0 (was 7) | A0 7, done (WP 1) | `sidemenus/player_menu/mp/lobby/lobby_game_options` |
| `lobby_player_data` | native-lobby | 18 | 1 (was 7) | A3 6 done (WP 6), D9 1, C (engine-owned; in game 2026-12-04) | `sidemenus/player_menu/mp/lobby/lobby_invite_players`, `sidemenus/player_menu/mp/lobby/lobby_players_teams` |
| `players_pages` | native-playermenu | 7 | 0 (was 7) | B2 7, done (WP 14) | `input3/sidemenus/player_menu/mp/invite_players`, `input3/sidemenus/player_menu/mp/players_pages` |
| `camp_data` | native-playermenu | 6 | 0 (was 6) | B2 6, done (WP 14) | `sidemenus/player_menu/mp/camp` |
| `DynamicCatalogItems` | native-catalog | 62 | 1 (was 6) | A5 4 done (WP 7), C3 1, B9 1 done (a measuring gap) | `shops/generic_browsing_detailed`, `shops/weapon_browsing` |
| `emote_types_data` | native-playermenu | 6 | 0 (was 6) | B2 6, done (WP 14) | `sidemenus/player_menu/mp/emote_selector_specific_emotes`, `sidemenus/player_menu/mp/mp_options` |
| `WantedPosterGeneral` | native-documents | 6 | 0 (was 6) | D3 6 done (unverified) | `0xF9AF4A6E` |
| `posse_earnings_data` | none | 6 | 6 | C17 6 (base archive only, no flow) | `sidemenus/player_menu/mp/posse_member_earnings` |
| `camp_location_data` | native-playermenu | 5 | 0 (was 5) | B2 5, done (WP 14) | `sidemenus/player_menu/mp/camp_location` |
| `camp_size_data` | native-playermenu | 5 | 0 (was 5) | B2 5, done (WP 14) | `sidemenus/player_menu/mp/camp_size` |
| `MPLobbiesTransition` | native-hud | 7 | 0 (was 5) | D16 5, built (in game 2026-12-04, background included) | `lobby/transitions/game_mode_transition` |
| `posse_general_data` | native-playermenu | 5 | 0 (was 5) | B2 5, done (WP 14) | `sidemenus/player_menu/mp/player_options`, `sidemenus/player_menu/mp/posse_join_list` |
| `posse_select_data` | native-playermenu | 5 | 0 (was 5) | B2 5, done (WP 14) | `sidemenus/player_menu/mp/posse_join_list`, `sidemenus/player_menu/mp/posse_join_list_empty` |
| `ScoreboardHeader` | none | 5 | 5 | D1 5 | `0xED148226`, `w:hud/mp/generic/scoreboard/scoreboard` |
| `Store` | none | 5 | 5 | D7 5 | `sidemenus/shops/cat/catalog_main`, `sidemenus/shops/cat/pseudo_index` |
| `player_data` | native-playermenu | 4 | 2 (was 4) | B2 2 done (WP 14, the players list), C17 1 (`0x104566D5`, base archive only), D9 1 C (`.Size`, engine-owned) | `0x104566D5`, `input3/sidemenus/player_menu/mp/players_pages` |
| `player_menu_stables` | native-playermenu | 4 | 0 (was 4) | B2 4, done (WP 14) | `sidemenus/player_menu/mp/stables` |
| `Satchel` | native-satchel | 47 | 0 (was 4) | A6 2 done (WP 8), D17 2 done (in game 2026-12-04) | `satchel/satchel_main`, `satchel/satchel_menu_folder` |
| `AnimalSightingMissions` | native-playermenu | 3 | 0 (was 3) | B2 3, done (WP 14) | `sidemenus/player_menu/mp/animal_sighting_missions` |
| `BountyHunterReplayMenu` | native-playermenu | 3 | 0 (was 3) | B2 3, done (WP 14) | `sidemenus/player_menu/mp/legendary_bounty_replay` |
| `centralInfoDatastore` | native-hud | 340 | 3 | C2 3 | `w:hud/mp/generic/top_right_score_stack` |
| `playerSkillsInfoboxDatastore` | native-stats | 20 | 2 (was 3) | A8 1 done (WP 8), D20 2 | `pause_player_mp_detail`, `pause_stats_detail` |
| `posse_player_data` | native-playermenu | 3 | 1 (was 3) | B2 2 done (WP 14; member positions with `NativePlayerMenu.Show`), C18 1 (`manage_hierarchy`, no link) | `sidemenus/player_menu/mp/view_current_posse`, `sidemenus/player_menu/mp/posse_member_positions` |
| `TraderMenu` | native-business | 31 | 0 (was 3) | A7 3, done (WP 8) | `sidemenus/trader/sidemenu_trader` |
| `BenchmarkDataStore` | native-stats | 2 | 0 (was 2) | B7 2 done (WP 10) | `benchmark` |
| `BountyCash` | native-wanted | 2 | 0 (was 2) | D6 2 done (bounty line) | `hud/hud` |
| `Collectibles` | none | 2 | 2 | D7 2 | `sidemenus/shops/collectibles/root_index`, `sidemenus/shops/collectibles/collectibles_main` |
| `gun_spinning_types_data` | native-playermenu | 2 | 0 (was 2) | B2 2, done (WP 14) | `0xD3690E27` |
| `lobby_main_menu_data` | native-lobby | 37 | 0 (was 2) | A0 2, done (WP 1) | `sidemenus/player_menu/mp/lobby/lobby_main` |
| `match_data` | native-playermenu | 2 | 0 (was 2) | B2 2, done (WP 14) | `sidemenus/player_menu/mp/root_options`, `sidemenus/player_menu/mp/matchmaking` |
| `pause_menu_root` | native-stats | 2 | 0 (was 2) | D5 2 done (pause flags) | `pause/indices/root_index` |
| `posse_member_positions_data` | native-playermenu | 2 | 0 (was 2) | D4 2, done (WP 14: `posse.promoteEnabled` / `demoteEnabled`, reached with `NativePlayerMenu.Show("positions")`) | `sidemenus/player_menu/mp/posse_member_positions` |
| `Tithing` | native-tithing | 7 | 0 (was 2) | D18 2 done (`*Sign` keys) | `hud/hud` |
| `AllowedToSave` | native-stats | 1 | 0 (was 1) | B5 1 done (WP 10) | `pause_gamesaves_index` |
| `AmmoSelector` | none | 1 | 1 | D4 1 | `sidemenus/player_menu/mp/lobby/lobby_purchases` |
| `bAllowChecklistToggle` | native-stats | 1 | 0 (was 1) | B5 1 done (WP 10) | `pause_progress_story_chapters` |
| `bAllowedtoAbandon` | native-stats | 1 | 0 (was 1) | B5 1 done (WP 10) | `sidemenus/player_menu/log_common/log_mission_details` |
| `bAllowedToReplay` | native-stats | 1 | 0 (was 1) | B5 1 done (WP 10) | `sidemenus/player_menu/log_common/log_mission_details` |
| `bDisplayMissionChallengeChecklist` | native-stats | 1 | 0 (was 1) | B5 1 done (WP 10) | `pause_progress_mp_coop`, `pause_progress_story_chapters` |
| `bEnablePauseMenuPhotoMode` | native-stats | 1 | 0 (was 1) | B5 1 done (WP 10) | `pause/indices/root_index` |
| `bounty_data` | none | 1 | 1 | C18 1 (`0x18F1355F`, no flow) | `0x18F1355F` |
| `bPauseMenuAllowedToReplay` | native-stats | 1 | 0 (was 1) | B5 1 done (WP 10) | `pause_progress_story_chapters` |
| `bPauseMenuPhotoModeVisible` | native-stats | 1 | 0 (was 1) | B5 1 done (WP 10) | `pause/indices/root_index` |
| `CraftingDatastore` | native-crafting | 44 | 1 | D9 1, C (engine-owned, bound; in game 2026-12-04) | `sidemenus/crafting/sidemenu_crafting` |
| `FastTravel` | native-fasttravel | 7 | 1 | C4 1 (was A9) | `fast_travel/fast_travel_sp_root` |
| `FocusedIndex` | none | 1 | 1 | out of scope (B1: the owner's own character creator repo) | `sidemenus/player_menu/mp/character_creator_appearance_facialhair`, `sidemenus/player_menu/mp/character_creator_appearance_main` |
| `gun_spinning_enabled` | native-playermenu | 1 | 0 (was 1) | B2 1, done (WP 14) | `sidemenus/player_menu/mp/mp_options` |
| `horseName` | native-stats | 1 | 0 (was 1) | A0 1, done (WP 1) | `pause_player_mp_index` |
| `Ingredients` | none | 1 | 1 | D8 1 | `w:0x88C5F344` |
| `MinigamesDataStore` | native-minigames | 28 | 0 (was 1) | A10 1, done (WP 4) | `minigames_hud/minigames_root` |
| `nominate_mission_data` | native-lobby | 5 | 1 | D9 1, C (engine-owned; in game 2026-12-04) | `0x7E42651D` |
| `notification_data` | none | 1 | 1 | C17 1 (base archive only, no flow) | `sidemenus/player_menu/notifications` |
| `options_spawn_location_data` | none | 1 | 1 | C17 1 (base archive only, no flow) | `sidemenus/player_menu/mp/spawn_location` |
| `player_walk_types_data` | native-playermenu | 1 | 0 (was 1) | B2 1, done (WP 14) | `sidemenus/player_menu/mp/walk_style_selector` |
| `playerName` | native-stats | 1 | 0 (was 1) | A0 1, done (WP 1) | `pause_player_mp_index` |
| `posse_stats_data` | none | 1 | 1 | C17 1 (base archive only; its state draws nothing) | `sidemenus/player_menu/mp/posse_stats` |
| `posse_versus_data` | native-playermenu | 1 | 0 (was 1) | B2 1, done (WP 14) | `sidemenus/player_menu/mp/posse_versus` |
| `post_office_data` | native-playermenu | 1 | 0 (was 1) | D4 1, done (`postOffice` page, rows as `pm_dynamic_large_image_and_stacked_text_with_hold`) | `sidemenus/player_menu/post_office` |
| `ScoreboardList[]` | none | 1 | 1 | D1 1 | `0xED148226`, `w:hud/mp/generic/scoreboard/scoreboard` |
| `sessionInfo` | native-stats | 3 | 1 | C5 1 (was A8) | `pause_player_sp_index`, `pause_stats_index` |
| `walk_options_enabled` | native-playermenu | 1 | 0 (was 1) | B2 1, done (WP 14) | `sidemenus/player_menu/mp/mp_options` |

## 2. Triage

| Group | Meaning | Fields |
| --- | --- | --- |
| A | Owner exists and its game counterpart writes the field: add it to the owner's API, or (A0) the owner writes it already and only the tests or the mock miss it | 257, all done (A0: 176, of which 169 done in WP 1 to 3; WP 5 and 6 did 73 more and moved 5 to D; WP 4, 7 and 8 did 15 and moved 5 to D, 3 to C and 1 to B) |
| B | Container has no owner; game scripts write it: needs a new resource or feature | 1188 (B4's 10 moved to C16) |
| D | No game script writes it (or only a debug screen binds it), but a screen or placed widget binds it: may still work; verify in game first | 368 |
| C | Out of scope with hard evidence: superseded, engine-owned, unshowable, or no effect in game | 162 |

How the evidence was taken: `script_search kind=string` with one anchored regex per container
group (`^(fieldA|fieldB|...)$`, case-sensitive with `(?-i)`) over both script sets; a name the game
writes shows up as the string argument of a `DATABINDING_*` native. `kind=hash` was tried for the
containers with no string hit (no hits either). Screens: `ui_info find_in=scene` for the flows that
load them, `find_in=widget` for who places a widget.

### A: add to an existing resource (257, done)

| Id | Owner | Fields | What | Evidence |
| --- | --- | --- | --- | --- |
| A0 | native-translate | 74 | `Translate.Generic.textField0..23Strike`, `Translate.Catalogue.textField0..24`, `Journal.textField3..15`, `Newspaper.ArticleBody1..10`, `ArticleSubHeading1..4` | Layouts in `overlay.lua` already have these rows (generic 24 with strikes, catalog 25, journal 16, newspaper 4 + 10); tests fill only a few. Done (WP 2) |
| A0 | native-ledger | 84 | `CrossedOutTexture`, `Price.CrossedOutTexture`, `Price.Visible`, `FullPage.Texture` on all four page sides | Keys `crossOut`, `priceCrossOut`, `priceVisible`, `restockDivider` exist in `pages.lua`; `tests/native-ledger/book_test.lua` never sets them. Done (WP 3) |
| A0 | native-lobby | 9 | `lobby_game_options.*.dynamic_list_item_option_stepper_items`, `lobby_main_menu_data.{roles,teams}.…` | `render.lua` writes them with `_DATABINDING_ADD_HASH_ARRAY` through `Citizen.InvokeNative`; the mock doesn't record that native's path. Done (WP 1): the mock holds hash and string arrays and records their paths |
| A0 | native-leaderboard | 5 | `PostMatchAndLeaderboard.info_value_01..05` | Moved to D13 (WP 4): `render.lua` writes the rewards to `info_value_06..08` (`leaderboard_content`), and the game writes only those three (`script_search` finds no other `info_value_0*` string); `01..05` sit on `post_match_content` with the `info_label_*` lines no script fills |
| A0 | native-wanted | 2 | `first/secondMessage.showWarningAnimation` | `display.lua` writes it on `Message:Flash()`; the test flashed only message 3. Done (WP 4) |
| A0 | native-stats | 2 | root `playerName`, `horseName` | `render.lua` writes them with `DatabindingAddDataStringFromPath("", ...)`; the mock records them at the root, but native-stats' test replaced that native with a fake of its own. Done (WP 1): the test reads them from the mock |
| A1 | native-ledger | 2 | `Ledger.CampMoneyDonated`, `CampMoneyLevel` (HUD) | All `camp_*` SP scripts write them. Done (WP 8) |
| A2 | native-shop | 52 | `GenericShop.Scene.Business.*` (delivery, goods, wagon size and capacity, a full price block), `Scene.price_details.rank/rankLocked/rankTexture`, `ItemListEntries[].rankTexture`, `Scene.Enabled`, `Scene.ItemPrice`, `ItemPaletteList[]`, `horseRpgStats.*.unlockedMaxAsState/normalizedValue`, `InfoBox.HorseSpeed*/HorseAcc*` (18, the horse stat card) | `Business` container in every MP `shop_*` script; `WagonSize`/`WagonCapacity`/`TotalGoods` in `shop_camp_butchertable`; `rankTexture`, `rankLocked`, `price_details`, `ItemPrice`, `Enabled` in `shop_gunsmith`; `HorseSpeedValue` etc. in every SP shop; `horseRpgStats`, `unlockedMaxAsState` in `net_main_offline`. Done (WP 5) but 5 fields: the horse card's 18 were A0 (`NativeShop.ShowCard` writes them; no test showed a horse card), `horseRpgStats` (4) moved to D11 and `ItemPrice` to D12, as only widgets no screen places bind them |
| A3 | native-lobby | 26 | `lobby_purchases_data.item_effect.*` (20), `lobby_player_data` dpad prompt (3), `player_list_info_text`, `show_stable_text/visible` | `net_mc_vs_mission_intro` writes `player_list_info_text`, `item_effect`; the dpad fields are the game's dynamic list helper (`dynamic_list_item_prompt_dpad_left_right_*`, all `fme_*` scripts). Done (WP 6) |
| A5 | native-catalog | 6 | `CatalogItemInspection.CompareLabel`, `mailCurrent`, `rank`, `rankLocked`, `rankTexture`; `DynamicCatalogItemsArray[]` | `CompareLabel` in every SP `shop_*`; `mailCurrent` in MP `shop_general`; `DynamicCatalogItemsArray` list in `shop_general` |
| A6 | native-satchel | 2 | `Satchel.PromptSendLabel`, `Selected.Value` | `satchel_ui_event_handler` writes `PromptSendLabel` and `Selected`. Done (WP 8) |
| A7 | native-business | 3 | `TraderMenu.Info.Price.rank/rankLocked/rankTexture` | Same rank trio as A2 (`shop_*`). Done (WP 8) |
| A8 | native-stats | 2 | `playerSkillsInfoboxDatastore.bonding.bondingRankTexture`, `sessionInfo.isArthur` | `short_update` writes `bondingRankTexture`; `pause_menu` writes `isArthur`. `bondingRankTexture` done (WP 8), then moved to C15 (no effect in game); `isArthur` moved to C5 |
| A9 | native-fasttravel | 1 | `FastTravel.subFooter` | `stage_coach`, `property_use_core`. Moved to C4 |
| A10 | native-minigames | 1 | `centralScoretimer.score.rightScoreTextColor` | `fm_*_controller`, `fme_*`; `table.lua` has a `rightScoreTextColor` key and its path is right; only a test was missing. Done (WP 4) |

### B: new resource or feature (1188)

| Id | Fields | Containers | Game writer | Notes |
| --- | --- | --- | --- | --- |
| B1 | 448 | `CharacterCreationRoot`, `FocusedIndex` | `net_char_creator` | The MP character creator: every appearance page. Out of scope: the owner keeps it in their own character creator repo, so it is not open work here |
| B2 | 414 | 31 player menu containers: `stable_data` 90, `job_list_data` 42, `options_data` 37, `player_menu_data` 33, `posse_*` (8 containers), `camp_*` (3), `gfh_missions_data`, `moonshine_property_data`, `cloud_drop_mission_data`, `minigame_data`, `players_pages`, `emote_types_data`, `player_data`, `player_menu_stables`, `gun_spinning_*`, `match_data`, `bounty_data`, walk options, `AnimalSightingMissions`, `BountyHunterReplayMenu` | `net_main_offline` / `net_main_tlg_offline` (most), `player_menu` (MP), `shop_harriet`, `net_gun_for_hire_offline`, `short_update` | The MP player menu (`sidemenus/player_menu/mp/*`). Split per page. L |
| B8 | 280 | `Journal.RtPagesTop/Bottom.Image0..19.*` and `GangTakeTotal0..16` (274), `Newspaper.DynamicArticle_01/02`, `FishingArticle` (6) | `doc_player_journal`, `doc_newspaper` | The document pages themselves (journal spreads, newspaper editions), not the translation overlay. M. Done (WP 12): `native-documents`; every field checked in game 2026-12-04 |
| B3 | 24 | `ShelfItemInspection` | Every `shop_*` script (SP and MP) | Store shelf browsing ([spec/shelf.md](../../spec/shelf.md)). Done (WP 11): the probe (2026-12-04) found the game's shelves react once a script answers `EVENT_ITEM_PROMPT_INFO_REQUEST`; `native-shelf` answers for the goods a resource adds (price, prompts, dimming, gold), sets the store mode (buy, steal) and writes the examine card's ammo line and `price_details` footer on examine; `/shelf` in example-shelf. The card's name, description and effects stay the game's. M |
| B6 | 11 | `progress` (`pause_completion_detail`) | `pause_menu` (SP) writes `completionPercent`, `checklist`, `itemList`, `descriptionVisible` | The SP pause menu's completion page; next to [spec/progress.md](../../spec/progress.md) (MP progress). S-M. Done (WP 10): native-stats `SetCompletion`, `OpenCompletion` |
| B4 | 10 | `PlayerWardrobeRoot` | `init_all_sp`, `main`, `pause_menu_replay_launcher` (container only) | The old story wardrobe. Moved to C16: its UI and its script aren't in the game the scripts run in (2026-12-04) |
| B5 | 8 | `AllowedToSave`, `bAllowChecklistToggle`, `bAllowedtoAbandon`, `bAllowedToReplay`, `bDisplayMissionChallengeChecklist`, `bEnablePauseMenuPhotoMode`, `bPauseMenuAllowedToReplay`, `bPauseMenuPhotoModeVisible` | `pause_menu` (SP and MP) `func_0`, `player_menu`, every SP mission (`bAllowedtoAbandon`) | Root booleans that gate pause menu items. `pause_menu` writes them; [unbuilt-ui.md](../unbuilt-ui.md) said no script does, now corrected. S. Done (WP 10): native-stats `SetPauseFlags` |
| B7 | 2 | `BenchmarkDataStore` | `benchmark` | Benchmark overlay; flow `benchmark_flow`. S. Done (WP 10): native-stats `ShowBenchmark` |
| B9 | 1 | `DynamicCatalogItems.DynamicCatalogItemsArray[]` | `shop_general` (MP), `shop_handheld` | Done: not a separate screen. `catalog/root`, `root_mp` and `root_handheld` are the book's own roots (flows `catalog_scenehost_flow`, `_mp`, `handheld_scenehost_flow` under `catalog_preloader_flow`), drawn onto the book model through their `catalogue01x_ct` render target; their page grid lists this array, and native-catalog's `sheets.lua` already fills it with `_DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_PATH_STRING_ALIAS`. The test mock never recorded that path insert; it does now (`tests/mocks/databinding.lua`, forwarded from `tests/mocks/catalog.lua`). Only `catalog/root` (story `DEFAULT_CATALOG`, model `s_sp_catalogue01x`) is never opened: a counter book needs `DEFAULT_MP_CATALOG` ([catalog.md](../catalog.md#flows-and-assets)). Was in A5. |

### D: candidates, verify in game (368)

No game script writes these, but a screen or a placed widget binds them. Each row is one in-game
check: open the screen, set the fields, look for the effect.

| Id | Fields | Fields (sample) | Screen and how to reach it | Set | Expected if it works |
| --- | --- | --- | --- | --- | --- |
| D1 | 104 | `ScoreTimer.*` (98), `ScoreboardHeader.*`, `ScoreboardList[]` | `screens/0xED148226` (`centred_scoreboard`, places widget `scoretimer`); no flow names it, so launch the scene by hash | `ScoreTimer.CountDownTimer.isVisible`, a center pickup's `Visible`/`Color`, a header text | A centered scoreboard and timer; likely the older form of `centralInfoDatastore`'s score timer, so a hit may still be dropped as superseded |
| D13 | 55 | `PostMatchAndLeaderboard.key_player_*_1..4`, `info_label_01..05`, `info_value_01..05`, `top/middle/bottom_panel_visible`, `faceTXD/TXN`, `winners_name/title`, `gameStartTimer*`, `Voting.*`, `PosseList[]`, `Mini.divider` | `leaderboard_and_post_match/post_match_content`, `winners_content`, `vote_reason_screen`, `leaderboard_post_match_host` inside native-leaderboard's flow | Panel visibility, a key player name and headshot, `winners_name` | Post-match panels with key players and winner banner |
| D10 | 42 | `Ledger.*.Hovered` (40), `LedgerEntityIndex`, `LedgerLayoutRoot` | native-ledger book | `Hovered = true` on an upgrade price | In game 2026-12-01: `Hovered` on 21 rows, no visible change. Done: `Hovered` is the UI's output (two way from `Hoverable`), not a style; native-ledger writes `LedgerEntityIndex` (the book) and `Hovered = false` once, reads `Hovered` and points at the hovered price, as the catalog does. `LedgerLayoutRoot` keeps the UI's default (C). In game 2026-12-04: keyboard focus and the mouse both point at the hovered price, across page turns, with no errors; whether the camps use the mouse needs the scripts |
| D3 | 31 | `WantedPoster{DeadOrAlive,ChainGang,RTL,General}.Header*/Headline*/Footer*/SuspectTextureName` | `wantedposters/*`, `screens/0xE0318133` (`MV_WantedForCapture`), `0xF9AF4A6E`, `0xAB51A0F8`; no flow; likely a render target scene for poster props | Headline text and suspect texture | Poster text on the scene (render it on a prop's render target as native-bounties does) |
| D11 | 30 | `GenericShop.Scene.horseRpgStats.*.overpowered/overpoweredState/overpowerAboutToExpire/isMeterDepleted/itemPreview.*/status.state`, `health/stamina.normalizedValue/unlockedMaxAsState` (from A2) | Widget `shop_short_item_horse_stats`, which no screen places by name; [details.md](../../site/shop/menus/details.md#horse-icons) found the horse scenes' cores show the last horse ridden whatever script writes | `health.overpowered = true`, `itemPreview.active` | Gold (fortified) bar, preview segment |
| D21 | 18 | `FiveFingerFillet.Icon1..6.IconName/IconVisible/IconPulsing` | `screens/0xBD1CBAE2`; `fillet_sp` writes `Icon1..6` and their fields, but its `FiveFingerFillet` strings are asset names, so the container they sit under is unconfirmed | Icon name and visible on Icon1 | Done: in game 2026-12-03 the six icons draw on the `p_fivefingerfillet_rt` prop (name, visible; pulsing not judged from stills). native-minigames has `NativeMinigames.OpenFillet(entity)` with `GetIcon(1..6)` `name`/`visible`/`pulsing` keys, and `/filletprop` in example-minigames; in game 2026-12-04 `name`, `visible` and `pulsing` all work through the API. Only the icons draw (the card is transparent) and only from the front; `/filletprop` hangs the prop beside the camera |
| D2 | 16 | `hub_root.hubRewardsTile*` (7), `hub_coupons_data.*` (9) | `hub/hub_details` (`hub_menu_flow`), `coupons/coupons_details` (`coupons_menu_flow`) | Tile texture and rank text; coupon name and texture | Rewards tile and coupon card fill in; hub tiles also need Rockstar's `hubFeed` (engine). Built 2026-12-04: native-hub writes the 6 `hubRewardsTile*` keys (`hubRewardsTilePromptEnabled` too) from `NativeHub.GetTile()` and the 9 card fields from the focused coupon, plus the coupons tile list (`offer_tile_list`, first 6) and the coupons page's paged rows (`coupon_entry` with a hold prompt that sends `use`). Engine: the `hubFeed` tiles, balance tile and tooltip, and the rewards tile's lock (`progress.Rewards.isUnlocked`); see `docs/site/hub/pages/limits.md`. Check with `/hub` and `/hub coupons` (example-hub); the game's `hub` and `hub_offers` scripts may write the same fields, which native-hub writes again every second |
| D4 | 13 | `posse_earnings_data.*`, `posse_member_positions_data.*`, `notification_data.notification_collection[]`, `options_spawn_location_data.*`, `posse_stats_data.*`, `post_office_data.*`, `AmmoSelector.Visible` | The MP player menu pages of the same names | One item per list, `earnings_slider_*` | Post office done: native-playermenu `postOffice` (`Open({ page = "postOffice" })`, key `letters`; the list is made before launch and the rows are `pm_dynamic_large_image_and_stacked_text_with_hold`, as the plain template maps to `_new_input`, which no flow loads). In game 2026-12-04: a press and a 2 s hold both fire `select` and collect the letter. The DELIVERIES header is written as a label var string and written again once the label resolves. Member positions (`posse_member_positions_data`, 2) is hosted: `flow_mp_posse_options` has the state `posse_member_positions_index_mp` (link `to_posse_member_positions` from posse settings), and taking the link in game (2026-12-04) shows `pm_posse_member_positions`; no row of `posse_settings` names the link and no game script requests it, so native-playermenu takes it with `NativePlayerMenu.Show("positions")` (done, WP 14). Earnings, notifications, spawn location and posse stats are base archive only: C17. `AmmoSelector.Visible` belongs to the lobby purchases screen
| D12 | 13 | `GenericShop.Scene.ItemPrice` (from A2), `ItemPrice{Enabled,Text,RightText,Visible}`, `WeaponCopyId`, `ItemInfo*.{IconRemovePaddingVisible,TextureRemovePadding,TextureDictionaryRemovePadding}`, `CurrentTab`, `CurrentTabText`, `TabCount` | Widgets `shop_sell_item_footer`, `shop_footer_text_top_down`; tab bar on shop screens and the MP vehicle pages | Sell footer texts; `TabCount = 3` | Sell price footer; tighter footer icons; tab bar count and text |
| D15 | 12 | `weapon_locker.weapons_page.Weapon{Accuracy,FireRate,Power,Range,Reload}{Value,Diff}`, `WeaponCopyId`, `tabStartIndex` | native-locker, widget `weapon_stats` | Values 0..1 and diffs | In game 2026-12-01: the bars didn't change; the game draws the weapon's own stats. C (10 `Weapon*` fields); `WeaponCopyId` and `tabStartIndex` left |
| D14 | 7 | `invite_data.current_invite_details.*`, `isLastFocusedInviteFromPlayer` | `log_common/log_notification_game_invite`, `sp/log_root` (player menu log) | Title, description, texture | Invite detail card. Done: native-playermenu `invites` page (`Open({ page = "invites" })`, keys `invites` and `tabs`) writes the six `current_invite_details` fields of the focused invite. In game 2026-12-04: title, sender with the invite-sent icon, description and player count show; the picture (`IMG_LOCATION`, auto-sized, written by no game script) didn't show. `isLastFocusedInviteFromPlayer` is bound only by `sp/log_root`: the SP player menu's log (entry `sp`), whose fourth tab lists `invite_data.invite_collection`; in game 2026-12-04 `LAUNCH_UIAPP_WITH_ENTRY("player_menu", "sp")` shows the log with its Invites tab, so it is left for the SP log page (WP 14 remainder) |
| D7 | 7 | `Store.Title/Description/ShopMenu[]/Pseudo[]`, `Collectibles.*` | `sidemenus/shops/cat/*`, `sidemenus/shops/collectibles/*` (old hashed shop flows) | Title and one menu item | Old shop index menus; probably superseded by `GenericShop` (verify, then C) |
| D16 | 5 | `MPLobbiesTransition.Screen{Background,BackgroundTXD,BackgroundVisible,Description,Icon}` | `lobby/transitions/game_mode_transition` (`lobby_transitions_flow`), next to native-hud's transition fields | Background texture and description | Background image and text on the transition card. Built 2026-12-01: native-hud's `transition` part shows every `lobby_transitions_flow` screen (`gameMode`, `ready`, `countdown`, `lobbyCompletion`; keys `modeDescription`, `modeIcon`, `modeBackground`, `countdown`); check with `/huddemo transition gameMode`. In game 2026-12-04: the icon, name and description and the `ready`, `countdown` and `lobbyCompletion` screens show; the background works (2026-12-04): `modeBackground = { dict, texture }` draws full-screen behind the card and `ScreenBackgroundVisible` shows and hides it; a texture missing from a loaded dictionary still reports visible and draws nothing. It covers the card's texts (only the icon stays on top): `SCOREBOARD_BG_1A` is white, `pm_background`/`PAUSE_BACKGROUND` near-black, and the demo puts the latter on after the texts have shown. Done Needs scripts: the block's request hash and machine name, screen order and timing, the icon and background textures the scripts write |
| D9 | 4 | `CraftingDatastore.ingredients.Size`, `invite_data.invite_collection.Size`, `lobby_player_data.lobby_player_collection.Size`, `nominate_mission_data.nominate_mission_collection.Size` | crafting menu, lobby pages | Nothing: check whether the list reports its own size with N items | C (in game 2026-12-04): every `.Size` is the list's own row count, and empty texts, crafting's Recipe header and the invites Delete hint follow the rows; writing a `Size` child (invites, invite players, nominate, ingredients) changed nothing. `CraftingDatastore.ingredients` is bound: native-crafting marks and fills it, and its `Size` drives the Recipe header |
| D5 | 2 | `pause_menu_root.hub_new_star_visible`, `progress_new_star_visible` | `pause/indices/root_index` (pause menu) | Both true | Done: works in game (2026-12-01) once a script adds `pause_menu_root`: gold stars next to Benefits and Progress. native-stats `hubStar`, `progressStar` |
| D6 | 2 | `BountyCash.State`, `Text` | `hud/hud` | State 1, a text | Done: works in game (2026-12-01): red line top right under the cash; `State` 0 hides, 1 to 3 show alike. native-wanted `GetBounty()` |
| D17 | 2 | `Satchel.SelectedItems.Value/label` | `satchel/satchel_main` | Value and label | In game 2026-12-01: nothing in normal mode. The UI file: `SP_TOTAL_PRICE` (row 1 of `GRD_PRICE`, label `SelectedItems.label` then value `SelectedItems.Value`, `Visible` on `SelectedItems.Value`) sits in `PAN_ItemValue`, whose `Visible` is `Selected.Value` (native-satchel's `totalValue`). Retest with an item whose `totalValue` shows; no mode binding gates it. Done (in game 2026-12-04): `Satchel.SelectedItems` is created by no game script, and native-satchel only wrote `Selected`; once the container exists, `Value` (string) shows the row under `Selected.Value` ("75¢" over "25¢" for the Bread Chunk in `/satchel_example shop`). `label` is bound to `RawText`, so it is a string, not a hash (a hash drew nothing). native-satchel `selectionValue`/`selectionLabel` write both, cleared with the panel; the row shows only with `totalValue`, as its panel is `Selected.Value`-gated |
| D18 | 2 | `Tithing.{CampFunds,PlayerCash}.sign` | `hud/hud`, widget `money_value` | `sign = "-"` | Done: works in game (2026-12-01): replaces the `$` (`-1680.00`). native-tithing `campFundsSign`, `playerCashSign` |
| D20 | 2 | `playerSkillsInfoboxDatastore.currentSelection`, `infoBox` | `pause_player_mp_detail`, `pause_stats_detail` | Container contents; `cheat_ui` (debug) uses the same names | Selected info box; may be debug-only |
| D8 | 1 | `Ingredients.IngredientList[]` | Widget `0x88C5F344`, placed by no screen found | First check `ui_info find_in=widget` by its real name; if nothing places it, mark C | — |

### D research from the UI files (2026-12-01)

What the exported UI files say about the D rows not yet checked in game; no game scripts read
(RedM was running). The C rows above (C7 to C12) took the fields the files show no screen draws.

| Id | Verdict | Reach and next step |
| --- | --- | --- |
| D1 | C (scripts checked 2026-12-01) | Only `screens/0xED148226` (`centred_scoreboard`, movie `MP_SCOREBOARD`) places `scoretimer` and the scoreboard widgets. No game script pushes `0xED148226`, `centred_scoreboard` (`0x34344E03`) or `MP_SCOREBOARD`, as a hash or a string, so nothing loads it: dead. See `docs/notes/needs-scripts-2026-12-01.md` |
| D13 | `gameStartTimer*` done (unverified); rest C7 | `leaderboard_post_match_host`'s `TIMER_GRID` (never hidden) loads with native-leaderboard's results; `results.timer = { label, text }`. Check: `/leaderboard_example results`, "Next match in" over "0:30" top right |
| D3 | Done (kind "poster" of native-documents; in-game tested); answered by the scripts 2026-12-01 | Every poster screen renders to `posterWantedAliveDocWormwood_ct`; the models that sample `script_rt_posterWantedAliveDocWormwood_ct` are `p_cs_wantedalive01x` (and its `_copy`) and `p_cs_poster2horfold`. `bounty_poster` and `fm_mission_controller` (func_5126, its render target prop list) name `p_cs_wantedalive01x`; no script pushes the movie or target name as a string, so the poster scene goes through the generic prop render target path. See `docs/notes/needs-scripts-2026-12-01.md` |
| D21 | Answered (scripts 2026-12-01) | `0xBD1CBAE2` = `minigames/fivefingerfillet_rt`, loaded by `flow.rpf/minigames/fivefingerfillet_rt_flow` (`default_entry`), drawn to render target `fivefingerfillet`. The model is `p_fivefingerfillet_rt` (its `standard_alpha` diffuse samples `script_rt_fivefingerfillet`); `fillet_sp` drives the game through the MGM system `FiveFingerFillet` (`_CREATE_MGM_SYSTEM`), not render target natives. Done: native-minigames `OpenFillet` (checked in game 2026-12-04) |
| D2 | Built (native-hub), in-game check pending | Apps `hub` (`hub_launcher_flow` → `hub_menu_flow` `hub_details`) and `coupons` (`coupons_launcher_flow` → `coupons_menu_flow` `coupons_details`) are in `applaunch/launchconditions`. Rewards tile keys on `hub_metro_rewards_panel`; coupon card `largeTextureName/Txd`, `enabled`, `item_name_raw_text`, label hashes, `tooltip*`. The coupon list `WRPCouponItems` is a script paged source on `ui_event_channel_offers` (template `coupon_entry`), not engine-filled: native-hub answers its requests. Done: native-hub, `/hub` and `/hub coupons` in example-hub |
| D12 | Tabs: one check; rest C9 | `CurrentTab`, `CurrentTabText`, `TabCount` are relative members of `core/menu_filter(_dots)`, which the shop screens feed from `GenericShop.CategoryCount`/`PageFilter*` (native-shop writes them). Check: on a native-shop `item_list` page write the three under `GenericShop`; no change makes them C |
| D14 | Reachable | Player menu `flow_mp` entry `invites` → `pm_invites_index`; a `pm_invite_item` row with `inviteSupportsDetailsView = true` links to `pm_invite_details` (`log_notification_game_invite`: `current_invite_details.{title,texture,txd,description,playerCount,associatedGamertag}`); `sp/log_root` binds `isLastFocusedInviteFromPlayer` to the profile hint. native-lobby forces `inviteSupportsDetailsView = false`. Done: native-playermenu `invites` writes the rows (`inviteSupportsDetailsView` from the invite's card), the tab filter and the card. In game 2026-12-04: View opens the card; Accept stays on it (the script has no handler for `PLAYER_MENU_INVITE_ITEM_SELECTION_EVENT`), so the page goes back once the invite is removed; Decline goes back by its own link; rows built while the card covers the list lose their prompts, so the list is built again when a row reports focus |
| D7 | C (scripts checked 2026-12-01) | `Store.*` (flow `0x35DE91D2` `shop_catalog`) and `Collectibles.*` (flow `0x2C3B6D56` `shop_collectibles_main_flow`): no game script pushes either flow hash, so nothing launches them: dead |
| D9 | C (in game 2026-12-04) | Every `.Size` is the list's own row count: the engine owns it, and writing a `Size` child changed nothing. `CraftingDatastore.ingredients` is bound (native-crafting marks and fills it; its `Size` drives the Recipe header) |
| D17 | Done (in game 2026-12-04) | native-satchel `selectionValue`/`selectionLabel`; the row shows under `Selected.Value`. Not tested: the row hiding while the panel stays |

#### The lobby's nominate page (2026-12-01)

The owner found native-lobby's nominate page unlike the game's. The UI files show the game's page
is what native-lobby builds: `lobby_nominate` (`screens/0x7E42651D`) has the tab bar
(`filterIndex`, `filterCount`, `filterLabel`), the list of `pm_dynamic_text_header_multiline`
rows and `MP_LOBBY_NOMINATE_NO_BOOKMARKS` while the list is empty; the row (`widgets/0xC64D1515`)
is a 64 x 64 picture with the tick over it and one rich text, with no vote, creator or rating
field. The main page's card is the row again under a `SUB_HEADER` header. The gaps were in the
example (no pictures) and two fields:

| Gap | Done |
| --- | --- |
| Row text color `main_color` was fixed white | Mission key `color` |
| Row picture tint `tertiary_color` was fixed white | The image's third entry |
| Rows and card without pictures; the details photo and teams lock timer never set | example-lobby sets them; the `teamsLock` timer couldn't be set at all (not a fixed id), fixed |
| Tab labels, card texts, picture source (`mp_nominated_playlist`), row markup, queue text | Answered from `net_mc_vs_mission_intro` (2026-12-02), see the lobby spec's open questions: mode tabs (`MP_LOBBY_NOMINATE_C_*`, `filterCount` 0 without bookmarks), the plain job name, `mp_nominated_playlist` mode icons, tip and card only while Nominate is focused, no queue writes in build 1491. native-lobby follows the focus rule; example-lobby follows the rest. Checked in game 2026-12-04 |

### C: out of scope (194)

| Id | Fields | Reason | Evidence |
| --- | --- | --- | --- |
| C1 | 15 | Superseded: `wanted.{first,second,third}Message.lowerText0..3` and `upperLocText` take label keys; native-wanted writes the raw-text siblings `lowerRawText0..3` and `upperText` on the same panel, which show any text | `display.lua` keys `line1..4`, `upperText`; the game (`main`, `net_main_offline`) writes the label form only because it has labels |
| C2 | 3 | Unshowable: `centralInfoDatastore.topRightStackList[].label/rawText/text` | Widget `hud/mp/generic/top_right_score_stack` is instanced by no screen or widget (`ui_info find_in=widget` finds no `Instancing` of it); [spec/hud.md](../../spec/hud.md#score-stack) agrees |
| C3 | 1 | Unshowable: `CatalogItemInspection.CompareLabel` | Only `shops/weapon_browsing_compare` binds it, and no flow in the UI files loads that screen (`SHOP_BROWSING_MAIN_FLOW` loads `generic_browsing_detailed` and `weapon_browsing`) |
| C4 | 1 | Unshowable in RedM: `FastTravel.subFooter` | Only `fast_travel/fast_travel_sp_root` binds it; in RedM the app takes the MP flow (`fast_travel_root`), as [spec/fasttravel.md](../../spec/fasttravel.md) says |
| C5 | 1 | Unshowable in RedM: `sessionInfo.isArthur` | Only the SP screens (`pause_player_sp_index`, `pause_stats_index`, `pause_stats_skills`) bind it; `stats_launcher_flow` hosts `player_mp_flow` online ([spec/stats.md](../../spec/stats.md)) |
| C6 | 10 | No effect: `weapon_locker.weapons_page.Weapon{Accuracy,FireRate,Power,Range,Reload}{Value,Diff}` (from D15) | In game 2026-12-01 the locker's stat bars didn't change with any value written; the game draws the weapon's own stats |
| C7 | 53 | Unshowable: `PostMatchAndLeaderboard` but `gameStartTimer*` (from D13): `post_match_content` (panels, key players, `info_label/value_01..05`, headshot), `winners_content`, `vote_reason_screen`, `posse_stats_content` (`PosseList[]`); `Mini.divider` is only a binding context | No flow, bundle or `SceneName` loads those screens; `post_match_flow` has only the `leaderboard` state, so the host's `WINNERS_`/`POST_MATCH_`/`POSSE_HOST_CONTAINER` stay empty; `leaderboard_mini_divider` binds nothing |
| C8 | 30 | Unshowable: `GenericShop.Scene.horseRpgStats.*` (D11) | Only widget `sidemenu/shops/generic/shop_short_item_horse_stats` binds it, and no bundle, flow or screen places it (by name or hash `0x5C4F28E0`, `0x03CE26CF`); the shop's `horse_stats` and `horse_stats_info_card` read `playerInfo.horseInfo` |
| C9 | 9 | Unshowable: `GenericShop.Scene.ItemPrice`, `ItemPrice{Enabled,Text,RightText,Visible}`, `ItemInfo2.{IconRemovePaddingVisible,TextureRemovePadding,TextureDictionaryRemovePadding}`, `WeaponCopyId` (D12) | `shop_sell_item_footer` (base archive only) is placed by nothing (the screens' `shop_sell_footer` type maps to `shop_footer_price`); no screen instances `shop_footer_text_top_down` (they use `_bottom_up`); `IMG_WeaponCopy` is `Visible False` with no binding to show it |
| C10 | 1 | Unshowable: `weapon_locker.WeaponCopyId` (D15) | Same `IMG_WeaponCopy` in `sidemenu/weapon_locker/weapon_stats`: hidden, nothing shows it |
| C11 | 2 | Misattributed: `playerSkillsInfoboxDatastore.currentSelection`, `infoBox` (D20) | Only `pause/settings/info_boxes/settings_info_box` (and cheat and gamepad screens) bind them; the stats and player flows map template `info_box` to `pause/info_box`, which binds neither: the attribution came from the shared template id |
| C12 | 1 | Unshowable: `Ingredients.IngredientList[]` (D8) | Widget `0x88C5F344` (`STACK_IngredientPanel`) uses templates `ingredient_item`/`ingredient_icon` defined nowhere, and nothing references the widget (`0x88C5F344`, `-2000293052`) |
| C13 | 23 | No effect in native-shop's `menu` scene: `GenericShop.Scene.Business.{TotalGoods,WagonSize,WagonCapacity,DeliveryAmount}` and the 19 fields of the `Business.Price` block | In game 2026-12-01: none drew, and `ShowDeliveryStats = true` hid the footer; native-business's trader draws its own copies of the lines |
| C14 | 1 | No effect: `GenericShop.Scene.Enabled` (`weaponStats.dimmed`) | In game 2026-12-01: the weapon bar labels looked the same either way |
| C15 | 1 | Engine-owned: `playerSkillsInfoboxDatastore.bonding.bondingRankTexture` | In game 2026-12-01: the icon was the same for levels 2 and 4; the screen also binds it to `playerInfo.horseInfo.bondingLevel` |
| C16 | 10 | Unshowable: `PlayerWardrobeRoot` (from B4): `header.label/sublabel`, `footer.label/labelRaw`, `main_menu.list[]`, `item_style.list[]/back_link`, `item_variation.list[]`, `outfit_customizations.list[]`, `outfit_saves.list[]` | The flows `player_wardrobe_launch` and `pm_flow_player_wardrobe` and the five `sidemenus/player_menu/wardrobe/*` screens and `0x8847C0F8` exist only in the base `data_0.rpf` UI archives; the title update's `flow.rpf` and `screens.rpf` don't have them. In game 2026-12-04: `_UIFLOWBLOCK_REQUEST` gives 0 for both wardrobe flows and six other base-only flows, while all seven `update_4` flows tried load. No app launches the flow: `CAN_LAUNCH_UIAPP_BY_HASH` is 0 for `player_wardrobe` and 13 other names tried, and no UI file names its entry point. `DOES_SCRIPT_EXIST("player_wardrobe")` is false, so the script that `player_camp`, `short_update`, the satchel handler and the MP `player_menu` start doesn't exist. `main`, `init_all_sp` and `pause_menu_replay_launcher` only create the containers with the `Wardrobe` header and empty rows. `outfit_saves` has no writer, and `0x8847C0F8` is in no flow (`pm_flow_wardrobe_save_outfit` hosts `mp/players`). Wardrobes in the game use the shop menus (`GenericShop`, online `shop_general` with `WARDROBE_INSPECT_PROMPT`) |
| C17 | 26 | Unshowable, base archive only: `posse_settings_data.posse_{earnings,formations,friendly_fire,outfit}_responsibility_stepper.*` (12, `posse_member_responsibilities`), `posse_earnings_data.earnings_slider_*` (6, `posse_member_earnings`), `posse_stats_data.posse_collection[]` (`posse_stats`), `notification_data.notification_collection[]` (`player_menu/notifications`), `options_spawn_location_data.spawn_location_collection[]` (`spawn_location`), `player_data.player_category_name` (`0x104566D5` = `mp/players_invite`), `stable_data.horseAgility/horseBreed/horseType/speedBarData.dynamic_list_item_tank_count` (4, the non-input3 `mp/horses`) | Each screen exists only in `data_0.rpf`; `update_4`'s `screens.rpf` doesn't have it. In game 2026-12-04: `_UIFLOWBLOCK_REQUEST` gives 0 for the base-only flows `player_menu/flow_mp_jobs` and `mount_selector` (`0x6C2834E9`, the only flow hosting the old horses page), while `player_menu/flow_mp` and `flow_mp_posse_options` load. `posse_stats` is the scene of `flow_mp_posse_options`' state `pm_posse_stats_index_mp`: taking its link (`to_posse_stats`) in game hid the posse options and drew nothing, the activity stayed `pm_posse_options` and Back no longer worked, so the base-only scene doesn't load. No flow names the other screens. Shots: `checks-pm-remainder/probe-posse-stats-empty.jpg` (session scratchpad) |
| C18 | 6 | Unreachable: `gfh_missions_data.gfh_mission_details_{sub_header,texture_dictionary,texture,descirption_0}` (4, `0x9720CF4` = `gfh_mission_details`), `bounty_data.bounty_list_collection[]` (`0x18F1355F` = `mp/bounty`), `posse_player_data.posse_player_collection[]` (`input3/manage_hierarchy`) | `flow_mp_gfh_missions` (`0x7397B474`) has the one state `gfh_missions`, and its Details prompt switches the description in place; no flow names `mp/bounty` or its hash; `manage_hierarchy` is the scene of `playermenu_mp_hierarchy_index_mp` under posse settings, but no link in any flow or screen targets that state and no game script requests one. In game 2026-12-04: a transition by the state's name from posse settings did nothing |

Engine-owned roots are not under `ScriptDatastoreRoot` and are in [other-roots.md](other-roots.md).

## 3. Phased plan

Every package: tests through the resource's public API (luaunit, `tests/<resource>/`), then
`--ui-paths` and `--coverage` runs (section 5) to see the fields turn ✓ and the new lines run.
Option names follow each resource's existing keys; the names below are proposals.

### Phase 1: measuring and test-only gaps (quick wins, no API change)

| WP | Package | Fields | Work | Size | In game | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Mock: record `_DATABINDING_ADD_HASH_ARRAY` (`0x52F5F08278EA5D75`) paths and root `*FromPath("", name)` writes at the root | 11 | `tests/mocks/databinding.lua`; a unit test per native | S | No | Done: 11 fields; arrays in the mock, `tests/mocks/databinding_test.lua` (11 tests); native-stats' test no longer fakes the root string native |
| 2 | native-translate: every row of every layout | 74 | Tests that fill 24 generic rows with strikes, 25 catalog rows, 16 journal rows, 4 newspaper subheadings and 10 bodies | S | No | Done: 74 fields, 6 tests (`TestTranslateFullPages`) |
| 3 | native-ledger: crossed-out and price keys | 84 | Tests setting `crossOut`, `priceCrossOut`, `priceVisible`, `restockDivider` on upgrades, halves and restock, left and right pages, both spreads | S | No | Done: 84 fields, 7 tests (`TestLedgerTextures`); one spread covers all four sides, as each page is written on both sheets |
| 4 | Small checks | 8 | native-wanted `Message:Flash()` test; native-leaderboard reward suffix (`info_value_01`); native-minigames `rightScoreTextColor` path | S | No | Done: 3 fields, 2 tests (wanted flashes messages 1 and 2, minigames sets `rightScoreTextColor`). The leaderboard's 5 moved to D13: the suffixes are right (`06` to `08`), `01` to `05` are another screen's |

After phase 1: 1970 + 177 = 2147 (56.3%). After packages 1 to 3: 1970 + 169 = 2139 (56.1%).
After packages 5 and 6 as well: 2139 + 73 = 2212 (58.0%). After packages 4, 7 and 8: 2227 (58.4%).

### Phase 2: API additions to owners (A1 to A10)

| WP | Owner | Fields | Proposed API | Size | In game | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 5 | native-shop | 52 | Horse stat card: `speed`/`acceleration` = `{ value, min, max, equipment, capacity }` on the card (InfoBox, 18); menu `business = { delivery, goods, wagonSize, wagonCapacity }` with the price block (`price`, `modifiedPrice`, `gold`, `tokens`, `label`, `locked`, `rank`) the item rows already take (23); item `rank = { level, locked, texture }` for `price_details` and grid entries (4); horse stat `unlocked`, `normalized` (4); `ItemPrice`, `Enabled`, palette list (3) | M | Yes: business scene, horse card | Done: 47 fields, `tests/native-shop/stat_lines_and_ranks_test.lua` (18 tests), 1 mock test. The card took the bar shape already (tests only). `business` gained `totalGoods` (not `goods`, the goods image's key), `wagonSize`, `wagonCapacity`, `delivery` and `price`; `rank` on prices and stepper / inventory rows takes `{ level, texture }` (no `locked`: a rank shows the badge); `weaponStats.dimmed` writes `Scene.Enabled`; after the in-game checks the business lines, `price` and `dimmed` went again (C13, C14); the mock records a list item kept outside its list (`ItemPaletteList[]`). `horseRpgStats` (4) and `ItemPrice` (1) went to D11 and D12 |
| 6 | native-lobby | 26 | Purchase key `effects` with the same shape as native-shop's item `effects` (20); player page `prompt = { text, enabled, visible }`, `info`, `stable = { text, visible }` (6) | S-M | Yes: purchases page | Done: 26 fields, 14 tests in `tests/native-lobby/lobby_test.lua`. Purchase `effects`; `GetPage("invitePlayers")` keys `prompt` and `info`; the stable prompt is a prompt, `GetPrompt("showStable")` (`text`, `visible`), which sends `showStable` |
| 7 | native-catalog | 6 | Inspection keys `compareLabel`, `mail`, and the item `price.rank` it already reads, written to `CatalogItemInspection.rank*` | S | Yes: item panel | Done: 4 fields, 5 tests in `tests/native-catalog/pages_test.lua`. Item key `mail`; `price.rank` takes `{ level, texture }` as native-shop's does. The rank trio is written by native-lib's shared `Details.WritePrice`, so native-business and native-shop's `price_details` get it too. `CompareLabel` went to C3 (its screen is never loaded), `DynamicCatalogItemsArray[]` to B9 |
| 8 | Singles | 10 | native-business trader price `rank`; native-satchel `sendPrompt`, selected value; native-stats `bondingRank` texture, `isArthur`; native-fasttravel `subFooter`; native-ledger book `campMoney = { donated, level }` | S each | Yes, one batch | Done: 8 fields, 14 tests. Trader `price.rank` (number or `{ level, texture }`, checked); satchel item key `totalValue` (`Selected.Value`), and `PromptSendLabel` follows the select prompt's label (it is a second binding of that prompt's text, not a send prompt, so no key); stats `horse.bonding` takes a level 0 to 4 (and `temporary`), the horse page passes the horse's; ledger book keys `campMoney` and `campLevel` (flat keys, as every handle's). `subFooter` and `isArthur` went to C4 and C5 |

After phase 2: 2227 (58.4%), all of group A (planned 2241; 9 fields went to B, C and D).

In-game checks for WP 5 to 8 (WP 5 and 8 run 2026-12-01):

- WP 5, business stat lines: checked 2026-12-01, no effect. In native-shop's `menu` scene the
  four lines and `Business.Price` never draw (and `ShowDeliveryStats = true` hides the whole
  footer), so `business` lost `totalGoods`, `wagonSize`, `wagonCapacity`, `delivery` and
  `price` (C13); `text` and the three images stay. native-business's trader goods row draws the
  same lines (Total Goods Value, Wagon Size, Wagon Capacity, Delivery Amount) fine, so its keys
  stay.
- WP 5, rank texture: checked 2026-12-01. `MP_RANK_SHIELD` vanished: the badge (`shop_rank`,
  `IMG_Rank`) has `TextureDictionary` `menu_textures`, and `rankTexture` only swaps the texture
  name inside it. Verified with native-business `OpenTrader` supplies `rank = { level = 4,
  texture = "menu_icon_tick" }`: a red tick with "4" in place of the lock; `rank = 4` keeps the red
  lock. Docs (native-shop, native-lib `Details.WritePrice`, native-catalog, native-business) and
  tests now name a `menu_textures` texture (`MENU_ICON_TICK`, `MENU_ICON_CLOCK`,
  `MENU_ICON_LOCK`, the ones the UI files bind from it). The dictionary's full texture list needs
  the game closed (codex-rdr2 `list_textures`).
- WP 5, dimmed weapon bars: checked 2026-12-01, no effect; `weaponStats.dimmed` removed, so
  `Scene.Enabled` is no longer written (C14).
- WP 5, horse card: checked 2026-12-01, works: the pips are exact.
- WP 6, purchase effects: `/lobby`, Purchases, Provisions tab, focus Health Tonic
  (`effects = { health = 2, healthCore = { level = 1, duration = 3 } }`). Expected: the effect
  icons show in the panel; Hearty Stew, without effects, hides them.
- WP 6, Show Stable: `/lobby` (definition `prompts.showStable = { visible = true }`), open the
  players page. Expected: a Show Stable prompt; pressing it prints "The stable would open now,
  with the White Arabian picked."
- WP 6, invite players page: `/lobby`, Invite Players (definition `pages.invitePlayers` with
  `prompt = { text = "Friends / Recent / Crew" }`, `info = "Nobody to invite"`), turn to the Crew
  tab, which has no invitees. Expected: the left / right prompt with that text, and "Nobody to
  invite" in the empty list.
- WP 7, item panel: `/catalog_example prices`, focus Mail Order (`price = { cash = 6, rank = 5 }`,
  `mail = "1 in the mailbox"`) with the panel shown. Expected: the price footer's rank badge with
  "5" on the red lock, and the mailbox line with its icon and that text; Rank Locked, without
  `mail`, hides the line. A `{ level, texture }` rank takes a `menu_textures` texture, such as `MENU_ICON_TICK`.
- WP 8, trader price rank: checked 2026-12-01, works with a `menu_textures` texture (see WP 5,
  rank texture).
- WP 8, satchel: checked 2026-12-01, partial: `totalValue = 0.75` drew "75¢" with no "Total
  value" title, off to one side. `TXT_ITEM_PRICE` in `satchel_main`'s `PAN_ItemValue` has
  `SHOP_TOTAL_VALUE` as its text but binds `RawText` to `Selected.Value` too, so the value
  replaces the title; no field carries a title. Docs now say to pass a text that names itself.
  The placement (the 2-row `GRD_PRICE`) is the UI file's. Rerun: `/satchel_example shop`,
  Provisions, focus Prime Beef (`totalValue = 6`): "$6.00" alone under the $3.00 value. In a folder's list, an item with `use = "eat"`: the row's
  select prompt still reads Eat (`PromptSendLabel` is a second binding of that text).
- WP 8, stats bonding icon: checked 2026-12-01, no effect: the icon is the same for levels 2
  and 4 (the description updates live). It follows the engine's
  `playerInfo.horseInfo.bondingLevel`, so `bondingRankTexture` moved to C15; `horse.bonding` is
  now `true` (shows the item) and `temporary` is gone.
- WP 8, ledger camp money: `NativeLedger.GetBook():Set({ campMoney = 125.5, campLevel = "Level 2" })`,
  open the book. Checked 2026-12-01: the HUD's camp cash slot never shows over the book, so
  nothing draws. The keys stay; they need the HUD's `CAMP_CASH` slot shown (a native-hud
  question that needs the game's scripts: what shows that slot).
- WP 14, player menu (`example-playermenu`, [spec/player-menu.md](../../spec/player-menu.md#in-game-checks)):
  `/playermenu`. Expected: the menu opens on the root page with the header "Player Menu" and the
  footer line; Posse, Players and the other rows not built show grayed; Online Options, Jobs,
  Stables and Camp & Properties open. In Online Options the voice, session and passive steppers
  turn and print `change`, Hostility reads "Low" in green, the details text shows. Jobs shows
  Showdown, Race, Story (grayed) and On-Call only; picking Race prints `select jobs race`. If the
  menu doesn't open at all, the app needs the freemode script (spec open question 1).
- WP 14, lists and players (spec checks 6 to 9): `/playermenu join` shows Quick Join's two
  lines. Online Options > Walking Style: five styles, Default ticked, picking one ticks it; Gun
  Spinning: four tricks and the Preview prompt. `/playermenu emotes`: Greets lists three emotes
  with the focused one's picture; Equip ticks, Favor marks the corner, Show Equipped filters.
  Players: three players with rank badges under "All Players"; picking Charles shows his name in
  the options' sub header, Game Voice Chat "Session" and the Mute prompt, Message prints
  `Selected playerOptions message for charles.`, Back returns to the list. If a row's event has
  no `id`, the row hash differs from the script's (spec open questions).
- WP 14, posse, stables and mission menus (spec checks 10 to 14): Posse lands on "Posses
  Nearby"; picking The Drifters opens its options, Join ticks it, Back returns to the list;
  Form a Posse shows the steppers and the $2.00 fee and adds Your Posse. Posse Members lists
  the members with the member panel; Players > Charles > View Posse lands on The Riders'
  options. Stables > Horses: Buck and Dusty with the stat bars and rings of the focused one,
  picking Dusty ticks it; the access steppers print `change`. `/playermenu moonshine`,
  `playlists`, `telegrams`, `sightings`, `bounties` open their menus with the example's rows. If a wrapper
  doesn't move on, our transition isn't the one its state waits for (spec open questions).
- WP 14, camp: `/playermenu camp`. Expected: the size page with the small camp's fee ($0.25);
  Large Camp sets $1.00 and its text; picking a size opens the location list; picking Roanoke
  Ridge ticks it. Then `/playermenu`, Camp & Properties, Camp: Size and Location, the flag
  stepper (Raised / Lowered) and Camp Stats with Roanoke Ridge. Set Camp Location should go on
  to the size page (the wrapper's `next`, spec open question 2).
- WP 10 and the rewards toast: checked 2026-12-01, work: the pause photo mode flag (grays live)
  and the visible flag (hides), no flicker; the Total Completion page; the benchmark overlay; the
  end screen (engine numbers filled); native-rewards' toast fix (F1 held on a rank 7 toast in a
  fresh session opens on rank 7). The steps below stay for reruns.
- WP 10, pause menu flags: `/stats_example photo`, open the pause menu. Expected: a Photo Mode
  item shows and can be picked (`bPauseMenuPhotoModeVisible`, `bEnablePauseMenuPhotoMode`); run
  `photo` again and reopen: the item is the game's again. If it flickers or ignores the flags,
  the pause menu script's adds win (spec open question 2).
- WP 10, other flags: `NativeStats.SetPauseFlags({ save = false, replay = true, abandon = true,
  storyReplay = true, checklist = true, checklistToggle = true })`. Expected: only where RedM
  reaches the screens (save cards, the player menu's mission log, story chapters); note which
  ones can be reached at all. Unreachable ones stay covered but unverified.
- WP 10, Total Completion: `/stats_example completion`. Expected: `progress_menu` opens on the
  story progress index; its Total Completion tile shows "0%", "Session Goals", two checklist
  lines and three rows; moving onto Times Jumped shows its description in place of the
  checklist. If the index stays empty or the tile can't be picked, see spec open question 3.
- WP 10, benchmark: `/stats_example benchmark`. Expected: a frame rate counter that follows the
  game; `/stats_example endscreen`: the end screen (its engine numbers likely empty). If nothing
  shows, try the flow block's name as the state machine (spec open question 4).

### Phase 3: in-game verification of D (368 fields)

| WP | Batch | Groups | Fields | Setup |
| --- | --- | --- | --- | --- |
| 9a | HUD | D1, D6, D18, D16 | 113 | Launch `screens/0xED148226` by hash; set `BountyCash`, tithing `sign`; open the lobby transition |
| 9b | Shop and locker screens | D11, D12, D15, D17, D7 | 59 | Open native-shop horse and sell menus, the locker, the satchel, an old `shops/cat` flow |
| 9c | Books and documents | D10, D3, D21 | 91 | Ledger hover; poster scenes on a render target; the fillet screen |
| 9d | Menus and pause | D13, D2, D4, D14, D5, D20, D9, D8 | 100 | Post-match flow from native-leaderboard; hub and coupons flows; player menu pages; pause menu root |

Each batch is one test set: a throwaway command per screen that writes the fields, a screenshot
per field group, a verdict per row (works / no effect / superseded by X). Works → move to A (owner
exists) or B; no effect → C with the screenshot as evidence. Size: M overall, one session per batch.

### Phase 4: new resources (B), smallest and most useful first

| WP | Package | Fields | Size | Notes |
| --- | --- | --- | --- | --- |
| 10 | Pause menu flags and completion page (B5, B6, B7) | 21 | S-M | Done: joined native-stats ([spec](../../spec/stats.md#pause-menu-flags-total-completion-and-the-benchmark-overlay)); in-game checks below |
| 11 | Store shelf (B3) | 24 | M | Done: `native-shelf` with `example-shelf` ([spec/shelf.md](../../spec/shelf.md)), 24 of 24 fields, 94 tests; checked in game with `/shelf` |
| 12 | Documents (B8) | 280 | M | Done: 280 fields (Journal 305/305, Newspaper 50/50), a new resource `native-documents` with `example-documents`, 80 tests. Not native-translate: these are a flow block on a prop's render target and a screen set on a prop, not the overlay app ([spec/documents.md](../../spec/documents.md)). Under the root after it: 2507 of 3814 (65.7%), measured on its own commit |
| 13 | Wardrobe (B4) | 10 | M | Dropped: unshowable, moved to C16. Probed in game 2026-12-04: the wardrobe flows don't load and its app and script don't exist |
| 14 | MP player menu (B2) | 414 | L | Split per page. Done: `native-playermenu` with the root page, Camp & Properties, camp, camp size and location, stables index, Online Options and Jobs (135 fields, [spec/player-menu.md](../../spec/player-menu.md)); then Quick Join, the emote, walk style and gun spinning lists, the players list and the player options (36 fields, 59 tests). Under the root after it: 2699 of 3814 (70.8%). Then the posse pages with View Posse (59 fields), the moonshine, telegram mission, animal sighting and bounty replay menus (38) and the horse and vehicle lists with the stats block (86): 183 fields, 73 tests. Under the root after it: 2882 of 3814 (75.6%). Then Free Roam Missions (18 of 22, its own `GFH_MENU` channel), the minigame menus (13), the post office and the invites page. Then the telegram playlists page (3) and the single player Log (2). Then member positions (3), Team Infighting and the vehicle specialty pages (`NativePlayerMenu.Show`). Then the root sub header's rank and status icon (`main` `rank` and `status`, fields already covered). Left ([spec remainder](../../spec/player-menu.md#remainder), audited in game 2026-12-04): no uncovered fields; 32 fields went to C17 (base archive only) and C18 (no state or link reaches them) |
| 15 | Character creator (B1) | 448 | - | Out of scope: the owner's own character creator repo |

In-game checks for WP 12, run 2026-12-04 (b1491; [testing/documents.md](../../testing/documents.md)):
the journal's take page, bank debt toggle and three-page turns, the gang take digits (sharp on
every row), the running totals rising, Close, the busy refusal, the damage interrupt, a resource
stop mid-open, and the newspaper's editions, prop, restart and state all pass. All 280 B8 fields
show: the journal's pictures and take digits on its sheets, `DynamicArticle_01` in the right
column of the paper's front, `FishingArticle` and `DynamicArticle_02` in the right column of its
back (the screen's article grid puts them in rows 3 and 4, which the prop maps to the back).

## 4. Target

| After | Covered | % |
| --- | --- | --- |
| Before phase 1 | 1970 | 51.7% |
| Phase 1 (A0) | 2147 | 56.3% |
| Phase 2 (all A, WP 1 to 8 done) | 2227 | 58.4% |
| Phase 4 WP 10 (B5 to B7) | 2248 | 58.9% |
| Phase 4 WP 10 and 12 (B5 to B8) | 2528 | 66.3% |
| Phase 4 WP 14, first part (B2 root, camp, options, jobs) | 2663 | 69.8% |
| Phase 4 WP 14, second part (B2 lists, players) | 2699 | 70.8% |
| Phase 4 WP 14, third part (B2 posse, missions, stables) | 2882 | 75.6% |
| Now: Free Roam Missions, minigame menus, group D research, 25 fields to C13 to C15 after the in-game checks | 2942 | 77.1% |
| Phase 4 WP 11 (B3) | +24 → 2966 | 77.8% |
| Phase 3, every D field works | +368 → 2930 | 76.8% |
| Phase 4 WP 14 (B2); B1 (448) is out of scope, in the owner's character creator repo | +414 → 3344 | 87.7% |

Realistic target: **about 70%** (A, the small B packages and the D fields that verify), counting
D as pending verification, not excluded; 76.8% if every D field works. Above that needs the
MP player menu package; the character creator (B1) is out of scope.

Residual after everything: the 194 C fields (C1 superseded by native-wanted's raw texts, C2 to C5, C7 to C12 and C16 to C18 unshowable, unreachable or misattributed, C6 and C13 to C15 no effect in game), plus whatever D fields the in-game batches prove have no effect.

## 5. Keeping it measured

From the repo root:

```
lua5.4 tests/run.lua --ui-paths <paths file> > /dev/null
python tools/ui_fields.py <uixml dir> <paths file> docs/notes/ui-fields
lua5.4 tests/run.lua --coverage coverage.txt > /dev/null
lua5.4 tools/ui_coverage.lua coverage.txt
```

- `<uixml dir>`: codex-rdr2 `export_files` of `*\data\ui\*.ymt` with `latest=true`.
- The paths file is appended to; delete it before a fresh run.
- Recording costs memory: `tests/integration/perf_test.lua` fails its allocation budgets under
  `--ui-paths` (passes without it). Read the trees, not that result.
- A package is done when its fields read ✓ in [script-root.md](script-root.md) and
  `tools/ui_coverage.lua` lists none of its new lines.
- Update this plan's section 1 and the triage counts after each phase.
