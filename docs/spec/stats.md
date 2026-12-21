# native-stats

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-stats` shows the game's player stats screen for any resource: the screen Red Dead Online
opens from the pause menu's player tile and from the hostility toast, with the player's and the
horse's tiles, a card for each of the player's stats, and a detail page with rows and an info box.
It is new to the suite (there is no old resource), built on [native-lib](lib.md) in v2's style,
from the game's UI files and the multiplayer scripts that fill the screen (`pause_menu`, and
`net_main_offline` which makes its datastore).

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Concepts](#concepts)
4. [Client API](#client-api)
5. [Server API](#server-api)
6. [Events](#events)
7. [Config and debug](#config-and-debug)
8. [Resource layout](#resource-layout)
9. [Testing](#testing)
10. [Not in this resource](#not-in-this-resource)
11. [Pause menu flags, Total Completion and the benchmark overlay](#pause-menu-flags-total-completion-and-the-benchmark-overlay)
12. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-stats"
client_script "@native-stats/client/api.lua"
```

```lua
NativeStats.AddBuilder("general", function(page)
    page.card.lines[#page.card.lines + 1] = { label = "Bounty Hunter", value = "Level 12" }
    page.rows[#page.rows + 1] = { group = "Role" }
    page.rows[#page.rows + 1] = { label = "Bounty Hunter", value = "Level 12", info = { description = "..." } }
end)

NativeStats.Open()                     -- the first screen
NativeStats.Open({ page = "health" })  -- the Health page alone
```

## The game UI

Read from `Flows/stats_launcher_flow`, `Flows/pause/player_mp_flow`, the screens
`pause_player_mp_index`, `pause_player_mp_skills` and `pause_player_mp_detail`, the widgets
`pause/info_panel_list`, `pause/player_attribute_item`, `pause/player_list_item_mp`,
`pause/player_group_item` and `core/horse_rpg_menu_item`, and the MP scripts `pause_menu`
(fills it) and `net_main_offline` (`func_5690` makes the datastore).

**The app** is `stats_menu`. Its flow loads the pause menu's textures and hosts
`pause/player/player_mp_flow` online (`player_sp_flow` offline). Its entries: the default (the
first screen), and `stats_general`, `stats_health`, `stats_stamina`, `stats_deadeye` and
`stats_horse`, which each show one detail page alone (Back leaves the app). There is no entry for
General Stats. The game's hostility toast launches it with `STATS_GENERAL`.

**The three screens:**

1. `pause_player_mp_index`: two metro tiles. The player's (title `ScriptDatastoreRoot.playerName`,
   picture `player.multiplayerPlayerTexture`/`TXD`) links to the cards. The horse's (title
   `horseName`, picture `player.multiplayerHorseTexture`/`TXD`, enabled by
   `sessionInfo.isHorseAlive`) sends `PAUSE_UI_RPG_DETAIL_HORSE_SELECT_EVENT` and shows the horse
   page. A delete character tile reads `sessionInfo.isCharacterDeleteAvailable`.
2. `pause_player_mp_skills`: the cards, children of the UI item list
   `playerSkillsDatastore.playerSkillPanel` (template `pause_info_panel_list`), title
   `sessionInfo.characterName`. A card's `link` hash picks its flow link: `to_general`,
   `to_health`, `to_stamina`, `to_deadeye`, `to_mp_general_stat` (`1897722478`). So five cards at
   most, one per page.
