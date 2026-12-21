# Debugging

## Debug mode

`setr native_playstyle_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind) always
warns in the F8 console, naming your resource.

## Tracing

`setr native_playstyle_trace 1` prints every write to the icon to the F8 console.
`setr example_playstyle_trace 1` prints every mode change of the example's playstyle.

## The state command

`/native_playstyle` prints the icon's keys with their values and the resource that set each one
(`default` when none did).

## Common problems

| You see | It means |
| --- | --- |
| `icon:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| The icon shows another state than you set | Another resource set the key after you: the last to set a key wins. `/native_playstyle` names it. |
| The icon hides when a resource stops | The keys a resource set go back to their defaults when it stops. |
| The icon never shows | `visible` is still `false` (its default), `native-playstyle` isn't started, or the HUD is hidden (in a cutscene, or turned off). |
| A ticker shows English | RedM doesn't have the text the helper looks up for it, or the delay isn't 30 seconds; native-playstyle's own text shows instead. |
| `NativePlaystyle.PostTicker` returns `false` | The step is unknown (the F8 console says so), or `native-playstyle` isn't started. |
