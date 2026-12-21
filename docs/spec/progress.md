# native-progress

Status: **research**, not built. The build waits on one in-game answer (see [The question to answer
first](#the-question-to-answer-first)), which the throwaway `test-progress` resource asks. Open
points are under [Open questions](#open-questions).

`native-progress` would show the pause menu's multiplayer **Progress** pages: the index of
tiles, the award categories and their award ladders, the co-op mission lists (Land of
Opportunity, Moonshine) and the rank unlocks. Two neighbors already own parts of it:

- the index's **Season** tile and the season pass behind it belong to
  [native-rewards](rewards.md) (it writes `mpProgress.progressRewards*` and takes over the
  `rewards` app the tile launches);
- the **Roles** tile launches the `role_progression` app, which the role progression thread
  builds.

Everything below was read from the game's UI files (`progress_launcher_flow`,
`progress_main_flow`, `progress_mp_flow`, the `pause_progress_*`, `pause_awards_selection` and
`pause/rank_up/*` scenes) and the decompiled MP scripts (`pause_menu`, `net_moonshine_property`,
the progress menu event reader in `net_main_offline`).

## Contents

1. [The app and its pages](#the-app-and-its-pages)
2. [Who fills each page](#who-fills-each-page)
3. [The question to answer first](#the-question-to-answer-first)
4. [Plan A: scripts can write the pages](#plan-a-scripts-can-write-the-pages)
5. [Plan B: only the game fills the pages](#plan-b-only-the-game-fills-the-pages)
6. [The game's data](#the-games-data)
7. [Open questions](#open-questions)

## The app and its pages

The pages live in two places:

- **Inside the pause menu.** `pause_main_flow` hosts `pause/progress/progress_main_flow` when
  the player picks Progress, with the `mp` entry while a network game runs (always, in RedM).
- **As their own app**, `progress_menu` (`progress_launcher_flow`), with the entries `mp`, `sp`
  and `progress_mp_moonshine`. The launcher runs the game's `pause_menu` script inside the app
  (`StateScriptHost`), like the pause menu does. `net_moonshine_property` launches it with
  `progress_mp_moonshine` to show the Moonshine missions straight away.

`progress_mp_flow`'s pages:

| Page (state) | Scene | Reached by |
| --- | --- | --- |
| Index (`progress_mp_index`) | `pause_progress_mp_index` | entry `mp`; tiles Season (`to_rewards`), Roles (`to_roles`), Rank (`to_rank`), Awards (`to_awards`), Missions (`to_coop`) |
| Award categories (`progress_awards_mp_index`) | `pause_progress_awards_mp_index` | Awards tile; 21 categories (`MPAC_Combat` ... `MPAC_Role_Naturalist`) |
| Award ladder (`progress_mp_awards_<category>`) | `pause_awards_selection` | a category; award reset waits on `pause/awards/award_async_wait` |
| Mission categories (`progress_mp_missions`) | `pause_progress_mp_missions_index` | Missions tile; `to_coop0` (Land of Opportunity), `to_coop1` (Moonshine) |
| Mission list (`progress_coop`, `progress_moonshine`) | `pause_progress_mp_coop` | a mission category, or the `progress_mp_moonshine` entry |
| Rank (`progress_rank`) | `pause/rank_up/main` | Rank tile; Select opens the rank's unlocks |
| Rank unlocks (`progress_rank_up_unlocks`) | `pause/rank_up/rank_unlocks` | Select on a rank |

## Who fills each page

Every page but the index's Season tile binds to data a **code state** of the flow writes, not a
script. These states are C++ (`StateProgressSelection`, `StateChallengeAwardStrandSelection`,
`StateChallengeAwardStrand`, `StateMissionCategoryMPSelection`, `StateMissionsMP`,
`StateProgressRank`), and their data roots sit outside `ScriptDatastoreRoot`, where every
script container lives:

| Page | Bound data | Written by |
| --- | --- | --- |
| Index tiles | `progress.Ranks/Challenges/Story/Rewards.isUnlocked`, `.percentage`, `progress.toolTipContext` | code (`StateProgressSelection`) |
| Index Season tile | `ScriptDatastoreRoot.mpProgress.progressRewards*` | script (`pause_menu`; native-rewards) |
| Award categories | `challengeAwardStrands.itemList` | code |
| Award ladder | `currentAwardStrandPage.pageTitle/itemList/currentItem` (`nameText`, `descText`, `levels`, `hasBuckle`, `buckleText`, `canPrestige`, `textureTxd`, `textureName`) | code |
| Mission categories | `missionCategories.itemList` | code |
| Mission list | `missions.pageTitle/itemList/currentMission` (`nameText`, `descriptionText`, `textureTxd`, `textureName`, `replayState`, `checklistItemList`) | code |
| Rank, rank unlocks | `rank_unlocks.currentRankPage/currentRankEntry/currentItem/filterText` (`rank`, `completion`, `progress_label`, `progress_string`, `entry_counter_string`, `itemHash`, `itemDescription`) | code |

The game's scripts only steer that code from the side:

- **Missions**: `MISSIONDATA_SET_REPLAY_LOCKED_FOR_CATEGORY`, `_MISSIONDATA_SET_REPLAY_STATE_LOCKED`,
  `_MISSIONDATA_SET_MISSION_RATING`, `MISSIONDATA_SET_HIGH_SCORE`,
  `MISSIONDATA_SET_RATING_SCORES` change what the list shows for the game's own missions.
  Selecting a mission posts `ITEM_SELECTED` on `UI_EVENT_CHANNEL_PROGRESS_MENU` with the
  mission's id; `net_main_offline` reads its category (`MISSIONDATA_GET_CATAGORY`: `COOP0`,
  `COOP1`), closes the menus and starts the replay.
- **Awards**: progress comes from the challenge system (`CHAL_ADD_GOAL_PROGRESS_INT`,
  `CHAL_SET_GOAL_PROGRESS_INT` and their score id variants), which Red Dead Online keeps on
  Rockstar's servers.
- **Rank unlocks**: from the game's own rank and unlock data; no script writes them.

So unlike every app the suite has built so far, a script can't simply write these pages: the
unbuilt UI note's rule ("only UIs scripts control") holds for the Season tile and the mission
steering, not for the rest.

## The question to answer first

Can a script reach the code-owned containers? `DatabindingGetDataContainerFromPath` takes a
path from `ScriptDatastoreRoot`; whether `progress`, `missions` or `rank_unlocks` resolve from
there, and whether writes into them show (and last until the code state writes again), is only
answerable in game. The throwaway resource in the project files (`testing/test-progress`) logs
every container path while the pages are open, writes `PROBE` texts into each, launches the
standalone app with every entry, and peeks at the progress menu's UI events.

## Plan A: scripts can write the pages

If the writes show and stay, `native-progress` fills the pages with a server's own data, like
native-rewards does for the season pass:

- **Awards**: categories and award ladders (tiers, buckles, progress texts) registered on the
  server; progress per player stored server side, events to add progress from any resource.
- **Missions**: mission lists per category with replay states and checklists; Select calls the
  owning resource's handler (start a job, teleport, open a lobby).
- **Rank unlocks**: per rank, the items a server's leveling unlocks; the rank itself from
  native-rank's values.
- **Index**: tile locks and percentages from the data above; Season and Roles stay with their
  owners.
- The usual suite shape: client and server API files, `config.lua` with the full library
  settings, `namespace.lua` with its name, `example-progress`, an English locale only, a docs site
  section with the generated API page, offline tests and an in-game test set.

## Plan B: only the game fills the pages

If scripts can't reach the code containers, the pages can only show what the game knows, which
on a RedM server is little or nothing (no Rockstar backend for challenges, ranks or mission
history). What a script still controls:

- launching `progress_menu` (any entry) and closing it, and keeping it from opening (the
  pause menu's tile still opens the pages inside the pause menu);
- the mission lists' replay locks, ratings and high scores for the game's own missions, and the
  `ITEM_SELECTED` event.

That is too thin for a resource of its own; the recommendation would then be to drop the
progress menu from the list (like the hub, which reads Rockstar's feed) and leave the Season
tile to native-rewards.

## The game's data

- App `progress_menu`; entries `mp`, `sp`, `progress_mp_moonshine`. `net_moonshine_property`
  launches it with `LAUNCH_UIAPP_WITH_ENTRY("progress_menu", "progress_mp_moonshine")` and
  waits for `IS_UIAPP_RUNNING("progress_menu")` to turn false.
- `pause_menu` adds `mpProgress` (`coopPercent`, `awardsPercent`, `rankPercent`, then the
  Season tile's `progressRewardsTileTexture(Dictionary)`, `...OverlayTexture(Dictionary)`,
  `...OverlayVisible`, `...HasVip`, `toolTip`, `progressRewardsRankText`, `...RankTextColor`,
  `...TilePromptEnabled`) and `PAUSE_MENU_ROOT.PROGRESS_NEW_STAR_VISIBLE`.
- UI event channel `UI_EVENT_CHANNEL_PROGRESS_MENU`: `ITEM_SELECTED` with the mission id.
- Texture dictionaries the flow loads: `pm_tiles_progress_mp`, `pm_awards_mp`,
  `pm_awards_mp_index`, `pm_roles_mp_index`, `pm_rank_up`, `pm_rank_awards_generic`,
  `pm_progress_mp`, `pausemenu_textures`, `pausemenu_compendium`, `satchel_textures`.
- Titles: `PM_SCR_PROG`, tiles `PM_SCR_MPPRG_SEASON`, `PM_SCR_MPPRG_ROLE`, `PM_SCR_MPPRG_RANK`,
  `PM_SCR_MPPRG_AWRDS`.

## Open questions

1. (In game, `test-progress`) Do the code containers resolve from a script, and do writes into
   them show and last? This decides plan A or B.
2. (In game) What do the pages show on a RedM server today: the game's data, empty lists,
   locked tiles?
3. (In game) Does `progress_menu` launch on its own with `mp`, `progress_mp_moonshine`, no entry
   and `sp`, and does Back close it?
4. (Senexis, plan A) Which pages matter most: awards, mission lists or rank unlocks? They could
   ship one at a time.
5. (Senexis, plan B) Drop the progress menu from the unbuilt UI list?