3. `pause_player_mp_detail`: rows from `playerSkillsInfoboxDatastore.itemList`
   (`player_group_item` headings and `player_list_item` rows), and the info box: `label`,
   `description`, `textureName`/`textureTxd`, `pageTitle`, `tooltipText`, the player's core rings
   (`RPGPlayer{Health,Stamina,Deadeye}Visible`; the rings read the game's own `playerInfo.*`),
   a progression icon (`RPGPlayerProgressionIcon{Visible,Txn,Txd}`), the horse's rings
   (`horseRPGStats.{health,stamina}.{isVisible,unlockedMaxAsState,normalizedValue}`, core state in
   `healthCore.status.state`), bonding (`horseRPGStats.bonding.isVisible`; its icon,
   `horse_rpg_bonding_item`, binds `bonding.bondingRankTexture`, but the screen also binds it to
   the engine's `playerInfo.horseInfo.bondingLevel`, and in game the icon follows the engine
   whatever the script writes, so the resource leaves `bondingRankTexture` unwritten),
   and attribute lines from `attributes`
   (`player_attribute_item`).

**Events.** Every detail page's flow state is a `StateDispatchScriptEvent` that sends
`ITEM_SELECTED` on the `pause_menu` channel with `PAUSE_UI_RPG_DETAIL_{GENERAL,HEALTH,STAMINA,
DEADEYE,STATS,HORSE}_SELECT_EVENT` before the scene shows. The script answers by clearing and
filling `itemList` and the info box. A row sends `ITEM_FOCUSED` with
`PAUSE_UI_RPG_DETAIL_ITEM_FOCUS`; the script reads the row's `rpg_pause_item_index` from the
event's datastore (`_DATABINDING_READ_DATA_INT_FROM_PARENT`) and writes that row's info box.

**Containers.** The script names them `rpgPanel0..4` (cards), `rpgLines<line><card>` (8 lines per
card), `rpgItems0..34` (rows) and `rpgInfo0..34` (attribute lines). The cards' fields: `label`,
`description`, `textureName`, `textureTxd`, `iconTextureTxd`, `iconTextureName`, `isIconVisible`,
`footerText`, `is{Weight,Toxicity,Temperature,Wellbeing}{Visible,Active}`, `TemperatureTexture`,
`link`; the widget also reads `isLocked` and `script_event_hash`.

**Text or raw.** The card's, a row's and a heading's `label`, and the info box's `label`,
`description` and `tooltipText` are bound as `Text` (a text key). `pageTitle`, a row's `value` and
`rank`, an attribute line's `label`, `value` and `rank`, `footerText` and the three names are
`RawText`. The game writes textures as strings.

**What the game fills** (`pause_menu`: one function for the cards, `func_56`-`func_61` for the pages,
`func_99`-`func_104` for the info boxes):

| Page | Cards and rows |
| --- | --- |
| General | Card lines: Weight, Temperature, Rank, Rank Progress, Honor, Hostility. Rows: Statistics (Overview, Rank, Honor), Conditions (Weight, Temperature, Toxicity, Hostility), Perks (tonics, five trinkets). |
| Health, Stamina, Dead Eye | Card lines: Core % Remaining, Core Time Remaining, Core Drain Rate; footer Conditions. Rows: Overview (the core ring, the same three lines), Progression ("Level ~1~"; Progress to Next Level, Max Health), Conditions. |
| General Stats | Life Stats, Crime Stats, Hunting and Content: Red Dead Online's online stats (cash and gold earned, kills, time online, fish, story missions). |
| Horse | Overview (health and stamina rings, bonding, speed and acceleration bars, handling), Physique, Bonding ("Level ~1~"), Health, Stamina; Conditions (Cleanliness, Mood); Tack and Trinkets (saddle, stirrups, trinket). |

Most of it comes from the online scripts' globals (weight, temperature, toxicity, hostility,
perks, the online stats). Natives give the cores (`_GET_ATTRIBUTE_CORE_VALUE`), the levels and
points (`GET_ATTRIBUTE_RANK`, `GET_MAX_ATTRIBUTE_RANK`, `GET_ATTRIBUTE_POINTS`,
`GET_MAX_ATTRIBUTE_POINTS`) and the horse's attributes (`GET_ATTRIBUTE_BASE_RANK`,
`GET_ATTRIBUTE_BONUS_RANK`); the horse is `GET_MOUNT_OWNED_BY_PLAYER`.

## Concepts

- **Pages are data.** Each page is a table (`title`, `tooltip`, `hidden`, `card`, `info`,
  `rows`); `index` is the first screen. The core fills each from the game's values, as the
  game's script does for the parts natives give, with the game's text keys. Everything else is
  for builders.
