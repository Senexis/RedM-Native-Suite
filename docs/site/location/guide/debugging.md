# Debugging

## Debug mode

`setr native_location_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind) always
warns in the F8 console, naming your resource.

## Tracing

`setr native_location_trace 1` prints every bar the core shows, with its picture, line and
duration, to the F8 console.

## The state command

`/native_location` prints the bar's keys, the resource that set each one, and whether it shows.
With the example running, `/location state` prints where the example thinks the player is.

## Common problems

| You see | It means |
| --- | --- |
| `bar:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| The bar shows no name | The `location` isn't a texture in `feed_location`. The names are pictures, such as `TOWN_VALENTINE` or `DISTRICT_HEARTLANDS`. |
| The bar shows another name than you set | Another resource set the key after you: the last to set a key wins. `/native_location` names it. |
| A change doesn't show | Keys set while the bar shows apply the next time it shows. Call `bar:Show()` again. |
| The bar never shows | Nothing called `bar:Show()`, or the HUD hides it. |
