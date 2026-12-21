# The poker hands page: native-translate's minigame layout, round 4

The translation overlay's fifth page: the chart of poker hands the game lays over a card table.
Its text and cards are fixed in the game's UI files; a resource only picks the card set its cards
are drawn from (`deck`, 1 to 9 or a texture dictionary's name). Rounds 1 (TR29-TR38) and 2
(TR41-TR44) are logged in [in-game-results.md](../notes/in-game-results.md): the page with its
heading, hand names and cards, Back, card sets 2 to 9, a bad deck number, a texture dictionary
that doesn't exist, busy and restarts work. Round 3's checks that the other pages and the
catalog's Read didn't change (TR39, TR40) passed. What's left is one card set. See [Layouts & Rows](../site/translate/pages/layouts.md#minigame).

## Setup

1. Update `native-lib`, `native-translate` and `[examples]/example-translate` from `main`.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-translate
   ensure example-translate
   ```
3. In the F8 console: `setr native_translate_trace 1`, so opening and closing print a line.
4. Stand somewhere quiet, on foot, out of combat.

Report each step's ID with what you saw. A screenshot helps for TR34.

## Card set 7

| ID | Do | Expect |
| --- | --- | --- |
| TR34 | `/translate_example minigame 7`, then Back | The cards from set 7 (as seen in TR33). |