- **Builders.** `NativeStats.AddBuilder(page, fn)` adds a function that gets a copy of the page
  (after the game's values and the builders before it) and changes it or gives back its own. The
  function stays in the consumer: the core calls the consumer's dispatcher (`NativeLib.Consumers`)
  with the page and a context (`page`, `ped`, `horse`, `player`). A resource's builders go when it
  stops; the API adds them again when the core restarts.
- **Built when needed, live while open.** All pages are built when the app opens (so the cards
  are right), a page when it shows, and the cards and the page that shows every
  `Config.refreshIntervalMs`. Writes go through `NativeLib.Bind`, so only changes reach the game,
  and a list is cleared only when its shape (templates in order) changes: a refresh keeps the
  player's place.
- **A row's info box** is the page's `info` with the row's `info` over it; its label is the row's
  unless it names one; its tooltip is the page's unless it names one.
- **Hidden pages.** `page.hidden = true` takes the card away (the
  horse's tile can't be picked) and `Open` refuses the page. General Stats is hidden while it has
  no rows. The horse page never hides on its own: without a horse it shows an empty Overview.
- **The game's own launch** is taken over (built and written, with its events answered), or
  closed when an interrupt applies or the suite's UIs are off, as native-rewards does.

## Client API

`@native-stats/client/api.lua` defines `NativeStats`.

| Call | Does |
| --- | --- |
| `NativeStats.Open(options)` | Opens the app; `page` opens one page alone. Gives `ok, reason`. Run in a thread. |
| `NativeStats.Close()` | Closes it. |
| `NativeStats.IsOpen()` | Gives `open, page` (the page last shown). |
| `NativeStats.Refresh()` | Builds the cards and the shown page again now. |
| `NativeStats.AddBuilder(page, fn)` | Adds a builder; gives its id. |
| `NativeStats.RemoveBuilder(id)` | Removes one of this resource's builders. |
| `NativeStats.GetPage(page)` | Gives a page as it shows now. |
| `NativeStats.GetPageHandle(page)` | A page's handle with the suite's setter forms (U12): `page:Set(key, value)`, `page:Set(table)`, `page:Set<Key>(value)`, `page:Update(table)`, `page:Get(key)`, `page:Get<Key>()`; `nil` or `NativeStats.unset` gives a key back to the game. The keys are laid over the page by a builder of this resource. |
| `NativeStats.GetGameText(key)` | A game text for any text of a page. |
| `NativeStats.SetPauseFlags(flags)` | Sets pause menu flags (below); `NativeStats.unset` gives one back to the game. Gives `false` when a flag or value was skipped. |
| `NativeStats.GetPauseFlags()` | The flags set, by name. |
| `NativeStats.SetCompletion(page)` | Sets the story Total Completion page, or clears it with `nil`. |
| `NativeStats.GetCompletion()` | The Total Completion page set. |
| `NativeStats.OpenCompletion()` | Opens `progress_menu` on its `sp` entry. Gives `ok, reason` (`noPage`, `disabled`, `busy`, an interrupt's reason). Run in a thread. |
| `NativeStats.CloseCompletion()` | Closes it. |
| `NativeStats.ShowBenchmark(options)` | Shows the benchmark overlay (`value`, `endScreen`), or changes its options. |
| `NativeStats.HideBenchmark()` / `NativeStats.IsBenchmarkShown()` | Hides it; says whether it shows. |

Open's reasons: `open`, `disabled`, `unknownPage`, `hidden`, `busy`, or an interrupt's reason.

## Server API

`@native-stats/server/api.lua`: `NativeStats.OpenFor(player, options)` and
`NativeStats.CloseFor(player)`, through the client events `native-stats:open` and
`native-stats:close`. Builders are client-side: a server sends its values to its own client
script, which reads them in a builder.

## Events

`native-stats:opened` (page or nil), `native-stats:page` (page), `native-stats:closed` (reason:
`back`, `script`, `interrupt`, `disabled`, `stopped`).

## Config and debug

`Config.refreshIntervalMs` and the
library's settings (`slowWarningMs`, `watchIntervalMs`, `launchWaitMs`, `units`, `interrupts`;
the interrupts as native-rewards: pause off). `/native_stats state` and
`/native_stats page <page>`; convars `native_stats_debug` and `native_stats_trace`.

## Resource layout

```
native-stats/
├── fxmanifest.lua
├── config.lua
├── client/
│   ├── api.lua       the consumer API (NativeStats)
│   ├── pages.lua     the pages from the game's values, builders
│   ├── render.lua    writing pages into the datastore
│   ├── datastore.lua what render and completion share for the datastore: texts and lists
│   ├── screen.lua    opening, closing, the app's events, refreshes, the game's own launch
│   ├── flags.lua     the pause menu's flags at the datastore's root
│   ├── completion.lua the story Total Completion page and its app
│   ├── benchmark.lua the benchmark overlay
│   ├── bridge.lua    exports, the server's requests, consumers stopping
│   └── commands.lua  /native_stats
└── server/
    └── api.lua       OpenFor, CloseFor
[examples]/example-stats/   live temperature, conditions and session stats
tests/native-stats/         the offline tests
```

No library changes: nothing here repeats in two resources (the DRY rule).

## Testing

`tests/native-stats/stats_test.lua` (CI step "Unit tests") runs `native-stats` with
`example-stats` and a second consumer on the mock, and checks the first screen, the cards, the
select and focus events, refreshes that keep the lists, builders (order, context, errors, removal,
consumers stopping), the horse page, the entries, the interrupts, the player closing it, the
game's own launch, the server's open and the pause menu's player screens. In-game results: [in-game-results.md](../notes/in-game-results.md).

## Not in this resource

- Keeping or syncing stats: builders read a resource's own values.
- The delete character tile (always off).
- The single-player flow (`player_sp_flow`, `pause_stats_*` scenes): RedM is online.
- The game's online-only values (weight, temperature, toxicity, hostility, perks, trinkets, online
  stats, tack names): a builder can add any of them with the game's keys; the example shows
  temperature from `_GET_TEMPERATURE_AT_COORDS`.

