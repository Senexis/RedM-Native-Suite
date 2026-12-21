# The bait counter: native-hud and example-hud, round 3

The line in the top right corner that Red Dead Online shows while you fish, with the bait or
lure on the line, how many are left and a bobber or lure icon. `native-hud` shows it with the
keys a resource sets (`NativeHud.GetBaitCounter()`); `example-hud`'s `/huddemo bait` runs a small
tackle box. Nothing here fishes or gives bait. Round 1 (BC1-BC7, BC11, BC12) passed, see
[in-game-results.md](../notes/in-game-results.md); the counter shows, casts, tackle changes, the
lure icon, the ran-out message, hiding and both restarts work. Round 2 passed BC13 (next to the
match HUD) and BC14's map and pause menu. See
[spec/hud.md](../spec/hud.md#bait-counter).

## Setup

1. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-hud
   ensure example-hud
   ```
   Keep `native-quickselect` and `example-quickselect` running too, for BC10.
2. In the F8 console: `setr native_hud_trace 1`, so every key set prints a line.

Report each step's ID with what you saw. A screenshot helps for every step that shows the
counter.

## Rod mode & the game's own fishing

| ID | Do | Expect |
| --- | --- | --- |
| BC8 | `/huddemo bait refill`, then `/huddemo bait rod` without a rod in hand, then take out a fishing rod, then put it away | No counter until the rod is in hand; it shows while you hold it and goes when you put it away. |
| BC9 | If you can fish (a rod and bait from the game's own inventory): cast a real line with `/huddemo bait hide` first | Say whether the game's own fishing shows a counter on RedM at all, and if so what it says. Then `/huddemo bait` while the line is out: say whose text shows. |
| BC10 | With the rod in hand, open the fishing wheel (the weapon wheel with the rod out) while `/huddemo bait next` shows Lake Lure | Say whether the wheel's tackle icon now shows the lure (it shares the counter's icon field, and QS38 saw it not change). Then `/quickselect_example tackle` and look at the counter: does its icon follow? |

## Restarts and other HUD

| ID | Do | Expect |
| --- | --- | --- |
| BC11 | `/huddemo bait`, then `restart native-hud` (example-hud stops with it), then `start example-hud` and `/huddemo bait` | Round 1 passed this as written: the counter goes and doesn't come back by itself, and shows a fresh Bread Bait 10 after. Only to recheck if native-hud changes. |
| BC14 | `/huddemo bait`, then open the satchel | The counter goes and comes back after. (The map and the pause menu passed; B didn't open the satchel for the test driver.) |
