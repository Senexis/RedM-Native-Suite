# The table game HUD, round 4: native-minigames and example-minigames

Rounds 1 and 2 (MG1-MG29, 2026-11-29) showed the HUD: the seats, the totals, your cards and the
showdown, your turn's prompts (they show with the poker control context), new hands, the timeout
fold, the score timer, the rules menu, leaving, stopping the example and the state command. Round
3 (2026-11-30) passed card set 5 (MG7) and the dominoes and fillet rules menus (MG22, MG25). This
round has what's still open. See [spec/minigames.md](../spec/minigames.md#in-game-answers).

## Setup

1. Update `native-lib`, `native-minigames` and `resources/[examples]/example-minigames` from
   `main`.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-minigames
   ensure example-minigames
   ```
3. Stand somewhere quiet with the HUD on, on foot.

Report each step's ID with what you saw. A screenshot helps for every step that shows the HUD.

## Poker

| ID | Do | Expect |
| --- | --- | --- |
| MG8 | Watch a bot's turn, close up, by eye (recording frames at 250 ms saw nothing) | The meter isn't a ring: it is a faint fill (25% alpha, pulsing to 60%) inside the line's own background, draining from full over 1.5 s. The active line's background turns white and its text black. Say whether you see the fill drain, and how the line looks. |
| MG16 | Play until someone is all-in for less than another bet (raise often with `/poker raise`) | The rows at the top right read **Main pot** and **First side pot** with their amounts. Say whether both rows showed. |
| MG30 | `/poker`, watch the deal | The top right shows five card backs over **Pot 75¢** before the flop; each bot row shows two card backs in place of its money; your row shows your two faces. Say whether the backs draw (a blank slot means `BACK` didn't draw). |
| MG31 | `/poker 5`, then `/poker 9`, watch the deal each time | The backs follow the set's design (each set has its own `back`). |
| MG32 | Call every turn (`/poker call`) through the flop, the turn and the river | The flop turns the first three backs face up, the turn the fourth, the river the fifth; no gap at any time. |
| MG33 | Watch a bot fold | Its row greys out and shows its money again, no cards. |
| MG34 | Play to a showdown | The bots still in turn their two cards face up and name their hands; a hand won by folds keeps the winner's cards hidden and shows its money. |
| MG35 | `/dominoes` | Unchanged: the bots' rows show their points, no tiles (the domino sets have no face down tile). |

If anything raised an error in F8, send it with the step's ID.