## Pause menu flags, Total Completion and the benchmark overlay

Three small pause-menu parts that no other resource owns (UI fields plan, work package 10, groups
B5, B6 and B7), here because they sit next to the player screens. Read from the screens
`pause/indices/root_index`, `pause_gamesaves_index`, `pause_progress_story_chapters`,
`pause_progress_mp_coop`, `log_common/log_mission_details`, `pause_completion_detail` and
`benchmark`, the widgets `pause/progress_mission_list_item`, `pause/info_box_checklist`,
`pause/story_checklist_item` and `pause/progress_complete_list_item`, the flows
`progress_sp_flow` and `benchmark_flow`, and the scripts `pause_menu` (SP and MP), `player_menu`
and `benchmark`.

**The flags.** Eight bools at the datastore's root. The MP `pause_menu` adds `AllowedToSave` and
`bAllowedToReplay` in `func_0` (`_DATABINDING_ADD_DATA_BOOL_FROM_PATH("", name, false)`, then
writes `AllowedToSave` true), `bDisplayMissionChallengeChecklist`, `bAllowChecklistToggle`,
`bEnablePauseMenuPhotoMode` and `bPauseMenuPhotoModeVisible` in `func_1` (all false), and removes
them all when it ends (`func_2`). The SP one adds `bPauseMenuAllowedToReplay` too and turns photo
mode on. `player_menu` and every SP mission add `bAllowedToReplay` and `bAllowedtoAbandon`. Their
API names: `photoMode`, `photoModeVisible`, `save`, `replay`, `abandon`, `storyReplay`,
`checklist`, `checklistToggle`. The core writes a flag when it is set, every 500 ms while
`pause_menu` runs (over the script's own adds) and once after it closes (the script removed the
entries); the last setter owns a flag, and its stopping gives the flag back to the game.
`pause/indices/root_index` also binds `pause_menu_root.hub_new_star_visible` and
`progress_new_star_visible` (the gold stars next to Benefits and Progress); no script names
`pause_menu_root` (`script_search` finds no string), so the core adds the container
(`_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH("", "pause_menu_root")`) and the bools in it as
`hubStar` and `progressStar`, writing `false` when one is given back.

