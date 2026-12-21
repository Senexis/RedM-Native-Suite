# The camp ledger: native-ledger and example-ledger, round 5

The ledger: the book the story's camps keep, laid on a crate in front of you and read page by
page, with contributions and upgrades. `native-ledger` shows it with the keys a resource sets;
`example-ledger` keeps a camp's funds and upgrades in it. See
[spec/ledger.md](../spec/ledger.md).

LG1-LG35 ran on 2026-11-29 (see [in-game-results.md](../notes/in-game-results.md)). The prompts,
the page turns, buying, the total, closing, damage and putting the weapon away work. This round
checks one change and the two steps not run yet:

- **The camera (round 4 note).** The camera didn't move as the game's. The camps' camera cuts
  in with no ease, shakes a little as if held, and drifts to a second spot (a little left and
  higher) while a price is pointed at. native-ledger now does the same. How fast the camps'
  camera drifts, and how it leaves on close, weren't read from the script: native-ledger drifts in
  about half a second and eases back over 1 s on close.
- LG31 (stuck in a task) and LG14 (a female character) carry over.
- **Round 5 (2026-11-30)** saw the camera **glide** in over the shoulder (about 1.5-2.5 s) rather
  than cut, then frame the book; the pages, the turns and Finish worked. The comparison with the
  story's camp ledger by eye wasn't done.

## Setup

1. Copy in `resources/native-ledger` and `resources/[examples]/example-ledger` fresh, and
   restart the server.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-ledger
   ensure example-ledger
   ```
3. In the F8 console: `setr native_ledger_trace 1`, so every open, turn and close prints a line.
4. Stand on flat open ground, on foot, with a male character (LG14 asks for a female one).

Report each step's ID with what you saw.

## The camera

| ID | Do | Expect |
| --- | --- | --- |
| LG36 | Compare with the story's camp ledger by eye (round 5 saw a glide, not a cut, on opening): `/ledger`, read, point at prices, turn pages, then Backspace. Compare by eye with the story's camp ledger if you can | **Opening:** the view cuts to the book (no glide) partway into the open anim, looking down on both pages, with a slight hand-held sway. **Reading:** pressing Down drifts the view a little left and up; turning (the pointer comes off) or pointing at nothing drifts it back. **Turning:** the view holds still while the page turns. **Closing:** the view eases back to the player over about a second. Say what differs from the game's: the cut, the sway, the drift (and its speed), the close. |

## Carried over

| ID | Do | Expect |
| --- | --- | --- |
| LG31 | Only if you can get stuck in a task again as in LG3 (such as a failed harness mount): `/ledger` while stuck | Within about 6 s F8 warns "The ledger's open anim didn't play in time, so it closes", the top left says "You can't use this right now." and F8 prints "The ledger closed (error)". `/ledger` works again once you are free. |
| LG14 | Switch to a female character, `/ledger` | Say whether the anim plays (the female catalog scene) and the camera frames the book. |
