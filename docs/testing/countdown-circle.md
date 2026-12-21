# The countdown circle: native-hud's circle part, round 5

The generic MP HUD's countdown circle (`MPCountdown.showTimer` and `.Timer` in
`mp_hud_generic_root`), shown by `native-hud`'s `circle` part. See
[spec/hud.md](../spec/hud.md#countdown-circle) and the docs page
[Countdowns & Wrong Way](../site/hud/parts/countdown.md#countdown-circle).

Rounds 1 to 4 (2026-11-29 to 11-30) settled these steps:

- CC1 partial: a small white circle (about 6% of the screen width) in the upper middle of the
  screen (about 0.28 down, not the center) with a black number counting down a second each. The
  last step showed an **empty** circle: the example wrote the game label `GEIRON_RACE_GO`, whose
  "GO" is only in the `geironmp` mission's text database, which isn't loaded outside that mission.
  Now the example writes its own "GO", and native-hud shows a game label's key (with a debug
  warning) when the game has no text for it, instead of an empty circle.
- CC13 passed: the circle counts 5, 4, 3, 2, 1, then shows "GO", then goes.
- CC14 seen: a label with no text loaded shows its key, clipped to the circle ("N_RAC" of
  `GEIRON_RACE_GO`), not an empty circle.
- CC2: nothing else changes on screen (no dark effect, the radar stays). Sound not judged.
- Passed: CC5 (the splash takes over the same circle at the same spot), CC6 (`/huddemo off`), CC7
  (`/native_hud state` lists `circle`), CC9 (the circle doesn't show over the map), CC11
  (`restart native-hud` takes it, no error) and CC12 (`restart example-hud` takes it).
- CC8 partial: the pause menu hides the circle; the count was over when the menu closed.
- Round 3: CC4 passed (the circle and the central block's **1:00** both show, no overlap); CC3
  with the out-of-area HUD context showed the same circle in the same place and size, with no
  screen effect or other change.
- Round 4: CC8 passed: the pause menu opened at about 2.5 s hides the circle, and once it closes
  the circle shows again, reading "GO" (the count ran on underneath).

## Setup

1. Copy in `resources/native-hud` and `resources/[examples]/example-hud` from `main`, with
   `native-lib` from `main`.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-hud
   ensure example-hud
   ```
3. In the F8 console: `setr native_hud_debug 1`, so every warning prints.
4. Stand in the open, on foot, with the HUD on.

Report each step's ID with what you saw, and copy any F8 line that starts with `[NativeHud]`. A
screenshot helps for every step that shows something.

## The circle

| ID | Do | Expect |
| --- | --- | --- |
| CC10 | `/huddemo circle`, then hide the HUD with the game's HUD setting (or the radar off key) | Say whether the circle hides with the HUD. |

## What to send back

- The IDs that didn't go as expected, with what you saw.
- Any `SCRIPT ERROR` or `[NativeHud]` warning lines from F8.
