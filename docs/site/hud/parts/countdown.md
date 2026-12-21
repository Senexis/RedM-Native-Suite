# Countdowns & Wrong Way

## Countdown

`hud:PlayCountdown()` plays the game's 3-2-1 countdown, on the layouts that have it: `timer`,
`timerScores`, `raceTimer` and `timerThreeMeters`. It plays once each call, and
`Config.countdownMs` sets how long its trigger stays set. On any other layout it returns `false`
(with a warning in debug mode).

```lua
local hud = NativeHud.Show({ layout = "raceTimer", timer = { text = "GET READY" } })
hud:PlayCountdown()

-- When the race starts
hud:SetTimer({ countUp = true, decimals = 2 })
```

## Countdown circle

The `circle` part shows the generic MP HUD's countdown circle: a black number in a small white
circle in the upper middle of the screen. It shows with any layout, or with none, and needs no flow
block: setting the part shows it, clearing it hides it.

![The countdown circle: a black 5 in a white circle](/screenshots/hud/countdown-circle.webp)

```lua
local hud = NativeHud.Show({ circle = 10 })
hud:SetCircle(9)
hud:SetCircle("GO")
hud:SetCircle(nil) -- take it off
```

| Key | Type | Meaning |
| --- | --- | --- |
| `text` | text | The text in the circle. `circle = 10` is short for `circle = { text = 10 }`. |

The circle shows only what you write: you count it down.

The circle and the [countdown splash](/hud/parts/match-screens#countdown-splash) read the same
text, so while both are set the circle shows the splash's text (with `native_hud_debug` on, a
warning says so once). Taking the splash off brings the circle's own text back.

The game's own "GO" text is loaded only by the missions that use it, so write your own. A game text whose label has no text loaded shows its key
instead (with `native_hud_debug` on, a warning says so once).

## Wrong way

`wrongWay = true` in a definition or `hud:Update`, or `hud:SetWrongWay(true)`, shows the
wrong-way warning, on `raceTimer` only (other layouts ignore it, with a warning in debug mode). It
stays until it is set to `false`.

```lua
hud:SetWrongWay(isGoingBackwards)
```
