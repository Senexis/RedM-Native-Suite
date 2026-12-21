# Debugging

## Debug mode

`setr native_minigames_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`. A refused value (an unknown key, a value of the wrong kind, or a
table another resource opened) always warns in the F8 console, naming your resource.

## Tracing

`setr native_minigames_trace 1` prints each table that opens, with its game, set and resource,
and each fillet prop screen that opens, with its entity and resource, to the F8 console.

## The state command

`/native_minigames` prints the open table: its game, set and the resource that opened it, and
every key that resource set, then the open fillet prop screen with its entity and resource.

## Common problems

| You see | It means |
| --- | --- |
| `NativeMinigames.Open` returns `nil` | Another resource has a table open, or the game or set was refused; the F8 console says why. |
| `handle:Set` returns `false` | The key or the value was refused, or your table isn't open; the F8 console says why. |
| A seat's cards don't show | The seat shows its money: turn `moneyVisible` off to show its hand in its place. |
| The cards show blank | The texture isn't one of the set's (`HEARTS_A`, `BACK`), or `tokenDictionary` was changed to one the table didn't load. |
| Your prompts on the game's poker controls don't show | The table HUD draws no prompts, and the `INPUT_MINIGAME_POKER_*` controls likely need the `minigamepoker` control context. Set it in slot 4 each frame while your prompts show. |
| Nothing shows, with a warning that the flow block didn't load | The game didn't load the HUD in time; `flowTimeoutMs` in `config.lua` sets how long we wait. |
