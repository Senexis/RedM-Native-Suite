# The capitale counter, round 3

`native-hud`'s `capitale` part: the game's capitale icon with a text beside it, from the generic
MP HUD (`mp_hud_generic_root`). The core writes the root field `capitaleHudValue` and turns on the
`HUD_CTX_MP_OUTLAW_MISSIONS_MENU` HUD context while the part is set, as the game's outlaw missions
menu does. Round 1 showed it (CP1) and passed the duel, stop, restart and weapon wheel steps, and
round 2 replacing it with the timer layout (CP5); one step is open.

## Setup

Update `native-lib`, `native-hud` and `example-hud` from `main`, then:

```
ensure native-lib
ensure native-hud
ensure example-hud
```

Run `setr native_hud_debug 1` in the client console (F8) so any warning prints.

Report each step's ID with what you saw.

| ID | Do | Expect |
| --- | --- | --- |
| CP9 | `/huddemo capitale`, press the HUD reveal key while it counts. | Note whether the counter stays, hides, or only shows with the reveal key. |

## What to send back

- The IDs that didn't go as expected, with what you saw.
- Any `SCRIPT ERROR` or `[NativeHud]` warning lines from F8.
