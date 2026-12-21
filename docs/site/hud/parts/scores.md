# Scores & Tug Bar

## Scores

![Two team scores: a blue 2 and a red 3 on either side of the timer](/screenshots/hud/team-scores.webp)

*The `timerScores` layout with the default badge colors.*

```lua
scores = {
    left = { value = 3, color = "COLOR_BLUE", textColor = "COLOR_WHITE" },
    right = { value = 1, color = "COLOR_RED" },
}
```

`value` is a number or a string. `scores = false` hides both sides. `color` is the badge (blue left
and red right by default), `textColor` the score (black by default). Leave a side out to show one
score; the widget still lays out two, so a single score sits off center. `hud:SetScore("left", 4)`
changes one value.

## Tug bar

Two bars that meet in the middle.

![The tug bar under the timer: a blue bar on the left meeting a red bar with a fist on the right](/screenshots/hud/timerTug.webp)

*The `timerTug` layout.*

```lua
tug = { left = { value = 60, color = "COLOR_BLUE" }, right = { value = 40, color = "COLOR_RED" } }
```

Values are 0-100. `hud:SetTug(left, right)` sets both.

