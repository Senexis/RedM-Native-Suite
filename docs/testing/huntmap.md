# The hunt map: native-huntmap and example-huntmap

The hunt map: the folded paper map Red Dead Online's naturalists read for the legendary animals,
taken out in the player's hands, with 28 areas a resource marks. `native-huntmap` shows it with
the keys a resource sets; `example-huntmap` marks a treasure hunt or the legendary animals. See
[spec/huntmap.md](../spec/huntmap.md).

HM1-HM15 ran on 2026-11-29 and HM10 on 11-30 (see
[in-game-results.md](../notes/in-game-results.md)). Two things are left: which way of putting the
map away looks right, which needs a look without the F8 console in the way, and the game's own
map, which needs the naturalist role.

## Setup

1. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-huntmap
   ensure example-huntmap
   ```
2. In the F8 console: `setr native_huntmap_trace 1`, so every open and close prints a line.
3. Stand somewhere quiet, on foot, out of water.

Report each step's ID with what you saw.

## Putting it away by script

All three put the map away within about 250 ms, with reason `script`. The question is how it
looks. HM10 (`ClearPedTasks`, the default) showed one black frame, the map's close camera cut,
then the player standing with no map about 300 ms later, no fold seen: it drops at once. Type
`/huntmap close` in the chat (T), not the F8 console, so nothing covers the player. If the chat
doesn't open with the map out, say so.

| ID | Do | Expect |
| --- | --- | --- |
| HM11 | `/native_huntmap close secondary`, then `/huntmap all`, wait until the map is unfolded, then `/huntmap close` | (`ClearPedSecondaryTask`.) Say whether the player folds the map away with the animation or drops it at once. |
| HM12 | `/native_huntmap close immediately`, then as HM11. Then `/native_huntmap close tasks` to set it back. | (`ClearPedTasksImmediately`.) The same question. |

## The game's own map

| ID | Do | Expect |
| --- | --- | --- |
| HM16 | Only with the naturalist role and its legendary animal map: `stop example-huntmap`, then use the map from your satchel. | Say whether the game's own map shows, and whether it marks the animals you've found. If you can, note which animal each drawing is: in our run, animal 1 showed a cougar near Blackwater and a boar-like head in western New Austin, and animal 2 a boar near Blackwater and an ox-like animal in Lemoyne. Then `start example-huntmap`. |

## Questions

1. HM11 and HM12, next to HM10's drop: which way of putting the map away looked right? It becomes the only one, and
   `/native_huntmap close` goes.
2. HM16: does a legendary animal on the game's own map show two different species, as animals 1
   and 2 did on ours?
