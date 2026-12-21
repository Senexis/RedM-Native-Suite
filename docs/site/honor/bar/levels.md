# Levels

The bar shows one of 16 levels, and the icon's place, picture and color all follow it:

| Level | Icon | Place on the bar |
| --- | --- | --- |
| 1-8 | The bad icon | From the left (red) end, one sixteenth of the bar further right per level |
| 9-16 | The good icon | From the middle, one sixteenth further right per level, up to the right (white) end |

The icon's color is one color per level (`COLOR_HONOR_0` for level 1
to `COLOR_HONOR_15` for level 16).

::: details Low and high honor
![Level 1: the red bad icon at the left, red end of the bar](/screenshots/honor/honor-low.webp)

![Level 16: the white good icon at the right, white end of the bar](/screenshots/honor/honor-high.webp)
:::

```lua
NativeHonor.SetLevel(16) -- The best honor
NativeHonor.SetLevel(1) -- The worst
NativeHonor.SetLevel(nil) -- Back to the default, 9
```

A level is a whole number from 1 to 16, or `nil`. Anything else returns `false` and leaves the bar
as it is.

Until a resource sets a level, the bar holds the middle level, 9 (the first good level).
`native-honor` writes it as soon as it starts, without showing the bar, so the first time the bar
comes up it is already in place. Clearing a level puts the bar back on 9, and
`NativeHonor.GetLevel()` returns `nil` while no resource set one.

## Your own points

Honor systems keep a number of their own. `NativeHonor.GetLevelFor(value, min, max)` turns a
value in a range into a level, on the client and on the server: the range is cut into 16 equal
parts, values outside it count as its ends, and the middle of the range is level 9. A range with
`max` at or below `min` gives 9.

```lua
NativeHonor.GetLevelFor(-100, -100, 100) -- 1
NativeHonor.GetLevelFor(0, -100, 100) -- 9
NativeHonor.GetLevelFor(60, -100, 100) -- 13
NativeHonor.GetLevelFor(100, -100, 100) -- 16
```

## Who sets the level

There is one bar, so the level is the last one any resource set, from the client or the server.
When the resource that set it stops, the level is cleared back to 9, so a stopped resource leaves no
honor behind. [`native-honor:levelChanged`](/honor/reference/events) tells every resource when it
changes.