**Total Completion.** `progress_sp_flow`'s `progress_completion` state shows
`pause_completion_detail`, reached from the story progress index's Total Completion tile
(`to_completion`). The `progress_menu` app (`progress_launcher_flow`) has an `sp` entry for that
flow. The SP `pause_menu` (`func_9`) fills the `progress` container: `completionPercent`
(`PM_SCR_PROG_PERCENT`), `label`, `description`, `descriptionVisible`, `textureName`, `textureTxd`
(`pausemenu_completion`) and the `itemList` rows (`func_65`: `label`, `value`, `isActive`, a check
icon, `focus_event_hash`; groups as `itemEntryGroup`). The screen also binds `tooltipText`, the
checklist list `checklist` (`story_checklist_item`: `labelText`, `isComplete`; shown while
`descriptionVisible` is false) and, through the info box widget, `nameText` and `descriptionText`
(raw texts next to the `label`/`description` text keys). A row sends
`PAUSE_UI_COMPLETION_PROGRESS_ITEM_FOCUS` on the `pause_menu` channel with its container; the
core reads `completion_row_index` from it and writes that row's `info` over the page's.
The screen puts the checklist and the info box in one cell: `GRDInfobox` instances
`info_box_checklist` at `PosY 1` and puts `SPChecklist` (a vertical stack, `VALIGN_TOP`,
`topMargin 8`, `padding 8`, height 200) in the same row 1, while row 0 stays empty, so the list
starts at the top of the widget's 243-pixel picture panel and the picture draws over it.
`pause_progress_story_chapters` and `pause_progress_mp_coop` use the same widgets with the info
box in row 0 and the checklist in row 1, below the title; no field moves the list here. The core
gets the chapters' order with a blank first entry (`checklistSpacer`, twelve `~n~` line breaks):
its lines push the real entries below a one-line title (seen in game, 2026-12-02). Its empty
checkbox still draws over the picture's top left corner (open: a template or field without the
box). The widget's picture takes `textureName`/`textureTxd`; the core asks for the page's image
dictionaries before writing them, as the picture stays empty until its dictionary is loaded.

**The benchmark overlay.** The `benchmark` script makes `BenchmarkDataStore` (`rawCurrentFps`,
`showEndscreen`), requests and enters the flow block `benchmark_flow` (entry 0) and creates a
state machine on it, then writes the average of the last ten `1 / frame time` with one decimal
every frame. The end screen's minimum, maximum and average bind the engine's
`GenericData.CodeBenchmarkDatastore`. The core does the same with its own state machine
(`native_stats_benchmark`) and `GetFrameTime`.

In-game checks (none run yet):

1. `/stats_example photo`, open the pause menu: a Photo Mode item shows and can be picked;
   `photo` again, reopen: it is gone.
2. `NativeStats.SetPauseFlags({ save = false })`, open the pause menu's save page (if RedM shows
   one): the save cards are disabled.
3. `/stats_example completion`: `progress_menu` opens on the story progress index; pick Total
   Completion: "25%", the player picture, "Session Goals" under it, then the four goals with the
   first ticked under the title; four rows on the right.
4. `/stats_example benchmark`: the frame rate shows in a corner and follows the game;
   `/stats_example endscreen`: the end screen shows (its numbers likely empty).
