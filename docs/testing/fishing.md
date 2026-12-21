# The fish info card: native-fishing and example-fishing

What's left of the fish info card set after the runs of 2026-11-29 (FI1-FI11, FI13 and FI14-FI19,
see [in-game-results.md](../notes/in-game-results.md)): the game's own fish card, which needs real
fishing. See [spec/fishing.md](../spec/fishing.md).

## Setup

1. `ensure native-fishing` and `ensure example-fishing` after `native-lib`.
2. In the F8 console: `setr native_fishing_trace 1`, so every key set prints a line, and every
   time another UI takes the card or gives it back.

Report each step's ID with what you saw. A screenshot helps for every step that shows a card.

| ID | Do | Expect |
| --- | --- | --- |
| FI20 | Unarmed, `/fish sockeyeSalmon` | The card (**9.5 lb Sockeye Salmon** or similar) with the **Keep** (left mouse) and **Throw Back** (right mouse) prompts at the bottom right. The card ends with a divider and nothing under it: the game's card has no footer text. |
| FI21 | With FI20's card up, click Keep; `/fish perch`, then right click (Throw Back) | Each takes the card and both prompts down; F8 prints "Kept the sockeyeSalmon." and "Released the perch.". |
| FI22 | `/fish perch`, open and close the pause menu | The prompts go with the card while the menu is open and come back with it. |
| FI12 | With a rod and bait, fish in the game, catch a real fish and look at the game's own card; then `/fish perch` while holding the real fish | Say whether the game's card shows on RedM at all, how it compares with ours (place on screen, wording, a space before lb or not), and what happens when both want the card. |
