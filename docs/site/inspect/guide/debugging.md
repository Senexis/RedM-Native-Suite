# Debugging

## Debug mode

`setr native_inspect_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind) always
warns in the F8 console, naming your resource.

## Tracing

`setr native_inspect_trace 1` prints every key a resource sets, with its value and resource, to
the F8 console.

## The state command

`/native_inspect` prints whether the card shows, which resource showed it, and every key with
the resource that set it.

## Common problems

| You see | It means |
| --- | --- |
| `card:Set` returns `false` | The key or the value was refused; the F8 console says why. Bars take numbers from 0 to 100. |
| The card doesn't come up, and F8 says the flow block didn't load | The game didn't load `pm_flow_weapon_inspect` in time. Try again; raise `Config.flowTimeoutMs` if it keeps happening. |
| F8 says the state machine already ran | Another script has the card's state machine. The card shows anyway. |
| A bar shows another value than you set | Another resource set the key after you: the last to set a key wins. `/native_inspect` names it. |
| The radar goes while the card shows | That's the HUD context `Config.hudContext` turns on. Set `Config.hudContext = false` to keep it. |
