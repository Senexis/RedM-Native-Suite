# Debugging

## Debug mode

`setr native_fishing_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, or a value of the wrong kind) always
warns in the F8 console, naming your resource.

## Tracing

`setr native_fishing_trace 1` prints every key a resource sets, with its value and resource, to
the F8 console, and a line when another UI takes the card and when it comes back.

## The state command

`/native_fishing` prints whether the card shows, which resource showed it, what holds it while
another UI has the card (`Held by`), whether it's on screen now, and every key with the resource
that set it.

## Common problems

| You see | It means |
| --- | --- |
| `card:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| The card doesn't come up, and F8 says the flow block didn't load | The game didn't load `shop_browsing_main_flow` in time. Try again; raise `Config.flowTimeoutMs` if it keeps happening. |
| The card goes when a shop opens | `native-shop`'s menus and cards use the same card while they run, and they take it. `/native_fishing` says `Shown false` and `Held by app shop_menu` (or `native-shop`); the card comes back about a second after the shop closes. |
| The card doesn't come back after a shop closes | Something still has the card: `Held by` names it. Add its app or state machine to `Config.yieldTo`, or have it hold the library's `InfoBox`. |
| F8 says the state machine already ran | Another script has the state machine. The card shows anyway. |
| The title shows another text than you set | Another resource set the key after you: the last to set a key wins. `/native_fishing` names it. |
