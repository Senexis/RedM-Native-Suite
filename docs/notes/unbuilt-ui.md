# Unbuilt game UI

An inventory of the game's UI that the suite doesn't show yet, written 2026-10-25 from the game's
UI files (`Flows`, `Screens`, `Widgets`) and the decompiled `script_rel` / `script_mp_rel`
scripts (shared files only, never committed), and updated the same evening as the suite grew. For each UI: its game names, what it shows, how the
game's scripts start it, a rough feasibility and effort on RedM, and how useful it would be to
integrators. Nothing here was seen in-game; all of it is **(unverified)**.

Only UIs a script controls are listed: a script fills a datastore root the UI reads, posts to it,
or drives its state machine. UIs that only show the game's own data (the help articles, the
collector's bag, the naturalist field guide, the online hub (its tiles are Rockstar's downloaded `hubFeed`; scripts reach only the pass tile and a coupon strip), the coupons app (`hub_coupons_data`), the end credits, and the letters,
pamphlets, photos and treasure maps among the documents) were dropped: no script in
`script_rel` or `script_mp_rel` writes their data, so a resource could open them but never
change what they show.

The story wardrobe (`PlayerWardrobeRoot`, flow `player_wardrobe_launch`) was dropped because the
game can't show it. `main` creates its containers, but its flows and screens are only in the
base UI archives, not in the title update's `flow.rpf` and `screens.rpf`. In game (2026-12-04)
the flows don't load, no app launches them, and the `player_wardrobe` script doesn't exist
([plan C16](ui-fields/plan.md#c-out-of-scope-162)). The game's wardrobes use the shop menus.

Gap check 2026-10-31: every data root the `Screens` and `Widgets` files read was compared with
the roots the scripts write and the ones the suite fills. Found and added: the lobby side pages
and the player menu's bounty page. Read by the UI but written by no script, so left out:
`BountyCash`, `ScoreTimer` (`hud/mp/scoretimer`), `FiveFingerFillet` (`Screens/0xBD1CBAE2`),
`Collectibles` with the old hashed shop flows (collectibles, barber, post office, wilderness
supplies, stables, simple and equipment shops, mount selector), `post_office_data`,
`GunslingerPhoto`, the dead-or-alive and general wanted posters (`WantedPosterDeadOrAlive`,
`WantedPosterGeneral`) and `Store` (only a text label in scripts). The pause menu flags at the
datastore's root (`AllowedToSave`, `bPauseMenuPhotoModeVisible` and the others) are written by
the game's `pause_menu` script (SP and MP); [native-stats](../spec/stats.md#pause-menu-flags-total-completion-and-the-benchmark-overlay)
sets them (`SetPauseFlags`), with the story Total Completion page and the benchmark overlay. HUD
contexts (`HUD_CTX_*`, about 60 in the MP scripts, 18 used by the suite) only show or hide HUD
parts, so they aren't listed as UIs.

Rough scales used below:

- **Effort**: S (days, one screen, a datastore to fill), M (a few screens, input handling,
  some unknowns), L (many screens or a whole game system behind it).
- **Feasibility**: High (the UI only reads datastores our scripts can fill, and the launch is
  a plain native call), Medium (some data comes from game code or an unnamed hash), Low (the UI
  is tied to game systems or online services a server can't drive).
- **Use**: how often a server would want it.

The unbuilt UIs come first, with **candidates** for the next resources marked ★ and collected in
[Candidates](#candidates); then the UIs being built ([In progress](#in-progress)) and the ones the
suite already shows ([Built](#built)).

## Full UI apps

Launched with `LaunchUiappByHash(WithEntry)` and closed with `CloseUiapp`, like the shop. Entries
are the flow file's entry points or the ones the scripts pass. Except for abilities
(`net_ability_card_ui_handler`) and the pause menu (`pause_menu`), no app flow names a UI script
dependency, so the launching script fills each app's datastores itself.

| App (flow) | What it shows | Launched by (script, entry) | Data | Feasibility / effort | Use |
| --- | --- | --- | --- | --- | --- |
| `player_menu` (`playermenu_main`, ~25 sub flows) | The MP player menu: posse, camp, stables (horses and wagons), jobs, daily challenges, emote and walk style pickers, gun spinning, invites, moonshine, cloud drop missions, animal sightings, legendary bounty replays, player options and reports | `player_menu`, `net_main_offline`, `shop_harriet`, `net_gun_for_hire_offline`; entries `MP_MOONSHINE_SELECTION`, `CLOUD_DROP_MISSION_INFO`, `MP_ANIMAL_SIGHTING_MISSIONS`, `MP_LEGENDARY_BOUNTY_REPLAY_MENU` | Many roots: `player_menu_data`, `posse_*_data`, `camp_data`, `stable_data`, `job_list_data`, `emote_types_data`, `player_walk_types_data`, `gun_spinning_types_data`, `cloud_drop_mission_data`, `AnimalSightingMissions`, `BountyHunterReplayMenu`, `gfh_missions_data`, `bounty_data` (the bounty page, `Screens/0x18F1355F`, filled by `net_main_offline`) ... | Medium / L as a whole, S-M per page | High per page: daily challenges, posse, stables, mission lists. Best built page by page, starting with daily challenges |
| `character_creator` (`character_creator`, `pm_flow_character_creator`, entry `PHOTO_OVERLAY`) | MP character creator: ~20 appearance pages | `net_char_creator` | `CharacterCreationRoot` | Low-medium / L (the ped and camera work is the real effort) | High, but every framework already has its own |

Not worth building (system, account or story UIs): `pause_menu` itself, `settings_menu`,
`saveload_menu`, `social_club_feed`, `social_club_login`, `policies_menu`, `store`,
`opening_credits_sequence`.

## Flow blocks and state machines

Requested with `UiflowblockRequest`, entered with `UiflowblockEnter` and driven with a UI state
machine, like the HUD and emote wheel.

Every flow block found in the inventory is built (2026-10-31): see [Built](#built).

## HUD elements and feeds

These sit on the always-loaded HUD (`hud/hud`, `hud/mp_hud_generic_root`) or the UI feed: no
launch, the script writes a root datastore or posts to a feed.

| Element | What it shows | Data | Feasibility / effort | Use |
| --- | --- | --- | --- | --- |
| `hud/money_ammo` | Money with ledger cash and bounty cash | `Ledger` (native-ledger fills it for the ledger), `BountyCash` (no script writes it, so the bounty line may stay empty) | Medium / S | Low-medium |

## Documents

Most document scenes (`letters`, `pamphlets`, `photos`, `maps`) are fixed art with no data:
scripts only show them, so they are left out. Two kinds read script data:

| Scenes | What they show | Data | Feasibility / effort | Use |
| --- | --- | --- | --- | --- |
| `newspapers/*` (about 40) | Newspaper front pages with headline and article text | `Newspaper` (`doc_newspaper`, `doc_book`, `generic_document_inspection`) | Medium / M (whether our text replaces the printed one needs a test) | Medium: server newspapers. native-translate's `newspaper` layout already shows custom articles over the screen |
| `wantedposters/*` (`wantedchaingang`, `wantedridethelightning`, `poster_marstonblueprints`) | Wanted posters with names and rewards | `WantedPosterChainGang`, `WantedPosterRTL` (`rcm_chain_gang3`, story) | Medium / S-M (story-only scenes; may not load online) | Medium: wanted posters for bounties |

## Candidates

In order of value for effort:

1. **Player menu pages** (daily challenges first), later. The bounty board (native-bounties)
   and the death screen (native-death) are built.
2. **The pause menu's Log** (`Log` root, the UILOG natives, `NativeLib.Natives.UiLog`): a
   resource's own Log entries (missions and checklists with an icon, brief picture, subheader,
   objectives, pin, availability and completion), Log notifications and the Total Take card.
   Every UILOG native is wrapped, but none has been checked in game, and the entry types (1, 3,
   4, 7, 8, 10) come from the scripts' call sites ([ui-natives/uilog.md](ui-natives/uilog.md)).
   It needs an in-game probe (`test-log`) before a build. Medium / M.

## In progress

Researched in their own threads; both wait on an in-game probe before anything is built:

| Game UI | Thread, branch | State |
| --- | --- | --- |
| `progress_menu` (`progress_launcher_flow`, `progress_mp_flow`): awards, rank-up, mission lists | Build the progress menu UI, research only | Waiting on the `test-progress` probe: every page but the Season tile binds to code state data outside the script datastore, so it may not be buildable ([spec/progress.md](../spec/progress.md)) |
| `shop_browsing` / `default_entry_point` (store shelf browsing: pick up, inspect, buy, steal) | Build the shop browsing UI, research only | Waiting on the `test-shop-browsing` probe: the card's name, quantity and price bind to the app's code data, and the shelves need the shop scripts RedM doesn't run ([spec/shelf.md](../spec/shelf.md)) |

## Built

| Game UI | Kind | Suite resource |
| --- | --- | --- |
| `shop_menu` / `generic_shop` (`generic_shop_ui_flow`) | UI app | native-shop menus |
| `catalog/catalog_preloader_flow` (the catalog book) | flow block | native-catalog |
| `TRANSLATION_OVERLAY` (`translate_flow_main`, entries `generic`, `catalogue`, `journal`, `newspaper`, `minigame`): any text as a plain page, catalog page, journal page or newspaper article, and the game's poker hands with a chosen card set (its text is fixed in the scene) | UI app | native-translate (also the catalog's Read) |
| `shop_browsing_main_flow`, state machine `0xA872702B`, `InfoBox` (info and horse stat cards) | flow block | native-shop cards |
| `abilities` (`abilities_launcher_flow`) | UI app | native-abilities |
| `rewards` (`rewards_launcher_flow`) + the pause menu Progress tile | UI app | native-rewards |
| `satchel` (`satchel_flow`) | UI app | native-satchel |
| `emotes_menu_onfoot_main`, state machine `255164800` (emote wheel) | flow block | native-emotes |
| `scoretimer_preloader_flow` (`-119209833`), state machine `1546991729`, `centralInfoDatastore` | flow block | native-hud |
| `helperTextfields` (`hud/hud`, `hud_helper_text`): the top right corner's two label and value lines | HUD datastore | native-hud `corner` part |
| `countdown_splash_flow` (`lobby/transitions/countdown`, state machine `190275865`, `MPCountdown.Timer`): the big number in a circle ([spec](../spec/hud.md#match-screens)) | flow block | native-hud `splash` part |
| `MPCountdown` (`mp_hud_generic_root`, `GRD_Countdown`; `showTimer`, `Timer`): the generic MP HUD's countdown circle, no flow block ([spec](../spec/hud.md#countdown-circle)) | HUD datastore | native-hud `circle` part |
| `transitions_flow` (variant `1781462046`; `transitionData`, `MPLobbiesTransition`): player and team intros, player outro, winner, MVP, loading card, match completion | flow block | native-hud `transition` part |
| `corona/corona_title_flow` (state machine `-470163491`, `CoronaTitle`): the mission title card with the game mode and player count ([spec](../spec/hud.md#corona-title)) | flow block | native-hud `corona` part |
| `capitaleHudValue` (`mp_hud_generic_root`, `STACK_Capityale`): the capitale icon with a text beside it ([spec](../spec/hud.md#capitale-counter)) | HUD datastore | native-hud `capitale` part |
| `RPGStatusIcons.HonorIcon` (`hud/honor_display`, `HUD_CTX_HONOR_SHOW`): the honor bar | HUD datastore | native-honor |
| `mp_rank_bar` (`core/mp_rank_bar` in the weapon wheel's `hud/wheel_menu_host`): the rank bar | HUD datastore | native-rank |
| `hud/tithing` (`Tithing` datastore, `HUD_CTX_TITHING`): a camp's funds, the player's cash and supply icons | HUD widget | native-tithing |
| `leaderboards` (`leaderboards_and_post_match_launcher_id`, `PostMatchAndLeaderboard`) + the MP HUD's mini leaderboard | UI app + HUD context | native-leaderboard |
| `ObjectiveSequence` (`hud/feeds/objective_feed`) and the feed's objective channel: the objective line and its step dots | HUD datastore + feed | native-objectives |
| `map` (`map_launcher_flow`, `map_main_flow`): blip info cards, town and region tags, the footer, opening on a point | UI app | native-map |
| `hud_quick_select_main` (`quick_select`, `hud/quick_select/*`): the weapon, item, horse item and fishing wheels | HUD app | native-quickselect |
| `LocationFeed` (`hud/feeds/location_feed`, `location_template`) and the feed's location channel: the place name's picture and the line under it, posted with `_UI_FEED_POST_LOCATION_SHARD` ([spec](../spec/location.md)) | HUD feed | native-location |
| `mp_mission_info` (`mp_mission_info_flow`, entry `mp_mission_info_screen`; `lobby_data`, `lobby_details_data`, `lobby_player_data`): the mission info side menu before a story mission, with the lobby panel (wallet, ammo, timers, posse count, queue) and the Ready Up and profile prompts ([spec](../spec/missioninfo.md)) | UI app | native-missioninfo |
| `lobbies_menu` (`pm_flow_lobby_launcher`, `pm_flow_lobby`, `lobby/pm_flow_lobby_player_options`; `lobby_data`, `lobby_main_menu_data`, `lobby_player_data`, `lobby_player_options`, `lobby_details_data`, `lobby_game_options`, `lobby_outfits_data`): the pre-match lobby with its main page rows, teams and position steppers, players page with team tabs, player options, game details, game options, outfits, prompts, timers and leave alerts; and the side pages (2026-10-31): `lobby_stable_data`, `lobby_starting_inventory_data`, `weapon_loadout_types_data`, `lobby_purchases_data`, `nominate_mission_data`, `invite_data` and the invite players page ([spec](../spec/lobby.md)) | UI app | native-lobby |
| `wanted` (`hud/wanted`, `wanted_message_template`, `wanted_bounty_hunter_warning`): the law's three messages at the top right and the bounty hunter warning ([spec](../spec/wanted.md)) | HUD datastore | native-wanted |
| `legendary_animal_map_flow` (`mp_legendary_animal_map`, `mp_animal_zone_template`): the hand-drawn map in the player's hands with its 28 marked areas, as `legendary_animal_map` fills `DynamicAnimalMap`; in game it opens from a resource without the naturalist's map ([spec](../spec/huntmap.md)) | Flow block on a model | native-huntmap |
| `flow_ledger` (`ledger/ledger_root` and its page templates): the story camps' ledger book with contributions and upgrades, as the `camp_*` scripts fill `Ledger`; may not load online, see the test set ([spec](../spec/ledger.md)) | Flow block on a model | native-ledger |
| `pm_flow_weapon_inspect` (`generic_weapon_item`, state machine `-813354801`, `ItemInspection`): the weapon inspect card's name, stat bars with their wear, condition and tip; in game it shows from a resource ([spec](../spec/inspect.md)) | flow block | native-inspect |
| fish info card (`fishing_core`: `shop_browsing_main_flow` at `info_card_entry_point`, state machine `-1295789154`, `InfoBox`): the catch's weight and name over the fish's description; in game it shows from a resource ([spec](../spec/fishing.md)); the `Fishing` container is the bait counter's (native-hud) | flow block | native-fishing |
| `playerCamera` (`hud/hud`'s `SP_PlayerCamera_UI`, `HUD_CTX_PLAYER_CAMERA_MODE`): the camera roll and photo mode lines. `camera_item`'s "camera flow" (`minigames_preloader_flow` at `DOMINOS_SET_1`, state machine `1459179713`) holds nothing the lines read; in game the context alone shows them ([spec](../spec/camera.md)) | HUD datastore | native-camera |
| `minigames/minigames_preloader_flow` and `minigames/minigames_menu_flow`: the poker, dominoes and five finger fillet table HUD (seats, cards, tiles, lives, community cards, pots, the score timer) and its rules menu ([spec](../spec/minigames.md)) | Flow block | native-minigames |
| `mp_death_screen_flow` (`mp_hud/mp_death_screen`, state machine `-2083910058`; `-470163491` is the corona title's, not the death screen's), `mpDeathScreen`, and the death prompts in group `2072763408` (Respawn, Toggle Respawn, Parley, Press Charges, Feud) ([spec](../spec/death.md)) | flow block | native-death |
| `PassiveIcon` (`hud/passive_icon` in `mp_hud_generic_root`): the passive shield with the Defensive and Offensive playstyles | HUD datastore | native-playstyle |
| `Trader_ProgressBars` and `Moonshine_ProgressBars` (`mp_hud_generic_root`): the trader's materials and goods bars, the camp stew pot, the moonshiner's mash, flavor and bottles | HUD datastore | native-business |
| `trader` (`tradermenu_main`, `sidemenus/trader/sidemenu_trader`): the butcher table's menu, filled as `shop_camp_butchertable` fills `TraderMenu` and its scene reads it (scene copied into the shared UI copy 2026-10-25) | UI app | native-business (`OpenTrader`) |
| `FAST_TRAVEL_MENU` (`fast_travel_launcher_flow`, `fast_travel_mp_flow`; `FastTravel` datastore): destinations with fares, the region filter, description, bounty and footer | UI app | native-fasttravel |
| `crafting` (`crafting_flow`, `CraftingDatastore`): the campfire and camp crafting side menu, with filter tabs, recipes, ingredients, variants, batches and the Effects page | UI app | native-crafting |
| `weapon_locker` (`weapon_locker_launcher_flow`, `weapon_locker`): the weapon locker's tabs, rows, stat bars and prompts ([spec](../spec/locker.md)) | UI app | native-locker |
| `stats_menu` (`stats_launcher_flow`, `player_mp_flow`; `playerSkillsDatastore`, `playerSkillsInfoboxDatastore`, `sessionInfo`): the player's and horse's stats pages with cards, detail rows and info boxes ([spec](../spec/stats.md)) | UI app | native-stats |
| `role_progression` (`role_progression_launcher_flow`, `role_progression_data`): the role cards and each role's page with its rank track, kit and details, built from native-rewards' code ([spec](../spec/roles.md)) | UI app | native-roles |
| `hud/fishing_bait_counter` (`Fishing`, `HUD_CTX_FISHING`): the bait or lure on the fishing line, how many are left and the bobber or lure icon ([spec](../spec/hud.md#bait-counter)) | HUD datastore | native-hud bait counter (`NativeHud.GetBaitCounter`) |
| `MpHudDataStore.bottomRightStack` (`hud/mp/score_stack` in `mp_hud_generic_root`): the score stack's rows at the bottom right (two texts, a text and a time, a text and a meter). The top right's `topRightStackList` has no scene that shows it ([spec](../spec/hud.md#score-stack)) | HUD datastore | native-hud (`ShowStack`) |
| `HUD_CTX_IN_GUARMA_AND_BROKE`: hides the game's cash, gold and token display, which RedM leaves at zero | HUD context | native-lib (`NativeLib.SetWalletHidden`) |
| `mp_bounty_board/bounty_board_flow` (`bounty_board_data`, state machine `0xAA5FE152`): the bounty board's wanted and legendary bounty posters on the bounty poster props, and the board's browse prompts ([spec](../spec/bounties.md)) | flow block (render target) | native-bounties |
| The UI feed (`hud/feeds/*`): toasts of every kind (plain, app link, script event, dual layer, collector, field guide, tip), rank-up toasts, help text, tickers, transactions, one-, two- and three-text shards, game updates, mission names, reticle messages, voice chat, the story's tip toast, sticky alerts (warning, error, death) with their buttons and updates, and the channel calls (state, current message, clear, find by text) ([spec](../spec/feed.md)). Not built: no script posts the transport feed or the ticker with an icon | feed | NativeLib.Feed, demo `example-feed` |
