# Lists & Data

Round 3 of the Lists & Data group (`/demos`, Lists & Data). Rounds 1 and 2 passed everything but
LI44 (see [in-game-results.md](../notes/in-game-results.md), Lists 1 and 2).

Setup as in the [README](README.md), Debug Warnings on.

## Live & Bound (`/demos bound`)

| Id | Do | Question |
| --- | --- | --- |
| LI44 | Settings > Demos > Walking on, back to Live & Bound, walk, then hold Shift to run, with the shop open | The speed rises while you move and drops to 0 within about a quarter second after you stop (round 2 passed walking: 3 mph, 0 within 200 ms)? Can you run at all with a shop open (round 2 stayed at 3 mph with Shift held)? Walking off again afterwards. |

## Questions

- **LI1, LI2:** how do the rows look while filtering (flicker, jumps, focus)? Does Clear on the
  Option prompt feel right, or does another prompt fit better?
- **LI16:** does the Sort row's wrapping both ways feel right?
- **LI76, LI79:** should rows pinned on top go under the Search, Filter and Sort rows (as now)
  or above them? And should No Results go under Reset (as now) or above it?
- **LI22:** does the Filter row's place (between Search and Sort, with No Results under them)
  feel right?
- **LI44:** does the polled speed look smooth at four reads a second?
- **LI47:** does the list rebuilding at once while it is open feel right, or should it only
  rebuild when you come back to it?
- **LI59, LI62:** Add a Row adds its row under itself with focus staying on Add, and a rebuild
  that changes the row count keeps focus at the same position (so pressing Build Again again can
  land on a row). Is that right, or should focus follow the row pressed?
- **LI70:** is opening Quick Builder noticeably slower than a menu that doesn't wait (it waits up
  to a quarter second before opening)?
- **KR8:** does a quarter second of focus before the prefetch starts feel right, or should it
  start sooner or later (Config.prefetch.delayMs)?
- **KR3, KR8:** should a count badge also show on rows whose menu has never been built (it shows
  nothing now)?