5. `replay`/`abandon`/`storyReplay`/`checklist`/`checklistToggle`: only screens RedM may not
   reach (the player menu's mission log, story chapters); check whether any shows.
6. `/stats_example stars`, open the pause menu: gold stars next to Benefits and Progress
   (shown 2026-12-01 with the container added by script, D5); `stars` again, reopen: they are
   gone.

## In-game answers

From the first in-game set (ST1-ST32, 2026-10-28):

- Everything opens and shows: the tiles, the five cards with their titles (text fields as hashed
  keys work, ST3), the core lines, the detail pages, the info boxes, General Stats with live values
  and scrolling, the entries, the interrupts, the state commands and the game's own launch.
- **The pause menu (ST28, Senexis).** Only `pause_menu` runs when the player opens the pause
  menu's Player tile: the pause menu hosts the player flow itself. Senexis wants it filled at once.
  native-stats now fills the pause menu's screens and answers its events whenever the pause menu
  is open and its own app isn't (`Config.fillPauseMenu`, on by default).
- **The horse tile (ST2, Senexis).** It should never be locked: it can always be picked now, and
  without a horse its page shows an empty Overview.
- **Progression icons (ST10-ST12).** Levels 5 and 10 showed (5 blocks, a full ring), 1 and 11
  didn't. The game's online script adds 5 to the rank (online ranks run 0-5), but Senexis reads it
  as no texture below 3. Round 3 (ST44-ST45) found level 2 has one and level 1 doesn't: the icon
  shows the rank, at most 10, and hides below 2.
- **Card lines (ST7).** An `endIcon` given as `{ dict, texture, color }` drew white: the library
  read the color only from a `color` key. `NativeLib.Bind.ReadImage` now reads the third entry too.
  A card line shows no rank badge (rows do, ST18); an accent colors the value, not the label.
- **Bars (ST13, ST31).** Values out of 100 look right; the bar shows 8 of the widget's 10 pips, so
  the box cuts the last two off. Nothing to write differently.
- `/stats_example off` left General Stats (ST19, ST20): most likely the test's own builders from
  ST18 were still on, which round 2 checks.

Round 2 (ST33-ST41, 2026-10-28):

- The pause menu's Player screens fill at once, follow the rows and count Session Time; our own
  screen still opens after (ST33-ST36). The horse tile opens without a horse (ST37). A line's end
  icon takes its color (ST39).
- `/stats_example off` still left General Stats (ST40). The cause was the API, not the test: a late
  start event of native-stats (as when the player joins) added every builder of a consumer a
  second time, so removing one left its copy. The API now adds them again only after
  native-stats really restarted, under ids of its own that stay the same.
- The level icon couldn't be checked: the player's level stays 0 (ST38), and `/test_stats level`
  only changed a row that has an icon. Round 3 writes the icon on the Progression row at any level.

Round 3 (ST42-ST46, 2026-10-29):

- `/stats_example off` and `on` now remove and add General Stats once each (ST42-ST43). The level
  icon has a texture from level 2 to 10 (ST44-ST45).
- Opening on a page (`page = "health"`) highlighted the Progression row, the one last picked,
  while the info box showed Overview's details: the core starts on the first stat row. The game's
  script never picks a row itself; it writes the info box only on a row's focus event. The core
  now traces each page select and row focus (`native_stats_trace`), and round 4 reads the order
  they arrive in.

Round 4 (ST47-ST50, 2026-10-29): all pass. The level icon shows from level 2. Opening on a page
highlights the right row and the info box shows its details: the mismatch came from another
resource taking the UI events (ST48). The test command `/test_stats` is removed.

## Open questions

1. **The player's tile picture.** The game takes a mugshot (`_PEDMUGSHOT_TAKE`, then a texture
   download named `mugshot`), which needs online services; the core uses the game's default
   picture, which the index's `playerImage` key changes.
2. **Flags over the pause menu's script.** The core assumes `_DATABINDING_ADD_DATA_BOOL_FROM_PATH`
   on an existing root field changes its value (as the suite's other adds do), and that a write
   every 500 ms while the pause menu runs beats the script's own adds. If the photo mode item
   flickers or ignores the flag, the script's add order needs a closer look.
3. **The story progress pages in RedM.** `progress_menu`'s `sp` entry is the story flow; its index
   tiles are filled by code states that may refuse outside the story. If the index stays empty or
   the Total Completion tile can't be picked, the page needs another way in (owner's call: drop
   `OpenCompletion`, or enter `progress_sp_flow` as a flow block).
4. **The checklist spacer's height.** Ten blank lines are sized from the layout (picture 243,
   title margin 10, a one-line title) without the body font's line height; if the first goal
   overlaps the title or sits far below it, change `SPACER_LABEL`'s line count. If the stack
   clips at its 200-pixel height, the goals vanish instead and the spacer can't work.
5. **The benchmark state machine.** The game's script creates its state machine under a hash this
   build doesn't name; the core uses its own name. If the overlay doesn't show, try the flow
   block's name as the machine.
