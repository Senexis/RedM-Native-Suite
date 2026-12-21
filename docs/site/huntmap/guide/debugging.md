# Debugging

## Debug mode

`setr native_huntmap_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind) always
warns in the F8 console, naming your resource.

## Tracing

`setr native_huntmap_trace 1` prints every key a resource sets, with its zone, value and
resource, and when the map opens and closes, to the F8 console.

## The state command

`/native_huntmap` prints whether the map is open, and every zone's keys with the resource that
set each one.

`/native_huntmap close <tasks|secondary|immediately>` picks how `NativeHuntMap.Close()` and the
interrupts put the map away: `ClearPedTasks` (the default), `ClearPedSecondaryTask` or
`ClearPedTasksImmediately`, to compare how each one looks.

## Common problems

| You see | It means |
| --- | --- |
| `zone:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| `Open` returns `"busy"` | A map is open already, maybe another resource's. |
| `onClose` gets `"error"` with `shown` false | The map's flow block didn't load, or the player never took the map out. |
| A zone shows another drawing than you set | Another resource set the key after you: the last to set a key wins. `/native_huntmap` names it. |
| The map is blank | No zone is marked. Marked zones only show while `visible` is `true`. |
