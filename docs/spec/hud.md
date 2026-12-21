# native-hud

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Still to
test: the parts added later, in [testing/match-screens.md](../testing/match-screens.md),
[testing/countdown-circle.md](../testing/countdown-circle.md),
[testing/bait-counter.md](../testing/bait-counter.md) (round 2),
[testing/capitale.md](../testing/capitale.md), [testing/score-stack.md](../testing/score-stack.md).
Open points are under [Open questions](#open-questions).

`native-hud` shows the game's multiplayer match HUD, the "central info" block at the top center
of the screen: a timer, team scores, a tug bar, round meters with icons, player avatars, the
3-2-1 countdown and the wrong-way warning, plus the two label & value lines in the top right
corner (`helperTextfields`). Red Dead Online uses it for races, showdowns, free roam
events and missions. Any resource can show it, with the same rules as the shop: no NUI, only the
game's own UI files and natives.

`Senexis/RedM-Native-MP-Hud` is reference only, as v1 is for the shop: nothing carries over but
the game's natives and names. Everything below was read from the game's UI files
(`scoretimer_preloader_flow`, `mp_hud/*` scenes, `hud/mp/*` and `core/*` widgets) and the
decompiled MP scripts that drive it (`fm_race_controller`, the `fme_*` free roam events).

## Contents

1. [At a glance](#at-a-glance)
2. [Concepts](#concepts)
3. [Layouts](#layouts)
4. [The HUD definition](#the-hud-definition)
5. [Timer](#timer)
6. [Scores](#scores)
7. [Tug bar](#tug-bar)
8. [Meters and avatars](#meters-and-avatars)
9. [Countdown and wrong way](#countdown-and-wrong-way)
10. [Corner lines](#corner-lines)
11. [Countdown circle](#countdown-circle)
12. [Capitale counter](#capitale-counter)
13. [Match screens](#match-screens)
14. [Score stack](#score-stack)
15. [Bait counter](#bait-counter)
16. [The HUD object](#the-hud-object)
17. [Who owns the HUD](#who-owns-the-hud)
18. [Events](#events)
19. [Config and debug](#config-and-debug)
20. [Core design](#core-design)
21. [The game's data](#the-games-data)
22. [What the old resource got wrong](#what-the-old-resource-got-wrong)
23. [Not in this resource](#not-in-this-resource)
24. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-hud"
client_script "@native-hud/client/api.lua"
```

```lua
local hud = NativeHud.Show({
    layout = "timerScores",
    timer = { countdownMs = 5 * 60 * 1000, lowBelowMs = 30 * 1000 },
    scores = {
        left = { value = 0, color = "COLOR_BLUE" },
        right = { value = 0, color = "COLOR_RED" },
    },
    onTimerEnd = function()
        TriggerServerEvent("match:timeUp")
    end,
})

hud:PlayCountdown()
hud:SetScore("left", 1)
hud:Hide()
```

## Concepts

- **The HUD** is one block of the game's screen: there is one central info scene, so there is
  one HUD at a time. Showing a new one replaces the one before (see
  [Who owns the HUD](#who-owns-the-hud)).
- **A layout** is one of the game's 16 entry points of `scoretimer_preloader_flow`. Each decides
  which parts exist and where they sit; parts a layout doesn't have are ignored.
- **Parts** are the timer, the scores, the tug bar, meters, avatars, the 3-2-1 countdown and the
  wrong-way warning. Each part is a plain table in the definition; leaving a part out hides it.
- **Updates merge.** `hud:Update(parts)` changes only the keys it names; everything else stays.
  The core writes only fields whose value changed, so an update that changes nothing costs
  nothing, and nothing is written every frame.
- **The core runs timers.** A counting timer is ticked by `native-hud` itself, so a consumer never
  calls into it every frame or every second.

## Layouts

Every layout shows inside the game's central info scene (`mp_hud/central_info_scene`, under
`HUDManager...PAN_ScoreTimerHost`). "Meters" are the round meters with an icon; their numbers are
the meter indexes the layout shows (1-based in the API, `meter0`.. in the game).

| `layout` | Game entry point | Timer | Scores | Tug | Meters | Avatars | Countdown | Wrong way |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `timer` | `cTimer` | yes | | | | | yes | |
| `fractionTimer` | `fTimer` | yes | | | | | | |
| `timerScores` | `cTimerAndScores` | yes | yes | | | | yes | |
| `raceTimer` | `msTimer_and_scores` | yes | yes | | 1 | | yes | yes |
| `timerOneMeter` | `cTimer_and_one_meter` | yes | | | 1 | | | |
| `timerThreeMeters` | `cTimer_and_two_meters` | yes | | | 1-3 | | yes | |
| `timerFourMeters` | `cTimer_and_four_meters` | yes | | | 1-4 | | | |
| `timerSevenMeters` | `cTimer_and_meters` | yes | | | 1-7 | | | |
| `timerEightMeters` | `cTimer_and_eight_meters` | yes | | | 1-8 | | | |
| `timerTenMeters` | `cTimer_two_meters_plus_eight_meters` | yes | | | 1-10 | | | |
| `timerScoresMeters` | `cTimer_Scores_and_meters` | yes | yes | | 1-5 | | | |
| `fractionTimerScoresMeter` | `fTimer_scores_and_a_meter` | yes | yes | | 1 | | | |
| `timerAvatars` | `cTimer_and_avatars` | yes | | | 1-2 | 1-6 | | |
| `timerTug` | `cTimer_and_fistingMeter` | yes | | yes | | | | |
| `timerScoresTug` | `cTimer_scores_and_fistingMeter` | yes | yes | yes | | | | |
| `fiveMeters` | `four_meters` | | | | 1-5 | | | |

Notes:

- The game names are kept in the table so a reader can find the files; our names say what a
  layout shows. `four_meters` really holds five meters, and `cTimer_and_two_meters` three.
- `fractionTimer` and `raceTimer` are the same timer widget as `timer`; "fraction" and "ms" are
  only how the game's scripts format the text. Our timers pick their precision with `decimals`
  on any layout.
- In `timerThreeMeters` meter 3 sits apart from meters 1 and 2 (it is outside the timer row);
  in `timerTenMeters` meters 1 and 2 flank the timer and 3-10 are a row below; in `timerAvatars`
  avatars 1-3 are left of the timer and 4-6 right, with meters 1 and 2 next to the timer.
- `timerSevenMeters` (`cTimer_and_meters`) is the one entry point the old resource missed.

`NativeHud.GetLayouts()` returns the list with each layout's parts, so a demo or tool never
copies the table.

## The HUD definition

| Key | Type | Meaning |
| --- | --- | --- |
| `layout` | string | one of the [layouts](#layouts); left out, the HUD shows only the [corner lines](#corner-lines) |
| `timer` | table | the [timer](#timer) |
| `message` | table or string | a message in the timer's place: `{ text, low }` (see [Timer](#timer)) |
| `scores` | table | `{ left = side, right = side }` (see [Scores](#scores)) |
| `tug` | table | the [tug bar](#tug-bar) |
| `meters` | table | `{ [index] = meter }` (see [Meters and avatars](#meters-and-avatars)) |
| `avatars` | table | `{ [index] = avatar }` |
| `wrongWay` | boolean | shows the wrong-way warning |
| `corner` | table | `{ [1] = line, [2] = line }` (see [Corner lines](#corner-lines)) |
| `splash` | table or text | the countdown splash: `{ text }` (see [Match screens](#match-screens)) |
| `transition` | table | a transition screen: `{ screen, ... }` |
| `corona` | table | the corona title card: `{ gameMode, playerCount }` |
| `onTimerEnd` | function | called once when a counting-down timer reaches zero |

`NativeHud.Show(definition)` checks the definition (unknown layout, a part the layout doesn't
have, a meter index past the layout's count, values out of range) and prints one warning per
problem in debug mode, like the shop's validation; the HUD still shows what it can.

## Timer

Bound fields: `timerString`, `isTimerLow` (red when true), `timerMessageString`,
`isTimerMessageLow`, all on `centralInfoDatastore`. The timer widget shows only when the HUD's
`isVisible` is true, which the core sets for every layout.

```lua
timer = { text = "LAP 2/3" }                          -- fixed text, shown as is
timer = { countdownMs = 300000, lowBelowMs = 30000 }  -- counts down from now
timer = { endsAt = serverEndTime, clock = "network" } -- counts down to a moment
timer = { countUp = true }                            -- counts up from now (a stopwatch)
timer = { countUp = true, startsAt = raceStart, clock = "network", decimals = 2 }
```

| Key | Type | Meaning |
| --- | --- | --- |
| `text` | text | fixed text, shown as is: a string, a number, or `NativeHud.GetGameText(key)` |
| `countdownMs` | number | counts down from this many ms, starting now |
| `endsAt` | number | counts down to this time (ms on `clock`) |
| `countUp` | boolean | counts up |
| `startsAt` | number | with `countUp`, counts from this time instead of now |
| `clock` | `"game"` or `"network"` | `"game"` (default) is `GetGameTimer()`; `"network"` is `GetNetworkTime()`, the same on every client, for timers a server hands out |
| `decimals` | 0-3 | digits after the seconds: 0 `4:05`, 1 `4:05.3`, 2 `4:05.31`, 3 `4:05.312` |
| `lowBelowMs` | number | the timer turns red at or under this many ms left (counting down only) |
| `low` | boolean | red now, for fixed text or by hand |
| `paused` | boolean | stops counting and keeps the time shown; `false` carries on from there |

Formatting: minutes and seconds (`m:ss`), with hours (`h:mm:ss`) from one hour, through
`NativeLib.Format.Timer(seconds, decimals)`, so the decimal separator follows the player's
language. Counting down, whole seconds round up (a five-minute timer starts at `5:00` and reads
`0:00` only at the end). A countdown stops at `0:00`, calls `onTimerEnd` once and stays there
until changed.

The core only rewrites `timerString` when the shown text changes: once a second at `decimals = 0`,
every frame only at `decimals` 2-3 (that is what the race HUD does too).

**Message.** `message = "Capture the flag"` or `{ text = "Overtime", low = true }` fills the
timer's place; `message = false` clears it. The two sit in the same place and overlap, so they
never show together: while a message shows, the timer's text is left empty, as the game's race
scripts do (they write `timerMessageString` and empty `timerString`, and the other way round).
The timer keeps counting under the message, `onTimerEnd` still fires, and the timer shows again
once the message clears. A game bug shows the other line again unless it is written empty each time one is
set, so whenever the core writes the timer's text it first writes `timerMessageString` empty, and
the other way round, even when that field is empty already (Senexis, from in-game testing).

## Scores

```lua
scores = {
    left = { value = 3, color = "COLOR_BLUE", textColor = "COLOR_WHITE" },
    right = { value = 1, color = "COLOR_RED" },
}
```

| Key | Type | Meaning |
| --- | --- | --- |
| `value` | number or string | the score; numbers go through `NativeLib.Format.Number` |
| `color` | color | the badge behind the score (default `COLOR_BLUE` left, `COLOR_RED` right, as the game) |
| `textColor` | color | the score's text (default `COLOR_BLACK`, as the game) |

A side left out is hidden (`score.leftScoreVisible` / `rightScoreVisible`), so a solo mode can
show one score. Colors are names from the game's palette (`"COLOR_BLUE"`, `"COLOR_NET_PLAYER4"`,
...; `NativeLib.Enums.Colors`) or their hashes; the core writes them as hashes, as the game does.

## Tug bar

The game's "fisting meter": two bars that meet in the middle, used for tug-of-war modes and fist
fights. The API name says what it looks like.

```lua
tug = {
    left = { value = 60, color = "COLOR_BLUE" },
    right = { value = 40, color = "COLOR_RED" },
}
```

| Key | Type | Meaning |
| --- | --- | --- |
| `left.value`, `right.value` | 0-100 | each side's fill |
| `left.color`, `right.color` | color | each side's color (default blue and red) |

## Meters and avatars

A meter is a round ring with an icon inside (`meter_with_icon`: `circular_meter` +
`dynamic_icon` + `meter_pulse_element`). An avatar is the same icon without the ring
(`dynamic_icon`), used for players.

```lua
meters = {
    [1] = { value = 0.75, color = "COLOR_YELLOW", icon = { "blips_mp", "blip_mp_base" }, text = "3" },
    [2] = { icon = { "scoretimer_textures", "SCORETIMER_GENERIC_TICK" }, dimmed = true },
}
avatars = {
    [1] = { icon = { "generic_textures", "TEMP_PEDSHOT" }, overlay = true }, -- crossed out
}
```

| Key | Meters | Avatars | Field | Meaning |
| --- | --- | --- | --- | --- |
| `value` | yes | | `meterValue`, `meterVisible` | ring fill 0-1; no `value` hides the ring and keeps the icon |
| `color` | yes | | `meterColor` | ring color (default `COLOR_PURE_WHITE`) |
| `thirds` | yes | | `meterThirdsVisible` | splits the ring into thirds |
| `dimmed` | yes | | `enabled` (int) | the whole meter at 30% |
| `icon` | yes | yes | `txd`, `txn` | `{ dictionary, texture }` |
| `iconColor` | yes | yes | `imgColor` | icon tint (default `COLOR_PURE_WHITE`) |
| `iconDimmed` | yes | yes | `iconEnabled` (int) | the icon at 15% |
| `iconBackground` | yes | yes | `isIconBackgroundVisible` | a disc behind the icon |
| `alternateIcon` | yes | yes | `showAlternateIcons`, `secondaryTxd`, `secondaryTxn` | `{ dictionary, texture }`: the icon swaps back and forth with this one |
| `alternateIconColor` | yes | yes | `secondaryImgColor` | its tint |
| `overlay` | yes | yes | `overlayVisible`, `overlayTxd`, `overlayTxn` | `true` draws the game's cross (`scoretimer_textures`, `SCORETIMER_GENERIC_CROSS`) over the icon; `{ dictionary, texture }` draws another |
| `overlayColor` | yes | yes | `overlayColor` | its tint (default: the meter's `color`, as the game) |
| `text` | yes | yes | `text` | a short text in the icon's place (any text, as the timer's); it overlaps the icon, so it shows only when there is no `icon` or `alternateIcon` |
| `blink` | yes | yes | `showBlinkIcon` | the icon and text blink while true |
| `pulse` | yes | | `showPulse` | see `hud:Pulse` below |

A meter or avatar left out (or `false`) is hidden. Texture dictionaries load before the HUD shows
or the field is written (`NativeLib.Bind.WaitForDicts`), as the shop does for menus; a dictionary
that doesn't exist is a debug warning and the icon is left empty.

## Countdown and wrong way

- **3-2-1 countdown** (`hud/mp/generic/3_2_1_countdown`): an animation that plays when
  `countDownTimer.isVisible` turns true. `hud:PlayCountdown()` sets it, waits for the animation and
  clears it, so it can play again. Only the layouts marked "Countdown" have it.
- **Wrong way** (`raceTimer` only): `wrongWay = true` shows the pulsing warning
  (`wrongWay.isVisible`) until set false.

## Corner lines

The top right corner of the HUD screen (`hud/hud` `HUDManager`, `STACK_TopRightCorner`) instances
the `hud_helper_text` widget twice: a small `TXT_Label` and a big `TXT_Value` beside it, bound
to `helperTextfields.rawLabel0`/`rawValue0` and `rawLabel1`/`rawValue1` (`RawText`). The widget
has the `HUD_VISIBILITY_SLOT_HELPER_TEXT` visibility slot, so the game hides it where it hides
other HUD parts. Red Dead Online's deathmatch, race and mission controllers add the container in
the same function as `centralInfoDatastore` and write the two leading players' names and scores
there (`fm_deathmatch_controller`); story mode's Sharp Shooter writes "Arthur"/"Opponent" and the
two scores, with `HUD_CTX_SHARP_SHOOTER_EVENT` on and no central block.

```lua
corner = {
    { label = "Arthur", value = 3 },
    { label = "Opponent", value = 1 },
}
```

| Key | Field | Meaning |
| --- | --- | --- |
| `label` | `rawLabelN` | the small text (any text, as the timer's) |
| `value` | `rawValueN` | the big text; a number shows as a number |

- It is not part of the central flow block, so every layout can show it, and a HUD without a
  `layout` shows only the corner: the core enters no flow block and keeps `Config.hudContext` on
  while the HUD shows. `hud:SetLayout(false)` takes the central block away and keeps the corner.
- A line left out or `false` writes both strings empty, as the game's scripts clear them. Only two
  lines exist; index 3 and up is a debug warning.
- It is still the one HUD: a corner-only HUD replaces another resource's HUD, and hiding it
  empties the corner.

## Countdown circle

Added 2026-10-31 from the UI files and scripts; seen in-game in rounds 1 and 2 (2026-11-29, see the
in-game results below). The test set is [countdown-circle.md](../testing/countdown-circle.md).

`mp_hud_generic_root` (`MV_MpHudGeneric`, the generic MP HUD scene that also holds the playstyle
icon and the trader and moonshine panels) has `GRD_Countdown`: a 3 by 3 grid whose middle cell
holds `countdownCircle` (`generic_textures_tu` / `CIRCLE`, 116 px) under `TXTCountdownNumber`
(`$Font5`, size 200, black, one line). The grid starts hidden.

| Field | Type | Binding |
| --- | --- | --- |
| `MPCountdown.showTimer` | bool | the grid's `Visible` |
| `MPCountdown.Timer` | string | the number's `RawText` |

No flow block or state machine: the scene is up whenever the MP HUD is. The free roam events
(`fme_*`), `net_impromptu_race_online`, `net_in_world_deathmatch`, `pv_hunt_the_posse` and
`net_fetch` add the container with `Timer` (`FME_COUNTDOWN`, `~1~`, with the seconds left) and
`showTimer = true` when a player leaves the area, write the seconds (or `GEIRON_RACE_GO`, "GO",
under 1) each second (that label is only in the `geironmp` text database, which the game loads for
those missions; outside them it reads as "", so a resource writes its own "GO"), and play a frontend sound with the time. On the first frame they also enable
`HUD_CTX_MP_OUT_OF_AREA_BOUNDS` and play an area post effect; both are gameplay and stay with the
consumer. `fm_race_controller` adds `showTimer = false` and `Timer = ""` with its central block.

The `circle` part: `circle = { text }`, or the text alone; `hud:SetCircle(text)`, `nil` takes it
off. Setting the part writes `showTimer = true`; clearing it (or hiding the HUD) writes `false`
and empties `Timer`. Neither field is written by a HUD that never set the circle. The circle and
the splash share `Timer`: while both are set the splash's text is written (a debug warning says
so once), and the circle's text comes back when the splash is cleared.

A game text whose label has no text loaded (the game gives back "" or "NULL", as for a label of a
mission's own text database) shows its key instead of an empty field, in every HUD part, with a
debug warning once per label.

## Capitale counter

Added 2026-10-31. The generic MP HUD screen (`hud/mp_hud_generic_root`, grid `GRD_DlcUi`) has
`STACK_Capityale`: a fixed `IMG_Icon` (`inventory_items_mp` / `PROVISION_CAPITALE`, no binding)
and `TXT_Capitale`, whose `RawText` binds to `ScriptDatastoreRoot.capitaleHudValue`, a string at
the datastore's root. The stack has the `HUD_VISIBILITY_SLOT_CAPITALE` visibility slot. The only
script that writes it is the outlaw missions menu (`net_gun_for_hire_offline` `func_730`
and its menu's state switch): it adds the field once with `_DATABINDING_ADD_DATA_STRING_FROM_PATH("",
"capitaleHudValue", ...)`, writes it in place with `_DATABINDING_WRITE_DATA_STRING`, and turns
`HUD_CTX_MP_OUTLAW_MISSIONS_MENU` on while the counter should show. Its text is
`GFH_MISSION_MENU__LEGENDARY_OUTLAW_CAPITALE_HUD_CTX_STRING` ("~1~/~2~"): the capitale held and
the most a posse can hold.

```lua
capitale = { text = "3/10" } -- or capitale = "3/10"
hud:SetCapitale("4/10")
hud:SetCapitale(nil)
```

| Key | Field | Meaning |
| --- | --- | --- |
| `text` | `capitaleHudValue` | the text beside the icon (any text, as the timer's) |

- The text is the one binding, so it is the one key: the consumer counts the capitale and builds
  the text (UI-only rule). The icon can't change.
- Like the corner, it shows with any layout or none. The core adds the field the first time the
  part is set, writes it in place after, writes it empty when the part goes, and keeps
  `Config.capitaleContext` (default `HUD_CTX_MP_OUTLAW_MISSIONS_MENU`) on only while the part is
  set. It requests `inventory_items_mp` while the counter shows.
- It is still the one HUD: another resource's HUD replaces it, and hiding the HUD takes it off.
- Test set: [docs/testing/capitale.md](../testing/capitale.md) (CP1-CP9). Seen in game (capitale-1, 2026-11-29); CP5 and CP9 still open.

## Match screens

Added 2026-10-31. Three screens Red Dead Online shows around a match, each its own flow block,
driven as HUD parts like the corner lines: they show with any layout or none, the one HUD owns
them, and hiding or replacing the HUD takes them off. The splash and the transition screens are seen in-game
([In-game answers](#in-game-answers)); the corona title is still **(unverified)**, read from the UI
files and scripts only. The test set is
[match-screens.md](../testing/match-screens.md) (round 4).

| Part | Flow block (requested as) | Entry point | State machine | Data |
| --- | --- | --- | --- | --- |
| `splash` | `countdown_splash_flow` (`joaat("COUNTDOWN_SPLASH_FLOW")`) | `COUNTDOWN` | `190275865` | `MPCountdown.Timer` |
| `transition` | `transitions_flow` (`1781462046`) | `transition_root`, or `legacy` (then `next`) for match completion | the flow block's handle | `transitionData`, `MPLobbiesTransition` |
| `transition` (lobby screens) | `lobby_transitions_flow` (`joaat("LOBBY/TRANSITIONS/LOBBY_TRANSITIONS_FLOW")`) | `0` (the flow has none) | the flow block's handle | `MPLobbiesTransition`, `MPCountdown.Timer` |
| `corona` | `corona/corona_title_flow` (`joaat("CORONA/CORONA_TITLE_FLOW")`) | `MP_PLAYLIST_SERIES` | `-470163491` | `CoronaTitle` |

Each part has a worker of its own, like the central block's: setting the part requests and
enters the flow block and creates the state machine; clearing it waits for a screen still on its
way in to arrive, exits the machine (each wait up to `Config.exitTimeoutMs`), destroys it, waits
for it to be gone and releases the flow block. Fields are written before the
flow is entered, so the scene reads them when it loads.

### Countdown splash

`lobby/transitions/countdown` inside `lobby/transitions/mp_lobby_transitions`
(`COUNTDOWN_CONTENT`): a white `CIRCLE` (`mp_lobby_textures`, 116 px) with `TXTCountdownNumber`
(font size 200, black) bound to `MPCountdown.Timer` (`RawText`). The scene fixes its place: a
3 x 3 grid with rows 1:3:6, the circle in the middle cell of row 1, so its centre sits about a
quarter of the way down, where the countdown circle sits. No field moves or sizes it. `splash = { text }`, or the text
alone. `mp_intro` and `mp_freemode_tutorial` show it for the out-of-area countdown: they request
the block, enter `COUNTDOWN` (not an entry point in the flow file, which has none), create
`190275865`, and write `UI_L_ONEPAR` with the seconds left each frame. They also write
`centralInfoDatastore.isVisible = true` (unexplained; MS3 checks it) and destroy the machine
when the player is back in the area.

The generic MP HUD's own countdown (`mp_hud_generic_root`, `MPCountdown.showTimer` and `.Timer`)
reads the same `Timer` field. The splash never writes `showTimer`, so that element stays hidden
unless the [countdown circle](#countdown-circle) part is set.

### Transition screens

The transitions flow block has three variants, requested by hash only (`1781462046`,
`-434015292`, `-242590942`; the name `transitions_flow` doesn't hash to any of them). The last two
files are identical; the first lacks the `HUD_CTX_MP_UGC_PLAYER_OUTRO` state (hides the feed
ticker) around the player outro. `net_ugc_intro_flow` uses `1781462046`, the free roam events
(`fme_*`) `-434015292` for their winner screen, and the rest `-242590942`. native-hud uses
`1781462046` since match screens 1 (see [In-game answers](#in-game-answers)): in the other two
the `transition` state's link to the loading card targets `^.code_to_script_loading_screen`,
a path that leaves the state (the other screens' links to it are one level down, where `^.` is
right), and `to_player_outro` lands on `player_outro_state_wrapper`, which reaches the outro
only on `next`. In `1781462046` every link from `transition` names a child directly. The cost:
the feed ticker isn't hidden by the outro's HUD context.

The scripts enter `transition_root` (a `StateDispatchScriptEvent` posting
`UISCRIPTEVENTTYPE_NEW_ACTIVITY` on `LOBBY_TRANSITIONS`), create a state machine named by the
flow block's handle, and request a link: `to_player_intro`, `to_team_intro`, `to_player_outro`,
`to_winner_screen`, `to_mvp_screen` or `to_code_to_script_loading_screen`. Every screen links to
every other, so a new `screen` requests its link from the screen shown. While the machine can't
take a transition the scripts enter the block again; the core does the same while it waits.
`matchCompletion` enters `legacy` instead, the older flow: its state shows the host scene
`lobby/transitions/mp_lobby_transitions` and only its `next` link reaches
`lobby/transitions/match_completion` (drawn into the host's `MATCH_COMPLETION_CONTENT`), so the
core requests `next` once entered.

| Key | Field | Kind | Read by |
| --- | --- | --- | --- |
| `visible` | `transitionData.showTransitionScreen` | bool | every screen's content `Visible`; the winner screen's fade in and out triggers |
| `gamerTag` | `gamerTag` | string | intros, outro, winner, MVP |
| `gamerTagColor` | `gamerTagColor` | int (color hash) | MVP |
| `teamName` | `teamName` | string | intros, winner |
| `teamNameColor` | `teamNameColor` | int (color hash) | intros, winner |
| `mvpTitle` | `mvpTitle` | string | MVP |
| `info[1-4]` | `info0`-`info3` | string | outro (all four), winner (`info0`) |
| `keyPlayers[1-4]` | `nameKeyPlayer0-3`, `colorKeyPlayer0-3`, `styleKeyPlayer0-3` | string, int, string | winner (top right) |
| `largeHeader`, `subHeader`, `body` | same names | string | loading card |
| `completionTitle`, `completionSubtitle` | `MPLobbiesTransition.ScreenTitle`, `.ScreenSubtitle` | string | match completion (both lobby and legacy), game mode card; the ready card reads the title only |
| `modeDescription` | `MPLobbiesTransition.ScreenDescription` | string | game mode card |
| `modeIcon` | `MPLobbiesTransition.ScreenIcon` | string (texture of `mp_lobby_textures`) | game mode card |
| `modeBackground` | `MPLobbiesTransition.ScreenBackgroundTXD`, `.ScreenBackground`, `.ScreenBackgroundVisible` | image; visible = set and its dictionary loaded | game mode card |
| `countdown` | `MPCountdown.Timer` | string | lobby countdown (written only while `screen = "countdown"`; the splash's and the circle's text win) |

All texts are `RawText`. The scripts add the colors with `_DATABINDING_ADD_DATA_INT` and a color
hash (`joaat("COLOR_PURE_WHITE")` by default), so the core writes ints; a missing color is
`COLOR_PURE_WHITE`. `visible` is `true` unless set `false` (U8 default data), and `false` is kept
(not a clear) for this key. No script writes `mvpTitle`, `gamerTagColor` or the key players: the
fields come from the UI files only.

How the free roam events show the winner (`fme_dead_drop` and the rest): request the block,
write `showTransitionScreen = false`, enter and create, write `gamerTag = "Winner"`
(`FME_SHARD_OUTRO_TITLE_WINNER`), `teamName` = the winner, `info0` = the result and
`teamNameColor`, freeze the frame with a photo postfx, write `showTransitionScreen = true` once
the postfx's event fires (4 s at most), then request `to_winner_screen`, and about 5 s later
destroy the machine and release the block. So the scripts turn the text on before they take the
link, and native-hud takes the link as soon as the flow is entered (MS15 compares both orders). `net_ugc_intro_flow` shows the loading card while the job loads and the player
or team intro after its intro scene.

### Lobby transition screens

Added 2026-12-01 (plan item D16). `lobby/transitions/lobby_transitions_flow` is the only flow
block that loads `game_mode_transition` and `mp_lobby_ready`. It has no entry points and no
exit link of its own:

- Root `resource_loader` loads `lobby/transitions/match_completion`, `game_mode_transition`,
  `mp_lobby_ready`, `countdown`, `mp_lobby_transitions` and `mp_lobby_textures`; `next` goes to
  `load_host`.
- `load_host` shows the host scene `lobby/transitions/mp_lobby_transitions`
  (`mp_lobby_transition`: four content slots) and links `to_match_completion`,
  `to_game_mode_transition`, `to_mp_lobby_ready` and `to_countdown`.
- Its four children each link to the other three by the same keys (`^.<sibling>`), and each has
  `HideSceneOnFocusLost`.

| `screen` | State | Scene (host slot) | Bound fields | Fixed content |
| --- | --- | --- | --- | --- |
| `gameMode` | `game_mode_transition` | `lobby/transitions/game_mode_transition` (`GAME_MODE_CONTENT`) | `BackgroundImage`: `TextureDictionary` ← `ScreenBackgroundTXD`, `Texture` ← `ScreenBackground`, `Visible` ← `ScreenBackgroundVisible` (full-screen fill, depth 10); `TXTgameMode` (`EXTRA_LARGE_HEADER`) ← `ScreenTitle`; `TXTMapName` (`SUB_HEADER`) ← `ScreenSubtitle`; `TXTGameModeStrap` (`BODY`, one line, white) ← `ScreenDescription`; `IMGGameType` (256 px, bottom right, `mp_lobby_textures`) `Texture` ← `ScreenIcon` | texts stacked at the bottom left of the safe frame |
| `ready` | `mp_lobby_ready` | `lobby/transitions/mp_lobby_ready` (`READY_CONTENT`) | `TXTgameMode` ← `ScreenTitle` | `INK_SPLASH_1024x256` behind it; `TXTMapName` (font size 125, `$title`) has an empty `RawText` and no binding |
| `countdown` | `countdown` | `lobby/transitions/countdown` (`COUNTDOWN_CONTENT`) | `TXTCountdownNumber` ← `MPCountdown.Timer` | the splash's white `CIRCLE` |
| `lobbyCompletion` | `match_completion` | `lobby/transitions/match_completion` (`MATCH_COMPLETION_CONTENT`) | `TXTgameMode` ← `ScreenTitle`, `TXTMapName` ← `ScreenSubtitle` | `INK_SPLASH_02_1024x256`; the same scene as `matchCompletion` |

All bound fields are `PATH_ABSOLUTE` under `ScriptDatastoreRoot`, every text `RawText`; none of
these scenes reads `transitionData.showTransitionScreen`, so `visible` doesn't apply to them.
`match_completion_flow` is a one-screen copy (root → `load_host` → `next` → `match_completion`).

Draw order follows `Depth` (higher on top: the ready card puts its splash at 10, the title at 20
and the map line at 30). On the game mode card the background is at 10, the icon at 70 and the
three texts have none, so a visible background hides the texts and leaves only the icon: in game
(2026-12-01) `SCOREBOARD_BG_1A` showed as a blank paper card with the gold icon. In game (2026-12-04) `.ScreenBackgroundVisible` shows and hides it, and a texture missing from a loaded dictionary still reports visible and draws nothing; `pm_background` / `PAUSE_BACKGROUND` is a near-black card. The demo puts it on 2.5 s into the card, after the texts. The ready card's map line is empty in the scene itself, so its splash
shows only the title. On the ready and match completion cards the ink splash is fixed
decoration (1224 x 256, filling the right third above the bottom 12%), and the title (black,
right-aligned to 85% of the width) and map line (white) are the only texts: no field puts text
on the splash, which shows bare beside a title that ends before it (seen 2026-12-01).

The core requests the block as `joaat("LOBBY/TRANSITIONS/LOBBY_TRANSITIONS_FLOW")` (the path
form the corona's and the ledger's blocks use), enters it at `0` as native-ledger enters
`ledger_flow` (also without entry points), creates a state machine named by the block's handle,
and requests the screen's link once the machine can take one, counting on the root's and the
host's `next` being taken as the splash's are (the splash shows with no link requested). A new
lobby `screen` requests its link from the screen shown. A transition `screen` takes the lobby
block down and enters the transitions block, and the other way round. `/test_matchscreens next
lobby` requests `next` by hand if the flow stops at the root.

Needs the game's scripts (research when the game is closed): which script requests this block
and under which hash, the entry it passes, its state machine's name, the order and timing of the
four screens in a lobby (game mode card, ready, countdown, completion) and what the scripts
write to `ScreenIcon` and `ScreenBackground*` (texture names); whether the game mode icons are
in `mp_lobby_textures` at all (the demo uses `LEADERBOARD_GOLD`); whether the scripts ever show
the background together with the texts, or only before them.

### Corona title

`corona/corona_title` (`CORONA_TITLE`): `TXT_GameModeText` bound to
`CoronaTitle.GameModeText` (`Text`, so a label key; the core writes a label it makes with
`AddTextEntry`, or the game key of a game text) and `TXT_PlayerCount` bound to
`CoronaTitle.PlayerCountText` (`RawText`). The scene renders to the render target
`s_mpcorona01x` on the model `mp001_s_mpCorona01x` (`uiRenderTargetModelBehavior`), so it shows
on the corona prop in the world, never on the screen. `net_main_offline` loads the flow once,
writes the nearest corona's series as the player comes within 10 m, and places the coronas
through each playlist's IPL. The core doesn't place a prop: the example does.

### API

| Method | Does |
| --- | --- |
| `hud:SetSplash(text)` | shows the splash with a text; nil takes it off |
| `hud:SetTransition(keys)` | merges keys into the transition part; `false` takes it off |
| `hud:SetCorona(keys)` | merges keys into the corona part; `false` takes it off |

`hud:Set("splash", ...)`, `hud:Get("transition")` and the other U12 forms work as for every
part. An unknown `screen`, a list longer than four, or a key a part doesn't take is left out with
a warning.

## Score stack

The rows at the bottom right of the screen: the `mp_score_stack` template that the generic MP
HUD scene (`hud/mp_hud_generic_root`, panel `PAN_MpHudGeneric`, visibility slot
`HUD_VISIBILITY_SLOT_MP_GENERIC_HUD`) instances. It reads:

- `MpHudDataStore.bottomRightStack.isVisible` (bool, false by default) for the whole stack.
- `MpHudDataStore.bottomRightStack.itemCreationList`, a UI item list whose item creator turns
  each entry's template name into a row: `item_two_textfields` (`leftTextfield`,
  `rightTextfield`), `item_text_with_time` (`text`, `time`) and `item_text_with_meter` (`text`,
  `value` 0-1, `trackColor`, `fillColor`), each with `backgroundColor`. Texts are `RawText`,
  colors are hashes. The time row's `time` is bound through a time converter (`StringFormat`
  `HH_MM_SS`, `FullMilliseconds` false), so it takes a number of milliseconds (confirmed in-game:
  `65300` reads `0:01:05`) and shows `H:MM:SS`, without tenths; a string shows `0:00:00`. The core writes it as an int. A fourth name, `item_text_with_pickups`, has no widget in the UI files, so it
  isn't offered.
- The stack panel is a vertical stack panel with `reverseContentOrder`, aligned to the bottom:
  the list's first entry is the bottom row, so the core inserts the rows bottom first.

The game's scripts barely use it: only `fm_race_controller` adds the container, the list and
`isVisible` (func_720), and no script inserts a row. The top right's
`centralInfoDatastore.topRightStackList` (`top_right_score_stack`, `text_and_score_item` rows) has
no scene that instances it, so it can't show and isn't built.

The stack isn't part of the central block, so it is its own handle with its own owner, not a HUD
part: `NativeHud.ShowStack({ rows, visible })` gives back the stack and its rows' handles.
Rows are `{ kind, text, rightText, time, value, fillColor, trackColor, backgroundColor, id }`,
one key per field (the field names are the UI's, with `rightText` for `rightTextfield`). The
stack has `AddRow`, `GetRow(id)`, `GetRows`, `SetRows`, `SetVisible`, `Hide` and `IsShown`; a row
has its setters, `MoveTo`, `Remove` and `Exists`. One stack shows at a time; the last
`ShowStack` wins, the replaced owner hears `native-hud:stackReplaced`, and a resource's stack goes
when it stops. Each row has its own container (`row<n>_<kind>`); a row that changes kind gets a
new one, since a list row's template can't change in place. The list is cleared and filled again
only when its containers or their order change.

## Bait counter

Built 2026-10-31 on branch `native-hud-bait-counter`, for Senexis's in-game test
([testing/bait-counter.md](../testing/bait-counter.md), BC1-BC14). Tested in game 2026-11-29 (see
[In-game answers](#in-game-answers)); the claims still marked **(unverified)** wait for round 2.

The line Red Dead Online shows in the top right corner while the player fishes: the bait or lure
on the line, how many are left and a bobber or lure icon. It is not part of the match HUD: it has
its own handle and shows with or without a HUD.

### The game's UI

- Widget `hud/fishing_bait_counter` (`SP_Fishing_Bait_Counter`), instanced in `hud/hud`'s top
  right stack next to `money_ammo` and `camp_cash_supplies`. Its HUD slot is
  `HUD_VISIBILITY_SLOT_BAIT_COUNTER` (fade in and out animations).
- It reads, all `PATH_ABSOLUTE` under `ScriptDatastoreRoot.Fishing`:

  | Field | Bound to | What it does |
  | --- | --- | --- |
  | `BaitCounter.isVisible` | both texts' `Visible` | shows the name and the count |
  | `LureName` | `TXT_FishLureName` `RawText` (`HUD_TEXT_BODY`, drop shadow) | the tackle's name |
  | `LureCount` | `TXT_FishLureCount` `RawText` (`HUD_AMMO_GUN_TEXT`) | how many are left |
  | `LureTexture` | `IMG_FishLureIcon` `Texture` (dictionary `ammo_types`, 32x32) | `FISHING_TYPE_BOBBER` or `FISHING_TYPE_LURE` |

- The same container's `put_away_fishingrod_visible`, and `LureTexture` again, are the fishing
  wheel's (native-quickselect).
- HUD contexts (femga's hud contexts list): `HUD_CTX_FISHING` fades the slot in, and hides ammo,
  camp cash and supplies, honor, gold, the ability card indicator and the reticle and fades out
  cash, the radar and the RPG icons. Menus, photo mode, cutscenes, lobbies and full screen apps
  hide the slot.

### The game's scripts

- `long_update` (`func_416`) adds the container once a session:
  `_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH("", "Fishing")`, `BaitCounter` with `isVisible`
  true, `LureName` and `LureCount` "", `LureTexture` hash 0, `put_away_fishingrod_visible` true.
- `fishing_core` (`func_101`, on equipping the rod and on every bait change) writes `LureName`
  as the item's name in `LITERAL_STRING` (`~1p~`, white), `LureCount` as the item count (empty
  for a lure, which has no count), and `LureTexture` with `_DATABINDING_WRITE_DATA_HASH_STRING`:
  `FISHING_TYPE_LURE` for lures, else `FISHING_TYPE_BOBBER`. `func_49` writes `isVisible`.
- `fishing_core` (`func_109`) enables `HUD_CTX_FISHING` while fishing and `func_99`
  `HUD_CTX_IN_FISHING_MODE` (which only hides the ability card indicator).

### The API

- `NativeHud.GetBaitCounter()`: the one handle. `bait:Set(key, value)`, `bait:Set({ ... })`,
  `bait:Update({ ... })`, `bait:Get(key)`, `Set<Key>`/`Get<Key>`, `NativeHud.unset`.
- Keys: `visible` (`BaitCounter.isVisible`, default true), `name` (`LureName`), `count`
  (`LureCount`; a number writes as a number), both texts (a string, a number, a text value or
  `NativeHud.GetGameText`, default empty), and `icon` (`LureTexture`, a texture name or hash of
  `ammo_types`, default `FISHING_TYPE_BOBBER`).
- `bait:Show()` writes every key, then enables `Config.baitHudContext` (`HUD_CTX_FISHING`;
  `false` leaves the context to the integrator). `bait:Hide()` disables it; the fields stay.
  `bait:IsShown()`. Nothing is written while the counter is hidden, so native-quickselect's tackle
  icon stays until the counter shows.
- The last resource to set a key wins; a resource that stops gives its keys back to their
  defaults and hides the counter it showed. When the core restarts, each API gives its keys again
  and shows the counter again if it showed it.
- `/native_hud bait` prints the keys and their owners; `/test_bait context <name>` and
  `/test_bait fresh` are for the test set only.

### The example

`/huddemo bait` keeps a tackle box (three baits with counts and a lure): `cast` uses one bait and
puts the next tackle on when it runs out, `next` changes the tackle, `refill` fills the box,
`rod` shows the counter only while the player holds `WEAPON_FISHINGROD`, `hide` hides it. The
names are the example's own texts.

### Unverified

- Whether the game's own fishing shows a counter on RedM, and whose text shows when both do (BC9).
- Whether the wheel's tackle icon follows the field (QS38 saw it not change; BC10).
- Rod mode (BC8), the counter next to the match HUD's corner lines (BC13) and the pause menu, map
  and satchel hiding it (BC14).

## The HUD object

`NativeHud.Show(definition)` returns a HUD object. Its methods do nothing (and say so in debug
mode) once the HUD was hidden or replaced, so a stale object is harmless.

| Method | Does |
| --- | --- |
| `hud:Update(parts)` | merges parts into the HUD (same keys as the definition, `layout` excluded); `part = false` hides that part |
| `hud:Set(part, value)`, `hud:Set(table)`, `hud:Set<Part>(value)` | the same as `hud:Update` for one part or several (U12); `Set("layout", name)` switches layout |
| `hud:Get(part)`, `hud:Get<Part>()` | a copy of one part as the HUD shows it (meters, avatars and corner lines by index; `layout` is the layout's name) |
| `hud:SetLayout(layout, parts?)` | switches layout; parts the new layout has keep their values; `false` keeps only the corner lines |
| `hud:SetTimer(timer)` | replaces the timer |
| `hud:PauseTimer()`, `hud:ResumeTimer()` | pause and carry on |
| `hud:GetTimeMs()` | ms left (counting down) or gone (counting up), or nil for fixed text |
| `hud:SetMessage(text, low?)` | a message in the timer's place; nil clears it |
| `hud:SetScore(side, value)` | one score's value (`"left"` or `"right"`) |
| `hud:SetTug(left, right)` | both tug values at once |
| `hud:SetMeter(index, meter)` | merges into one meter; `false` hides it |
| `hud:SetAvatar(index, avatar)` | merges into one avatar; `false` hides it |
| `hud:Pulse(index)` | plays one meter's pulse (sets `showPulse`, clears it next frame) |
| `hud:PlayCountdown()` | the 3-2-1 countdown |
| `hud:SetWrongWay(shown)` | the wrong-way warning |
| `hud:SetCorner(index, line)` | merges into one corner line (1 or 2); `false` empties it |
| `hud:SetSplash(text)` | the countdown splash; nil takes it off |
| `hud:SetTransition(keys)` | merges into the transition screen; `false` takes it off |
| `hud:SetCorona(keys)` | merges into the corona title card; `false` takes it off |
| `hud:Hide()` | hides the HUD and leaves the flow |
| `hud:IsShown()` | true while this HUD is the one on screen and the game shows it |

Module functions:

| Function | Does |
| --- | --- |
| `NativeHud.Show(definition)` | shows a HUD, replacing the current one; returns the HUD object |
| `NativeHud.Hide()` | hides the HUD this resource showed (not another resource's) |
| `NativeHud.IsShown()` | whether any HUD is on screen |
| `NativeHud.GetLayouts()` | the layouts and their parts |

## Who owns the HUD

The library doesn't arbitrate the screen (Senexis, see
[shared-library.md](../notes/shared-library.md#sharing-the-screen)), and the HUD is not a UI app,
so there is nothing to ask before showing it. The rules are only about the one HUD slot:

- The last `Show` wins. The resource whose HUD was replaced gets `native-hud:replaced` (see
  [Events](#events)) and its HUD object goes stale.
- `NativeHud.Hide()` and `hud:Hide()` only hide the caller's own HUD.
- When the owning resource stops, its HUD is hidden.
- The game hides the HUD by itself where it hides other HUD parts (the scene has the
  `HUD_VISIBILITY_SLOT_SCORETIMER` visibility slot); the core doesn't add rules of its own. Open
  UI apps (a shop, the map) cover it or hide it the game's way.

## Events

Local events on the client, as the shop's:

| Event | Arguments | When |
| --- | --- | --- |
| `native-hud:shown` | `resource`, `layout` | a HUD showed or switched layout (`layout` nil for a corner-only HUD) |
| `native-hud:hidden` | `resource` | a HUD was hidden (by `Hide`, replacement or resource stop) |
| `native-hud:replaced` | `resource`, `byResource` | a resource's HUD was replaced by another's |
| `native-hud:timerEnded` | `resource`, `hudId` | a countdown reached zero (what `onTimerEnd` listens to) |
| `native-hud:stackShown` | `resource` | a score stack showed |
| `native-hud:stackHidden` | `resource` | a score stack was hidden (by `HideStack`, replacement or resource stop) |
| `native-hud:stackReplaced` | `resource`, `byResource` | a resource's score stack was replaced by another's |

## Config and debug

`native-hud/client/config.lua`:

| Key | Default | Meaning |
| --- | --- | --- |
| `hudContext` | `"HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"` | the HUD context enabled while a HUD shows; `false` enables none (see [Open questions](#open-questions)) |
| `countdownMs` | `3500` | how long `PlayCountdown` keeps `countDownTimer.isVisible` set |
| `flowTimeoutMs` | `5000` | how long the flow block may take to load |
| `exitTimeoutMs` | `1000` | how long a layout change waits for the state machine to exit before destroying it |
| `dictTimeoutMs` | `3000` | how long icons wait for their texture dictionaries |

The HUD sets no library settings: every interrupt check stays off (the library's default), since
the HUD is only information and the game hides it where it hides the rest of the HUD.

Debug and trace come from the library: convars `native_hud_debug` and `native_hud_trace`, log
prefix `[NativeHud]`. `/native_hud state` prints the current owner, layout, flow state and the
fields last written, like `/native_shop state`.

## Core design

```
native-hud/
  fxmanifest.lua
  client/
    api.lua          consumers' include: NativeHud, HUD objects, onTimerEnd handlers
    config.lua
    hud_entries.lua  HudEntries = NativeLib.Enum.New(...): entry points, with Layout, Parts, Order
    state.lua        the one HUD: owner, layout, parts; merge, validation
    render.lua       parts -> fields with NativeLib.Bind, only what changed
    screen.lua       the flow block and state machine (NativeLib.Flow), one worker thread
    timer.lua        the counting timer, a loop only while it counts
    bridge.lua       exports behind api.lua, resource stop
    commands.lua     /native_hud state
```

The core has no player-facing text of its own, so it has no `locales/`; its log and debug
messages are English, like the shop's.

- **Flow.** `NativeLib.Flow.Request(-119209833)` (the hash the game's scripts request;
  `joaat("scoretimer_preloader_flow")` is a different hash and never loads), then `UIFLOWBLOCK_ENTER` with
  the layout's entry point and `UI_STATE_MACHINE_CREATE(1546991729, block)`, as the game's
  scripts do. A layout change exits the state machine (`UI_STATE_MACHINE_REQUEST_EXIT` when
  `UI_STATE_MACHINE_CAN_REQUEST_TRANSITION`), waits for `_UI_STATE_MACHINE_IS_EXITED`, and enters
  the new entry point. The game's scripts take a false `_UI_STATE_MACHINE_IS_EXITED` as "exited",
  so the core waits for that (or the machine being gone) for `exitTimeoutMs`, then destroys the
  machine either way. Waits are `NativeLib.Util.WaitFor` with timeouts, never a bare `Wait`.
  Hiding exits and destroys the state machine and releases the flow block.
- **Fields.** Everything is written with `NativeLib.Bind` under `centralInfoDatastore`, by dotted
  path (`centralInfoDatastore.meter0.meterValue`), so a value is only written when it changed. The
  fields of parts a layout lacks are not added at all. On hide, the core writes every part back to
  hidden before it leaves the flow, so the next HUD never flashes old values.
- **Loops.** While no HUD shows, nothing runs. While one shows, a loop runs only while its timer
  counts, and sleeps until the shown text changes (a second at `decimals = 0`); a pulse or a
  countdown is one short thread. A HUD with fixed parts has no loop at all.
- **Exports.** `api.lua` calls the core through exports only when the consumer changes something.
  Callbacks (`onTimerEnd`) stay in the consumer: `api.lua` keeps them and listens for
  `native-hud:timerEnded`.
- **Library.** `@native-lib/client/init.lua` first; then `Util`, `Enum`, `Flow`, `Bind`, `Format`,
  `Text` and `Enums.Colors` by local alias. Nothing generic is written here.
- **Tests.** `tests/native-hud/` and `tests/example-hud/`, on the mocks of `tests/mocks/lib.lua`
  and `tests/mocks/hud.lua` with the real `native-lib` loaded: every layout shows and hides,
  fields per layout, merge and hide rules, timers (count down, up, pause, end once, decimals,
  low), ownership (replace, hide by another resource, resource stop), and that an unchanged
  update writes nothing; then every `/huddemo` command.
- **Demo.** `[examples]/example-hud`, with chat commands only (no shop dependency):
  `/huddemo <layout>` shows each layout with sample parts, `/huddemo race`
  plays a short race (countdown, timer, meters, wrong way), `/huddemo match` a team match (scores,
  low timer, message), `/huddemo tug` a tug of war, `/huddemo duel` a corner-only duel,
  `/huddemo splash` counts the splash down, `/huddemo transitions` plays every transition screen
  (`/huddemo transition <screen>` one), `/huddemo corona` places a corona prop with a title,
  `/huddemo off` hides it.
- **Docs site.** A "HUD" section: getting started, layouts (with the table above), parts, the HUD
  object, events, and the generated API reference from `api.lua`.

## The game's data

What the UI files read under `ScriptDatastoreRoot.centralInfoDatastore`, with the type the
game's scripts add it as (`fm_race_controller` `func_719`, `func_1162`-`func_1164`):

| Field | Type | Read by |
| --- | --- | --- |
| `isVisible` | bool | `core/countdown_timer`, `core/timer_and_scores`, the composition backgrounds |
| `timerString` | string | `TXT_Timer` |
| `isTimerLow` | bool | `TXT_Timer` color (red or white) |
| `timerMessageString` | string | `TXT_Message` |
| `isTimerMessageLow` | bool | `TXT_Message` color |
| `score.leftScore`, `score.rightScore` | string | `SCORE_Left`, `SCORE_Right` text |
| `score.leftScoreColor`, `score.rightScoreColor` | hash | the badge |
| `score.leftScoreTextColor`, `score.rightScoreTextColor` | hash | the text |
| `score.leftScoreVisible`, `score.rightScoreVisible` | bool | each side (the UI reads these; the scripts add only `score.visible`) |
| `fistingMeter.setLeftMeter`, `setRightMeter` | int | the bar (the widget's range is 0-100) |
| `fistingMeter.setLeftMeterColor`, `setRightMeterColor` | hash | |
| `fistingMeter.visible` | bool | `cTimer_scores_and_fistingMeter` (and the scripts) |
| `fistingMeter.isVisible` | bool | `cTimer_and_fistingMeter` (the two scenes disagree; the core writes both) |
| `countDownTimer.isVisible` | bool | the 3-2-1 animation trigger and visibility |
| `wrongWay.isVisible` | bool | the warning in `msTimer_and_scores` |
| `meter0`-`meter9`, `dynamicIcon0`-`dynamicIcon5` | containers | each with the fields in [Meters and avatars](#meters-and-avatars): `visible`, `enabled` (int, meters), `meterVisible`, `meterValue` (float), `meterColor` (hash), `meterThirdsVisible`, `txd`, `txn`, `imgColor` (hash), `iconEnabled` (int), `isIconBackgroundVisible`, `showAlternateIcons`, `secondaryTxd`, `secondaryTxn`, `secondaryImgColor` (hash), `overlayVisible`, `overlayTxd`, `overlayTxn`, `overlayColor` (hash), `text`, `showBlinkIcon`, `showPulse` |

The corner lines live outside it, under `ScriptDatastoreRoot.helperTextfields`, read by the
`hud_helper_text` widget in `hud/hud`: `rawLabel0`, `rawValue0`, `rawLabel1`, `rawValue1`, all
strings (`RawText`).

The capitale counter's text is `ScriptDatastoreRoot.capitaleHudValue`, a string at the root,
read by `TXT_Capitale` in `hud/mp_hud_generic_root`.

Texture dictionaries the flow loads itself: `scoretimer_textures`, `scoretimer_meter`,
`scoretimer_meter_thirds`, `scoretimer_ink_backgrounds`. Icon dictionaries (`blips_mp`,
`generic_textures`, ...) are the consumer's and the core loads them.

## What the old resource got wrong

Found while reading the game's files; each is a step in the first in-game test set.

1. **Score visibility.** It wrote `score.visible`, which no UI file reads; the score widgets read
   `leftScoreVisible` and `rightScoreVisible`. Its scores showed only because a missing field
   leaves the widget visible.
2. **Tug visibility.** It wrote only `fistingMeter.isVisible`; `cTimer_scores_and_fistingMeter`
   reads `fistingMeter.visible`.
3. **Colors as strings.** It added colors with `DatabindingAddDataString("COLOR_BLUE")`; the game
   adds hashes (`DatabindingAddDataHash(joaat("COLOR_BLUE"))`).
4. **Missing fields.** `enabled` (meter dimming), `iconEnabled` (icon dimming) and the
   `cTimer_and_meters` entry point.
5. **Writes every frame.** It rewrote ~300 fields every frame while shown.

## Not in this resource

Other MP HUD blocks with their own datastores, for later resources or a later round:
`ScoreTimer` (the older `hud/mp/scoretimer` widget with pickups),
`centralInfoDatastore.topRightStackList` (`top_right_score_stack`, which no scene instances; see
[Score stack](#score-stack)), the `scoretimer_message_feed` the central scene instances and the
death screen. None is needed for the central info HUD to work.

## In-game answers

From the first in-game run (hud-1, 2026-10-28):

- Every layout shows with its parts, colors as hashes work, and pulses, the race, match and tug
  demos, the stopwatch, messages, crossed-out and blinking icons all work.
- `cTimer_and_four_meters` (`timerFourMeters`) draws a second, broken background behind the
  timer's (HD7, HF4, HF5): the layout's own `SCORE_TIMER_LARGE_CENTRE` image, shown whenever the
  HUD is visible. The game's scripts barely use this layout. Prefer `timerThreeMeters` or
  `timerEightMeters`. The scene file fixes that image (`scoretimer_ink_backgrounds`
  `SCORE_TIMER_LARGE_CENTRE`, native size, no stretch) and binds only its `Visible`, to
  `centralInfoDatastore.isVisible`, the same field that shows the countdown timer; the other
  meter layouts use `SCORE_TIMER_MID_BLACK_BG` or `SCORE_TIMER_EXTRALONG` the same way. No field
  picks its texture, size or variant, so native-hud can't change it (rechecked 2026-12-01).
- A single score (only `right`) shows, but the widget still lays out two, so it sits off center
  (HF1). Show both scores.
- A meter's `iconBackground` is the widget's black 70% circle, which hardly shows on the dark
  HUD (HF5).
- The 3-2-1 countdown only plays on the layouts that have it (HA2).
- Switching layouts flickers for one frame (HL1): the game exits one state machine before entering
  the next.
- The map and a shop hide the HUD, and it comes back after (HL5).
- Without `HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD` the top right corner disappears while the scores
  stay (HC1, HT9), so the context stays on. The corner lines sit below the cash and other top
  right indicators when those show.
- A game text in a corner line showed "table: ..." (HT5); fixed.
- Corner lines show with and without a layout (HT1, HT2). Taking the layout away while the corner
  shows and bringing it back keeps the corner lines in place, without flicker (HU1, HU2).
- A game text in a corner line shows the game's own words: `RESS_UI_SHOOTER` reads "Opponent"
  (HU3).

From the capitale run (capitale-1, 2026-11-29):

- The counter shows with `HUD_CTX_MP_OUTLAW_MISSIONS_MENU`: the capitale icon (a small banknote)
  with "n/10" beside it at the top right, right-aligned near the top, under the RedM watermark. The
  icon shows the first time, and no other HUD part appeared or went (CP1).
- Another HUD replaces it at once (`/huddemo duel`: the duel's corner lines show, no warning,
  CP4), `stop example-hud` takes it at once (CP6), and `restart native-hud` takes it and it
  doesn't come back, with no `SCRIPT ERROR` (CP7).
- The weapon wheel hides it while open, and it comes back after (CP8).
- Not run: replacing it with the timer layout (CP5) and the HUD reveal key (CP9).

From the bait counter run (bait-counter-1, 2026-11-29):

- `HUD_CTX_FISHING` from a resource shows the counter on RedM, and our `Fishing` container is the
  one the widget reads (BC2, no `/test_bait` step needed). It sits in the top right corner,
  right-aligned under the RedM watermark: the name (**Bread Bait**), a large count (**10**) and a
  bobber icon in a white circle. The radar fades out while it shows and comes back when it goes.
- Casting changes the count at once (10 to 7, BC4). Corn Bait shows 6 and Cheese Bait 2; Lake Lure
  has no count and a different icon, a lure or hook in the circle (BC5). At 0 the example prints
  "You ran out of Bread Bait." and puts the next tackle on (BC6).
- `/huddemo bait hide` takes it and brings the radar back, `/huddemo bait` shows it again (BC7);
  `stop example-hud` takes it, the HUD comes back and `/native_hud bait` lists every key on
  default (BC12).
- `restart native-hud` takes it, and example-hud stops with it (its hard dependency), so it can't
  come back by itself; after restarting example-hud `/huddemo bait` shows a fresh Bread Bait 10,
  no error (BC11).
- Not run: rod mode (BC8), the game's own fishing (BC9), the wheel's icon (BC10), next to the
  match HUD (BC13), the pause menu, map and satchel (BC14).

From the countdown circle run (countdown-circle-1, 2026-11-29):

- The circle is small (about 6% of the screen width) and sits in the upper middle of the screen,
  about 0.28 down, not the center; a black number, a second each (CC1). Nothing else changes on
  screen: no dark effect, the radar stays (CC2).
- `GEIRON_RACE_GO` showed an empty circle: its text is in `geironmp` only (the other "GO" labels,
  `MC_GO` and the like, are in `mc_play` / `rc_play`). The example now writes its own "GO" and a
  label with no text shows its key. Round 2: the circle now ends on "GO" (CC13); a label with no
  text showed its key, clipped to the circle's width ("N_RAC" of `GEIRON_RACE_GO`, CC14).
- The splash takes over the same circle at the same spot (CC5); `/huddemo off`, `restart
  native-hud` and `restart example-hud` take it at once, with no error (CC6, CC11, CC12);
  `/native_hud state` lists it (CC7). The map covers it (CC9) and the pause menu hides it (CC8;
  whether it comes back is open).
- Not run: the out-of-area context (CC3), next to the central block's timer (CC4), the HUD setting
  (CC10).

From the score stack run (score-stack-1, 2026-11-29):

- The stack shows at the bottom right, rows top to bottom in the given order, each strip in its
  color, close to solid (SS1-SS3); a meter's fill and track take their colors (SS4). The map hides
  it and it comes back after (SS6).
- The time row always read `0:00:00` (SS1, SS8): the core wrote `time` as a string, and the
  widget's time converter (`HH_MM_SS`) formats only a number. Fixed: `time` is now milliseconds,
  written as an int, shown as `H:MM:SS`; the converter has no tenths. Confirmed in score-stack-2
  (SS19): `/huddemo stack` reads `0:01:05` and the standings' lap counts up a second at a time.
- `/huddemo standings`: riders swap places with the gold strip following the player and no
  flicker, empty or doubled row (SS9); the stamina meter drains, turns red when low and refills
  (SS10). `/huddemo stack` after it shows exactly three rows (SS12, SS18), and `/huddemo off`
  takes it (SS13).
- Not run: the pause menu and satchel (SS6), SS7, SS11, SS14-SS17.

From the match screens run (match-screens-1, 2026-11-29), on `-434015292`:

- The winner screen shows within about a second, bottom left and tilted, with the key players at
  the top right, each name in its color (MS11). The player outro showed too (MS10). The splash
  passed in the countdown circle run (MS1, MS6).
- `/huddemo transitions` showed nothing in 45 s (MS14): it never ran. The example called the demo
  through `CreateThread(playDemo)`, whose thread hands the function a value that
  `playTransitions(screen)` took for an unknown screen (the log shows its usage line). Fixed in
  example-hud. The single loading, player intro, MVP and match completion screens weren't seen
  (MS7, MS8, MS12, MS13), but each capture came 0.8-1.4 s after the command, while the demo still
  held the text hidden (its first second), and the next command replaced the screen 3 s later:
  inconclusive, except match completion, whose card needs `next` (none was sent).
- The team intro didn't show in 7 s after the outro (MS9), then appeared about 2.5 minutes later
  (**Team Blue** white over **The Night Riders** red, top center) with no transition command in
  between, though the demo had ended and cleared its text: a scene left behind by a machine
  destroyed between two states, shown with its old fields when something else moved the UI. The
  outro in this variant sits behind a wrapper state that waits for `next`. Exiting now waits for
  the machine to settle and for it to be gone.
- Round 2 (match-screens-2): native-hud loads and enters `1781462046` and takes the loading
  card's link (no warning), but the card didn't draw in 4 s. `net_ugc_intro_flow` puts the game's
  loading screen up (`_DISPLAY_LOADING_SCREENS`) just before it shows the card, so the card may
  draw only over it; open. The chained demo hadn't run again (the same `CreateThread` value).
- Round 3 (match-screens-3): `/huddemo transitions` runs and shows all seven on `1781462046`, each
  replacing the last with nothing left behind: the loading card at the bottom left (so it draws
  without the game's loading screen), the player intro, the team intro at the top center, the
  outro at the bottom left, the winner, the MVP, and match completion (the ink splash at the
  bottom left, so `next` works). The transition screens and the splash leave beta; the corona
  title stays marked. Round 4 is the edge cases, the corona and the parts together.

## Open questions

For Senexis; the build uses the first answer until told otherwise.

1. **HUD context.** Answered: keep `HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD`, the corner needs it
   (HC1).
2. **Names.** `tug` for the fisting meter and `avatars` for dynamic icons, `layout` names as in
   the table. Fine, or closer to the game's names?
3. **Corner context.** Answered: the corner-only HUD works with
   `HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD` (HT2).
4. **Network clock.** `clock = "network"` uses `GetNetworkTime()` so a server can hand out one end
   time. Enough, or should the HUD also have a server API (`NativeHud.ShowFor(player, ...)` like
   the shop's `OpenFor`)? Not in the first build.
