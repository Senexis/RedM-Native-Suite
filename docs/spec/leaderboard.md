# native-leaderboard

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-leaderboard` shows the game's own match leaderboard for any resource: the standings a
player looks at during a match, the results screen after it (winner, MVP, gold, cash and XP, the
like and dislike vote, prompts), and the small leaderboard at the top left of the HUD. Red Dead
Online uses them for showdowns, races and free roam events. Same rules as the rest of the suite: no
NUI, only the game's own UI files and natives, built on [native-lib](lib.md).

Everything below was read from the game's UI files (`leaderboards_and_post_match_launcher_id`,
`leaderboard_and_post_match/*` scenes and widgets, `hud/leaderboard_mini_*`,
`mp_hud_generic_root`) and the decompiled scripts that drive them (`fm_deathmatch_controller`, the
`net_ugc_end_flow` end-of-match script and `short_update` for the mini leaderboard). Senexis's
notes in femga's `rdr3_discoveries` (`databindings/uiapps/leaderboard`) were the starting point.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Concepts](#concepts)
4. [The board definition](#the-board-definition)
5. [Rows](#rows)
6. [Results](#results)
7. [Actions](#actions)
8. [The cursor](#the-cursor)
9. [The mini leaderboard](#the-mini-leaderboard)
10. [Holding to look](#holding-to-look)
11. [The board object](#the-board-object)
12. [Events](#events)
13. [Config and debug](#config-and-debug)
14. [Core design](#core-design)
15. [Not in this resource](#not-in-this-resource)
16. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-leaderboard"
client_script "@native-leaderboard/client/api.lua"
```

```lua
local board = NativeLeaderboard.Create({
    title = "Showdown",
    columns = { "Kills", "Deaths", "Score" },
    rows = {
        { team = "Blue", color = "COLOR_BLUE", stats = { 7, 3, 2100 } },
        { id = 1, name = "Arthur", position = 1, stats = { 5, 1, 1500 }, highlighted = true },
        { id = 2, name = "John", position = 3, stats = { 2, 2, 600 } },
        { team = "Red", color = "COLOR_RED", stats = { 4, 7, 1300 } },
        { id = 3, name = "Micah", position = 2, stats = { 4, 3, 1300 }, crossed = true },
    },
    mini = true,
    hold = true,
})

board:SetRow(2, { stats = { 3, 2, 900 } })

-- at the end of the match
board:Update({
    results = {
        winner = { name = "Blue" , color = "COLOR_BLUE" },
        mvp = { name = "Arthur" },
        rewards = { cash = 25, xp = 400 },
        voting = true,
    },
    onAction = function(action)
        if action == "accept" then
            TriggerServerEvent("match:leave")
        end
    end,
})
board:Open("results")
```

## The game UI

One UI app, `leaderboards`, with two entry points:

| Entry | Screen | What it shows | Input context |
| --- | --- | --- | --- |
| `leaderboard` | Standings (`leaderboard_mid_game_content`, hosted in the MP HUD's `LEADERBOARD_IN_GAME_HOST_CONTAINER`) | The title row and the list, scrolling with the right stick | `MIDGAME_LEADERBOARD` |
| `post_match` | Results (`leaderboard_post_match_host` + `leaderboard_content`) | The winner and MVP, gold, cash and XP, prompts; the list once revealed | `POSTMATCH_LEADERBOARD` |

Both read `PostMatchAndLeaderboard`:

- `Title`: `Heading`, `HeadingColor` and five column titles `Stat0`, `StatRounds`, `Stat1`,
  `Stat2`, `Stat3`, each with a `...Color` (ints, color hashes). On screen the columns run in
  that order, left to right.
- `LeaderboardList`, a UI item list with three row templates:
  - `LeaderboardHeader` (a team): the same fields as `Title`.
  - `LeaderboardListItem` (a player): `isHighlighted`, `Position` (int), `AvatarDictionary`,
    `AvatarTexture`, `AvatarAlpha`, `ShowBlip`, `Blip` (a blip texture name), `BlipColor`,
    `HeadsetIconVisible`, `HeadsetIconColor` (hash), `Gamertag`, `GamertagColor`, `ShowRank`,
    `Rank` (string), `Spectating`, the five stats (strings, no colors), `ShowCross`, `CrossColor`
    (hash), `SetOverlayImg` (0 a cross from `mp_lobby_textures`, 1 a tick from
    `scoretimer_textures`), `ShowOverlay`. The overlay takes the name's color.
  - `LeaderboardListItemBlank`: an empty row. The game pads a list of fewer than three rows to four.
- The results: `showWinnerComponent`, `winnerLabelRawText`, `winnerLabelColor`, `winnerNameRawText`,
  `winnerNameColor`; `showMvpComponent`, `mvpLabelRawText`, `mvpLabelColor`, `mvpNameRawText`,
  `mvpNameColor`; `info_visible_06`/`info_value_06` (gold), `_07` (cash), `_08` (XP);
  `revealScoreboard` (the list over the results).
- The results' prompts, each a container with `visible`, `enabled` and (except the votes)
  `labelText`, a label hash: `likeButton`, `dislikeButton`, `acceptButton` (`IB_PROCEED` when
  unset), `backButton` (`IB_CANCEL`), `menuOptionButton`, `toggleButton` (`IB_AGREE`) and
  `revealScoreboardButton` (`UIC_EF_LDB`).

The results send `ITEM_SELECTED` on `GENERIC_POSTMATCH_UI_EVENTS` with the hash
`GENERIC_POSTMATCH_UI_LIKE`, `_DISLIKE`, `_REVEAL_SCOREBOARD`, `_ACCEPT`, `_BACK`, `_MENU_OPTION`
or `_TOGGLE`.

The game's scripts write `winnerLabelRawText` from `UIC_EF_WIN` ("WINNER") or `UIC_EF_WINS`
("WINNERS") and `mvpLabelRawText` from `UGC_END_MVP` ("MVP"), read after the app loaded its `UIC`
text block. They prepare `MP_Leaderboard_Sounds` and play `Leaderboard_Show` and
`Leaderboard_Hide` around the standings, and `RDRO_Winners_Screen_Sounds` `like`, `dislike` and
`enter` on the results. A vote disables both vote prompts.

The mini leaderboard is part of the MP HUD (`mp_hud_generic_root`): four rows read from
`PostMatchAndLeaderboard.MiniListItem_01` to `_04` (`isVisible`, `Position`, `Gamertag`,
`GamertagColor`, `StatPriority`, all but the color strings), with a divider between the first
row and the rest. It shows while the HUD context `HUD_CTX_MP_LEADERBOARD_MINI` is on. The game
shows the leader first, then the rows around the player.

## Concepts

- **One board at a time.** There is one `PostMatchAndLeaderboard` datastore, so there is one
  board. Creating a board replaces the one before, another resource's too; the replaced board's
  owner hears `replaced` (see [Actions](#actions)).
- **A board is data first.** `Create` writes the board; it shows when it is opened
  (`board:Open("standings")` or `board:Open("results")`), when the player holds the leaderboard
  key (`hold`), or in the HUD (`mini`). Closing the screen keeps the board.
- **Updates merge.** `board:Update(parts)` changes only the parts it names; `board:SetRow(id,
  patch)` merges into one row. The core writes only fields whose value changed, and rebuilds the
  list only when its rows' order or kinds change, so a score update costs a few field writes.
- **Rows have ids.** Players and teams are rows; an id lets a row be patched. Order is the order
  of `rows`; the core never sorts (positions are the consumer's).

## The board definition

| Key | Type | What it is |
| --- | --- | --- |
| `title` | text | The title row's heading |
| `titleColor` | color | Its color (`COLOR_WHITE`) |
| `columns` | text[] or `{ text, color }[]` | Up to five column titles, left to right |
| `rows` | row[] | The list (see [Rows](#rows)) |
| `results` | table | The results screen (see [Results](#results)) |
| `mini` | boolean or table | The mini leaderboard (see [The mini leaderboard](#the-mini-leaderboard)) |
| `hold` | boolean | The standings show while the player holds the leaderboard key |
| `cursor` | boolean | The highlight is a cursor the up and down keys move over the player rows (see [The cursor](#the-cursor)) |
| `focused` | any | The id of the player row the cursor is on; `board:SetFocused(id)` / `board:GetFocused()` |
| `interrupts` | table or false | Checks over `NativeLib.GetInterrupts()` for this board's screens |
| `onAction` | function | Gets each action (see [Actions](#actions)); stays in the consumer |

A text is a string, a number, `NativeLeaderboard.GetGameText(key)` or a translated text. A color
is a `COLOR_*` name or its hash.

## Rows

A row is a team, a player or a blank:

| Kind | Keys |
| --- | --- |
| Team (`team` set) | `id`, `team` (its name), `color`, `stats` (up to five values, under the columns: team totals) |
| Player | `id`, `name`, `color` (the name's), `position` (int, the place shown at the left), `stats`, `highlighted` (the player's own row), `avatar` (`{ dict, texture }`), `dimmed` (the avatar at alpha 90, unless `avatarAlpha` says otherwise), `level` (shows the rank badge), `spectating` (the spectating icon in the badge's place), `blip` (a blip texture name, or `{ name, color }`), `headset` (true or a color: talking), `crossed` (true or a color: the big cross over the avatar), `mark` (`"tick"` or `"cross"`: the small overlay, in the name's color) |
| Blank (`blank = true`) | none |

A player row's `stats` are strings or numbers, shown as they are. Up to five; the sixth on is
ignored. Rows with no `id` can't be patched but show the same.

When the list has fewer than three rows the core pads it with blanks to four, as the game does.

## Results

`results` holds the results screen's parts; each part left out is hidden:

| Key | Type | What it shows |
| --- | --- | --- |
| `winner` | `{ name, label?, color?, labelColor? }` | The winner component. `label` defaults to the game's "WINNER" (`plural = true`: "WINNERS") |
| `mvp` | `{ name, label?, color?, labelColor? }` | The MVP component. `label` defaults to the game's "MVP" |
| `rewards` | `{ gold?, cash?, xp? }` | The three amounts; numbers are written as the game does (gold and cash with two decimals) |
| `voting` | boolean | The like and dislike prompts |
| `revealed` | boolean | Whether the list shows over the results at first |
| `timer` | `{ label?, text?, seconds? }` | The host's `TIMER_GRID` (top right): `gameStartTimerLabel` (`$body`) over `gameStartTimer` (`$title`), plain texts. `net_ugc_end_flow` writes the time left every frame as `MM:SS` (`func_292`); `seconds` counts down the same way while the results show (D13). Unverified in game |
| `prompts` | table | `accept`, `back`, `option`, `toggle`, `reveal`: `true` (the game's text), a text, or `false`. Default: `accept = true`, `reveal = true`, the rest off |

The game's own texts, labels and their fallbacks are read while the app runs (its text block
loads with it), so a label default never shows blank.

## Actions

The results' prompts are actions. `onAction(action, board, row)` runs first, at once, in the owner's
resource; returning `false` skips what the core does by default:

| Action | Default |
| --- | --- |
| `accept` | Closes the screen (sound `enter`) |
| `back` | Closes the screen |
| `option` | Nothing |
| `toggle`, `reveal` | Shows or hides the list over the results |
| `like`, `dislike` | Keeps the vote (`board:GetVote()`), disables both vote prompts (sound `like` or `dislike`) |
| `replaced` | Another board took the datastore; this one is gone |
| `closed` | The screen closed (after `accept`, `back`, an interrupt, `board:Close()`) |
| `focus` | The cursor moved; `row` is the id of the row it moved to |

The handler can't wait; slow work goes in a thread. Its errors are printed with the resource's
name.

## The cursor

The UI files give the rows no focus: `leaderboard_list_item` binds only `Background.Alpha` to
`isHighlighted` (10, highlighted 20), and `SV_Leaderboard` is a `navigable` scroll view the
input contexts (`MIDGAME_LEADERBOARD`, `POSTMATCH_LEADERBOARD`) scroll with
`INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD`. Red Dead Online's scoreboards still move a
highlighted row with the controls, so its scripts move `isHighlighted`. With `cursor = true` the
core does: while the standings show, or the results with the list revealed,
`Config.cursorControls` (the axis `INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD`, which the input
contexts read and the arrow keys drive on PC, down positive; the frontend arrow keys as presses;
each turned off while read) move the highlight one player row a press,
stopping at the ends and skipping team and blank rows; only the cursor's row is highlighted,
each move plays `Config.sounds.move` and tells `onAction` `"focus"` with the row's id. The cursor
starts on the first `highlighted` row (else the first player) and moves on when its row goes.
The mini leaderboard still follows `highlighted`. Which keys, sound and scroll the game uses is
open (see [Open questions](#open-questions)).

The mouse wheel doesn't move the cursor: while the `leaderboards` app runs, the wheel reads on no
control and sends no `ITEM_SELECTED` event. Events of other kinds were dropped without a trace
then; `native_leaderboard_trace 1` now prints them ("an event it doesn't handle"), which would
show a scroll event if the app sends one. The input probe (`native_leaderboard_input_probe
1`) read every wheel-mapped control of the PC `default.meta` (the scoreboard scroll, the frontend
and game-menu scroll, document and cursor scroll, weapon select, scope zoom, the weapon wheel's
alternate slot keys), just pressed, released and normal, enabled and disabled, on pads 0 and 2:
a Down arrow read `INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD` (disabled just pressed, normal 1.0),
wheel notches read nothing, and `native_leaderboard_trace 1` printed nothing for them (in game,
12-02).
The app's input context also sets the `MidGameOnlineLeaderboardOverride` action context
(`settings.meta`), which disallows `INPUT_NEXT_WEAPON` / `INPUT_PREV_WEAPON`. While a cursor can
move, `Config.cursorBlocks` turns off the weapon wheel and what the wheel does on foot: weapon
switching, the scope's zoom (`INPUT_SNIPER_ZOOM`, `_IN_ONLY`, `_OUT_ONLY`), `INPUT_IRON_SIGHT`
and the weapon wheel's alternate slot keys.

## The mini leaderboard

`mini = true` shows the mini leaderboard in the HUD while the board exists and no screen is open:
the leader, then the three player rows around the highlighted row (or rows 2-4 when it is among
them). `mini = { column = n }` picks the stat column it shows (the first by default). It uses the
board's player rows; teams and blanks are skipped.

## Holding to look

`hold = true` opens the standings while the player holds `Config.holdControl`
(`INPUT_SELECT_RADAR_MODE` by default, as the game's own standings use) and closes them on release, as Red Dead Online does during
a match. Holding does nothing while a screen is open or an interrupt applies. While held open,
the standings set the input context the game's `short_update` script sets for its own standings
(`ONLINELEADERBOARDOVERRIDE`, slot 5), which keeps the key readable while the app runs.

The game shows its own standings from `short_update` while `INPUT_SELECT_RADAR_MODE` is held (the
radar's page prompts, with `INPUT_REVEAL_HUD` for the mini leaderboard), and the match scripts
launch and close the `leaderboards` app from that, with no pause menu blocking: the standings
only show while the key is held. The end-of-match flow (`net_ugc_end_flow`), which shows the
leaderboard from a script, turns `INPUT_MAP`, `INPUT_OPEN_SATCHEL_MENU` and
`INPUT_OPEN_WHEEL_MENU` off every frame and closes the `PAUSE_MENU` app at once whenever it runs.
Screens a script opened do the same here (`Config.blockedControls`).

## The board object

| Method | Does |
| --- | --- |
| `board:Update(parts)` | Merges any keys of the definition; `rows` replaces every row, `results` merges by key, a part set to `false` clears it |
| `board:Set(part, value)`, `board:Set(table)`, `board:Set<Part>(value)` | The same as `board:Update` for one part or several (U12) |
| `board:Get(part)`, `board:Get<Part>()` | A copy of one part as the board has it |
| `board:SetRows(rows)` | Replaces the rows |
| `board:SetRow(id, patch)` | Merges keys into one row; `false` removes it |
| `board:Open(screen, options?)` | Shows `"standings"` (default) or `"results"`; `options.interrupts` over the board's. Returns ok, reason (`"open"`, `"busy"`, `"disabled"`, `"replaced"`, an interrupt) |
| `board:Close()` | Closes the screen, keeping the board |
| `board:Reveal(shown)` | Shows or hides the list over the results |
| `board:GetVote()` | `"like"`, `"dislike"` or nil |
| `board:IsOpen()` | Whether one of its screens is open, and which |
| `board:Remove()` | Closes the screen, hides the mini leaderboard and clears the datastore |
| `NativeLeaderboard.Remove()` | Removes this resource's board |
| `NativeLeaderboard.IsOpen()` | Whether any board's screen is open, and which |

A board that was replaced or removed does nothing and returns `false`.

## Events

Local client events any resource can hear: `native-leaderboard:opened` (screen, owner),
`native-leaderboard:closed` (screen, reason, owner), `native-leaderboard:action` (action, owner).

## Config and debug

`native-leaderboard/config.lua` lists the resource's settings and the library's (as every suite
resource does): `holdControl`, `dimmedAlpha`, `sounds`, plus `slowWarningMs`, `watchIntervalMs`,
`launchWaitMs`, `units` and `interrupts`. The board's screens are part of a match, so the
interrupts are mostly off: `pause`, `app` and `fade` (close) are on.

`/native_leaderboard state` prints the board's owner, rows, which screen is open and the mini
leaderboard. `setr native_leaderboard_debug 1` turns on the warnings.

## Core design

- `client/api.lua` (in the consumer): the `NativeLeaderboard` table and board objects; keeps
  `onAction` by board id and registers a dispatcher (`NativeLib.Consumers`).
- `client/state.lua`: the board: owner, id, parts; checks and merges definitions.
- `client/render.lua`: writes the datastore. Each row has its own container under
  `PostMatchAndLeaderboard` (`LeaderboardListItem_<slot>`, as the game names them), kept while
  the row exists; the list is cleared and filled again only when the sequence of row containers
  changes.
- `client/screen.lua`: the app (open, close, its events, sounds, interrupts), the hold key and
  the mini leaderboard's HUD context.
- `client/bridge.lua`: the exports and forgetting a stopped resource's board.

## Not in this resource

- A server API (`ShowFor` and friends). Matches are run by the consumer, which already has its own
  net events; a consumer sends its board to its clients and calls the client API there.
- Player avatars from ped headshots. A row takes any texture; headshots can follow once they are
  tested in RedM.
- Sorting rows or computing positions and team totals.

## In-game answers

Round 1 (LB1-LB35) and round 2 (LB36-LB38), 2026-10-28:

- The standings show without the MP HUD scripts, as an overlay over the middle of the screen
  (LB2). Eight rows, ranks, crown and headset icons, avatars (`TEMP_PEDSHOT` works), rank
  badges, player colors, sounds and team rows all show (LB3-LB12). The list doesn't scroll
  (LB10). The player can still move and fight (LB11).
- The first column (`Stat0`) shows no title: the game's matches put award titles there
  ("Cautious"). The example now puts an award text there and its numbers in the next columns
  (LB1, LB4).
- The pause menu closed the standings, but the game opened them again once it closed, and the UI
  was stuck (LB13). The library's app session now closes a closed app again when it runs on after
  the pause menu.
- Holding `INPUT_MULTIPLAYER_INFO` (Left Alt) opened the standings, which closed a frame later as
  "released" (LB20, LB38): a held keyboard key reads pressed only now and then. The hold now
  latches across those gaps.
- The mini leaderboard shows, follows the scores, hides with the pause menu (LB16-LB19, LB24).
- Results: the rewards show only with the details (LB25). The prompts, in order: like (Z / LT
  held), dislike (X / RT held), Scoreboard (Left Alt / D-pad down), Details (F / Y), Play Again
  (Space / X), Proceed (Enter / A) (LB27). There is no Back prompt, and Esc does nothing
  (LB34, LB37). The results stay open (LB36).

Round 3 (LB39-LB45, 2026-10-29):

- The award column and the mini leaderboard's score show as built (LB43-LB45).
- The hold key still didn't work well, and holding it also opens the game's radar display switch
  (LB39-LB41). The standings now turn `Config.holdBlocks` (`INPUT_HUD_SPECIAL`) off while they
  are held open, and `/test_leaderboard keys` prints how both keys read while held, for round 4.
- Standings opened by a script stayed stuck after the pause menu (LB42): the pause menu stopped
  the app itself, so the session ended as "game" and didn't follow it. The app session now follows
  an app that stopped under the pause menu as one it closed, and closes it when it runs again.

Round 4 (LB46-LB50, 2026-10-29):

- Outside the standings, the hold key reads steadily pressed on a keyboard and a controller
  (LB46, LB47; Left Alt reads `INPUT_HUD_SPECIAL` about 200 ms before `INPUT_MULTIPLAYER_INFO`).
  Held with `live`, the standings open and close a second or two later as "released" while the
  key is still down, and the radar switch still shows (LB48). Round 5 runs the probe while the
  standings are open.
- The pause menu still left the standings on screen (LB49): the session followed the app, but
  stopped as soon as the pause menu closed, before the game ran the app again. It now waits two
  seconds after the pause menu for that.
- The standings have no Back, and Esc opened the pause menu (LB50). Backspace, Esc and the
  controller's Back (`Config.closeControls`) now close them, as `"back"`.

Round 5 (LB51-LB54, 2026-10-29):

- Once the standings open, both keys read released about 100 ms later while still held, so the
  standings closed as "released" (LB51): the app's input context turns them off. The game's
  `short_update` sets `ONLINELEADERBOARDOVERRIDE` every frame its standings show; the standings
  now set it too, and the probe also prints `INPUT_SELECT_RADAR_MODE`, `INPUT_REVEAL_HUD` and the
  context.
- Backspace and Esc close the standings as `"back"` (LB52, LB53).
- After the pause menu the standings still came back stuck, as "game", and the game never ran the
  app again (LB54). The game's scripts let the pause menu be and launch the app again after it
  while their standings are wanted, so standings a script opened now open again once the pause
  menu closed and the session stopped following the app.

Round 6 (LB55-LB57, 2026-10-29):

- The context didn't keep `INPUT_MULTIPLAYER_INFO` held (LB55), but the probe showed
  `INPUT_SELECT_RADAR_MODE`, the control the game's own standings read, staying held the whole
  time the standings were open and reading released only when the key was let go (LB56). It is
  now `Config.holdControl`.
- Reopening after the pause menu failed with "attempt to call a nil value (method 'IsClosing')"
  every check (LB57): the running native-lib was older than the leaderboard. Retest with both
  copied and restarted.

Round 7 (LB58-LB59, 2026-10-29):

- The hold key works on `INPUT_SELECT_RADAR_MODE` (LB58).
- After the pause menu, the standings stayed on screen and the game refused to launch them again
  ("busy", LB59). The game's end-of-match flow never lets the pause menu stay over its
  leaderboard: it closes the pause menu's app at once every frame and turns the map's key off.
  Screens a script opened now do the same, and the reopen after the pause menu is gone.

Round 8 (LB60, 2026-10-29): the pause menu and the map stay closed over script-opened standings,
which stay up; Esc closes them. The key probe `/test_leaderboard` is removed.

## Open questions

1. Answered: the standings show without the MP HUD scripts (LB2).
2. Answered: the key also holds the radar's display switch (LB41); the game's standings read `INPUT_SELECT_RADAR_MODE` on it (LB56).
3. Answered: `TEMP_PEDSHOT` shows as the avatar (LB6).
4. Answered: the mini leaderboard shows outside the match HUD (LB16, LB24).
5. Does the results timer show and count (D13)? `/leaderboard_example results`: "Next match in"
   over "00:30" at the top right of the results screen, counting down to "00:00".
6. Needs scripts (research when the game is closed): how the match scripts move the scoreboard's
   highlight (wrap or stop), the sound they play, whether the list scrolls to the highlighted
   row, and what selecting a row does (a player's details?). Answered: on keyboard and mouse
   `INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD` is the arrow keys (and the wheel, which a script
   can't read while the app runs), down positive. In game: `/leaderboard_example showdown` or
   `teams`, the arrow keys move the highlight and print "The cursor moved to row N."
