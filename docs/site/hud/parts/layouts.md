# Layouts

Each layout is one of the game's 16 central info layouts. "Meters" are the round meters with an
icon, numbered from 1.

::: details timer
![The timer layout: the timer alone](/screenshots/hud/timer.webp)
:::

::: details fractionTimer
![The fractionTimer layout: the timer alone, with hundredths, reading 1:24.44](/screenshots/hud/fractionTimer.webp)
:::

::: details timerScores
![The timerScores layout: the timer between a blue and a red score](/screenshots/hud/timerScores.webp)
:::

::: details raceTimer
![The raceTimer layout: the timer between two scores, with one meter under it](/screenshots/hud/raceTimer.webp)
:::

::: details timerOneMeter
![The timerOneMeter layout: the timer with one meter under it](/screenshots/hud/timerOneMeter.webp)
:::

::: details timerThreeMeters
![The timerThreeMeters layout: meters 1 and 2 beside the timer and meter 3 under it](/screenshots/hud/timerThreeMeters.webp)
:::

::: details timerSevenMeters
![The timerSevenMeters layout: the timer with a row of seven meters under it](/screenshots/hud/timerSevenMeters.webp)
:::

::: details timerEightMeters
![The timerEightMeters layout: four meters on each side of the timer](/screenshots/hud/timerEightMeters.webp)
:::

::: details timerTenMeters
![The timerTenMeters layout: meters 1 and 2 beside the timer and meters 3 to 10 in a row under it](/screenshots/hud/timerTenMeters.webp)
:::

::: details timerScoresMeters
![The timerScoresMeters layout: the timer between two scores, with five meters under it](/screenshots/hud/timerScoresMeters.webp)
:::

::: details fractionTimerScoresMeter
![The fractionTimerScoresMeter layout: the timer with hundredths, 1:28.41, between a blue 3 and a red 1, with one meter under it](/screenshots/hud/fractionTimerScoresMeter.webp)
:::

::: details timerAvatars
![The timerAvatars layout: three avatars and a meter on each side of the timer](/screenshots/hud/timerAvatars.webp)
:::

::: details timerTug
![The timerTug layout: the timer with the tug bar under it](/screenshots/hud/timerTug.webp)
:::

::: details timerScoresTug
![The timerScoresTug layout: the timer between two scores, with the tug bar under it](/screenshots/hud/timerScoresTug.webp)
:::

::: details fiveMeters
![The fiveMeters layout: a row of five meters and no timer](/screenshots/hud/fiveMeters.webp)
:::

| `layout` | Timer | Scores | Tug | Meters | Avatars | Countdown | Wrong way |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `timer` | yes | | | | | yes | |
| `fractionTimer` | yes | | | | | | |
| `timerScores` | yes | yes | | | | yes | |
| `raceTimer` | yes | yes | | 1 | | yes | yes |
| `timerOneMeter` | yes | | | 1 | | | |
| `timerThreeMeters` | yes | | | 3 | | yes | |
| `timerFourMeters` | yes | | | 4 | | | |
| `timerSevenMeters` | yes | | | 7 | | | |
| `timerEightMeters` | yes | | | 8 | | | |
| `timerTenMeters` | yes | | | 10 | | | |
| `timerScoresMeters` | yes | yes | | 5 | | | |
| `fractionTimerScoresMeter` | yes | yes | | 1 | | | |
| `timerAvatars` | yes | | | 2 | 6 | | |
| `timerTug` | yes | | yes | | | | |
| `timerScoresTug` | yes | yes | yes | | | | |
| `fiveMeters` | | | | 5 | | | |

::: warning
`timerFourMeters` draws a stray background behind the timer, which no key turns off. Prefer
`timerThreeMeters` or `timerEightMeters`.
:::

Every layout with a timer can show a message in the timer's place, and every layout can show the
[corner lines](/hud/parts/corner). Leave `layout` out for a HUD with only the corner lines.

- In `timerThreeMeters`, meter 3 sits apart from meters 1 and 2.
- In `timerTenMeters`, meters 1 and 2 flank the timer and 3-10 are a row below.
- In `timerAvatars`, avatars 1-3 are left of the timer and 4-6 right, with meters 1 and 2 next
  to the timer.

`NativeHud.GetLayouts()` returns this table: a list of
`{ name, entry, timer, scores, tug, countdown, wrongWay, meters, avatars }`, where `entry` is the
game's name for the layout and `meters` and `avatars` are counts.

Switch layouts without hiding the HUD with `hud:SetLayout(layout, parts?)`. Parts both layouts
have keep their values; meters and avatars past the new layout's count are dropped. An unknown
layout name warns and returns `false`. `hud:SetLayout(false)` takes the central block away and keeps the corner lines.
