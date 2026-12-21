# Introduction

`native-hud` shows the game's own multiplayer match HUD, the block at the top center of the
screen: a timer, team scores,
a tug bar, round meters with icons, player avatars, the 3-2-1 countdown and the wrong-way warning,
plus the two label & value lines in the top right corner, the capitale counter, and the match
screens around it: the countdown splash, the transition screens and the corona's title card, and
the score stack at the bottom right. No NUI: only the game's UI files.

![The race HUD: a stopwatch at 0:07.94 between a blue score of 1 and a red score of 3, with a checkered-flag meter under it](/screenshots/hud/race.webp)

*The `raceTimer` layout with a stopwatch timer (`countUp`, `decimals = 2`), two scores and one meter.*

## How it works

- There is one HUD at a time, because the game has one central info block. Showing a HUD
  replaces the one on screen, whichever resource showed it. See
  [Who Owns the HUD](/hud/parts/ownership).
- A [layout](/hud/parts/layouts) decides which parts exist. Parts a layout doesn't have are ignored (with a
  warning in debug mode). The [corner lines](/hud/parts/corner), the
  [capitale counter](/hud/parts/capitale) and the [match screens](/hud/parts/match-screens) show
  with any layout, or with none.
- Each part is a plain table. Leave a part out to hide it; `hud:Update(parts)` changes
  only the keys it names.
- The HUD only writes what changed, and nothing runs while no HUD is shown. A counting timer is
  ticked by `native-hud` itself, so your resource never calls it every frame.

## Parts

A HUD definition is a `layout` (or none, for only the corner, the capitale counter and the match screens) plus any of these parts. Leave a part out, or set it to `false` in
`hud:Update`, to hide it.

| Part | Is | Page |
| --- | --- | --- |
| `timer` | The timer: fixed text, a countdown or a stopwatch. | [Timer & Message](/hud/parts/timer) |
| `message` | A message in the timer's place. | [Timer & Message](/hud/parts/timer#message) |
| `scores` | Two team scores, left and right. | [Scores & Tug Bar](/hud/parts/scores) |
| `tug` | Two bars that meet in the middle. | [Scores & Tug Bar](/hud/parts/scores#tug-bar) |
| `meters` | Round meters with an icon, by index. | [Meters & Avatars](/hud/parts/meters) |
| `avatars` | Player icons, by index. | [Meters & Avatars](/hud/parts/meters) |
| `wrongWay` | The wrong-way warning. | [Countdowns & Wrong Way](/hud/parts/countdown#wrong-way) |
| `corner` | Two label & value lines in the top right corner. | [Corner Lines](/hud/parts/corner) |
| `circle` | The generic MP HUD's countdown circle in the upper middle of the screen. | [Countdowns & Wrong Way](/hud/parts/countdown#countdown-circle) |
| `splash` | The countdown splash: the lobby countdown's circle in the upper middle of the screen. | [Match Screens](/hud/parts/match-screens#countdown-splash) |
| `transition` | An intro, outro, winner, MVP, loading, match completion or lobby screen. | [Match Screens](/hud/parts/match-screens#transition-screens) |
| `corona` | The title card on the game's corona prop. | [Match Screens](/hud/parts/match-screens#corona-title) |
| `capitale` | The capitale icon with a text beside it. | [Capitale Counter](/hud/parts/capitale) |
| `onTimerEnd` | A function that runs once when a countdown reaches zero. | [Timer & Message](/hud/parts/timer) |

The [score stack](/hud/parts/stack), the rows at the bottom right of the screen, isn't a part:
`NativeHud.ShowStack` shows it with a HUD or alone, with a handle for each row.

Texts are plain strings, numbers, or a game text from `NativeHud.GetGameText(key)`. A game text
whose label the game has no text loaded for, such as a mission's own text, shows its key. Colors
are names from the game's palette (`"COLOR_BLUE"`, `"COLOR_NET_PLAYER4"`, ...) or their hashes.

## Where to go next

- [Installation](./installation) to get the HUD running.
- [Quick Start](./quick-start) for your first HUD.
- [Layouts](/hud/parts/layouts) for which parts each layout has.
