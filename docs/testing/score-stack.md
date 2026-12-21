# The score stack: native-hud's rows at the bottom right

`native-hud`'s score stack (`NativeHud.ShowStack`) and `example-hud`'s `/huddemo stack` and
`/huddemo standings`. The stack is the game's `MpHudDataStore.bottomRightStack`, part of the
generic multiplayer HUD. The first run (score-stack-1, see
[in-game results](../notes/in-game-results.md)) passed SS1-SS5, SS8-SS10, SS12, SS13 and SS18;
the time row read `0:00:00`; its fix passed in score-stack-2 (SS19), and score stack 3 passed the
race's end, the race HUD and the restarts (SS11, SS14-SS17). Left: the menus and riding. See [spec/hud.md](../spec/hud.md#score-stack) and the docs page
[Score Stack](../site/hud/parts/stack.md).

## Setup

1. Copy in `resources/native-lib`, `resources/native-hud` and `resources/[examples]/example-hud`
   from `main`.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-hud
   ensure example-hud
   ```
3. In the F8 console: `setr native_hud_debug 1`, so every warning prints.
4. Stand in the open, on foot, with the HUD on.

Report each step's ID with what you saw, and copy any F8 line that starts with `[NativeHud]` or
`[ExampleHud]`. A screenshot helps for every step that shows something. `/native_hud state` prints
the stack's owner and rows: run it whenever the stack doesn't show, and paste its output.

## Menus and riding

| ID | Do | Expect |
| --- | --- | --- |
| SS6 | `/huddemo stack`, then open the pause menu, then the satchel | The stack hides while each is open and comes back after. Say for each one whether it hid. (The map was checked: it hides and comes back.) |
| SS7 | `/huddemo stack`, get on a horse and ride, then aim a weapon, then open the weapon wheel | Say whether the stack stays, moves or hides in each case. |
