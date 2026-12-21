# Debugging

## Debug mode

`setr native_camera_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind) always
warns in the F8 console, naming your resource.

## Tracing

`setr native_camera_trace 1` prints every key a resource sets, with its value and resource, to
the F8 console.

## The state command

`/native_camera` prints the HUD context the display shows with, and every key with its value and
the resource that set it (`default` when none did).

## Common problems

| You see | It means |
| --- | --- |
| `display:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| The radar, money and reticle go while the display shows | That's the HUD context `Config.hudContext` turns on. |
| A line shows another text than you set | Another resource set the key after you: the last to set a key wins. `/native_camera` names it. |
| Nothing shows | `visible` is still `false` (its default), `native-camera` isn't started, or the HUD is hidden. |
