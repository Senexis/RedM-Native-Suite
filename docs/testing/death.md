# The death screen: native-death and example-death, round 6

The death screen: who killed the player and how, the tally, and the death prompts.
`native-death` shows them with the keys a resource sets; `example-death` plays Red Dead Online's
rules on them and respawns the player. See [spec/death.md](../spec/death.md).

Rounds 1-5 ran on 2026-11-29 and 2026-11-30 (see [in-game-results.md](../notes/in-game-results.md)):
the screen, its texts and picture, every prompt, the respawn and the cleanup work, for samples and
a real death of your own, a fall and a bear, and native-death restarting under the example. Round
5 confirmed the game's timings (see [notes/death.md](../notes/death.md)): the prompts come with
the screen, Respawn fills 15 s from then, and example-death keeps `spawnmanager` from reviving the
player early (DS39-DS41). What is left: two halves of those steps, a stranger's kill, a second
player, native-death stopped and started by the example, and the help text box after the pause
menu, which round 4 found missing (native-death now writes it again once the pause menu closes).

After a push, restart the changed resources before testing: round 5's first deaths ran the old
native-death, which a fresh client launch had kept.

## Setup

1. Copy in `resources/native-lib`, `resources/native-death` and
   `resources/[examples]/example-death` fresh.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-death
   ensure example-death
   ```
3. In the F8 console: `setr native_death_trace 1`, so every key set and prompt used prints a line.
4. For DS17-DS21 a second player helps; without one, skip them.

Report each step's ID with what you saw. A screenshot helps for every step that shows the screen.

## Still open

| ID | Do | Expect |
| --- | --- | --- |
| DS39 | `/death show player` with the kill cam's photo missing ("took no photo in 3000 ms") | The five prompts appear with the screen after about 3 s, not when the command runs. |
| DS40 | `/death kill`, then hold Respawn once the screen shows | The player is back about 0.6 s into the hold. |
| DS26 | `/death show player`, wait for the hint box at the top left ("Wade Barrow killed you. Parley with them ..."), then within its 10 s open the pause menu (Esc), wait 2 s and close it | The screen, its texts and prompts come back, and the hint box with them within about a second. Then the same with the map (M) instead of the pause menu. |
| DS15 | Get killed by an NPC with a gun (rile up a lawman) | **Killed by** over **Stranger**, a gun line, no tally. Report the line, and whether a headshot said **Headshot**. |
| DS17 | Have the second player shoot you dead | **Killed by** over their name, a gun line, the tally **0** and **1**. The kill cam looks at them. Parley, Press Charges and Feud show, with the parley hint naming them. |
| DS18 | Hold Parley | The three killer prompts go; the box says **You parleyed with ...**. |
| DS19 | Respawn, then kill the second player | Nothing on your screen. Then have them kill you again: the tally reads **1** and **2**. |
| DS20 | Let the second player die by your hand with example-death running on theirs too | Their screen names you. |
| DS21 | Hold Press Charges on a death, then respawn | Box says **You pressed charges against ...**. |
| DS25 | `stop native-death` (example-death stops with it), then `start example-death`, from the server console | Starting the example starts native-death first, with no error in F8. `/death show player` within 15 s shows the sample once the flow loads, or prints nothing harmful before; report which. |

## Settled by these steps

- Whether a sample's prompts wait for the screen (DS39) and a held Respawn (DS40).
- Whether the help text box comes back after the pause menu and the map (DS26).
- How the screen behaves when native-death is stopped and the example starts it again (DS25).
- A stranger's kill, and a second player's kill: the tally, the killer's prompts and the kill cam
  on another player (DS15, DS17-DS21).
