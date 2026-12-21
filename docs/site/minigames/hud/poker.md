# The Example's Poker

`example-minigames` plays Texas hold'em at a table of bots. Everything is the example's: the deck, the blinds, the bets, the bots'
choices and who wins. `native-minigames` only shows the keys it sets. Its money is only shown:
nobody pays or wins anything.

| Step | What the HUD shows |
| --- | --- |
| Sit down | Five seats by default, `poker.seats` (you first, at the bottom), each with **$20.00**, and the rules menu filled. |
| Blinds | The dealer button moves on; the next two seats show **25¢, Small blind** and **50¢, Big blind**, and the pot row **Pot** holds them, with **Your stack** under it. |
| Deal | The five community cards show face down at the top right. Two cards go to each seat, one at a time: yours face up, the bots' face down (`faceDown`). A seat shows its money or its hand, never both (`moneyVisible` off shows the hand), so every seat in the hand shows its cards, and your money is the **Your stack** row under the pots. A seat out of money shows its money. |
| A turn | The seat lights up (`active`, `current`), its timer fills and drains with its pulse. A bot thinks for 1.5 seconds; you have 20 seconds and three prompts of the example's own: **Fold**, **Check** or **Call**, **Bet** or **Raise to**, on the `INPUT_MINIGAME_POKER_*` controls with the `minigamepoker` control context on. When your time runs out you check, or fold to a bet. |
| An action | The seat's line says what it did: **Checked**, **50¢, Called**, **$1.00, Raised**, **$3.50, All-in**, **Folded** (the row greys out, and a bot's row shows its money again). |
| Streets | The flop, turn and river turn the community cards face up, three, then one, then one, with a betting round after each. |
| Side pots | Once a player is all-in for less, the rows read **Main pot** and **First side pot** onward. |
| Showdown | The seats still in turn their cards face up and name their hand (**Pair of Kings**); the winners' lines read **Pair of Kings, wins $5.00**. A hand won by folds reads **Wins $5.00**, and the winner's cards stay hidden: a bot's row shows its money. |

The game ends when you or every bot runs out of money, or with `/poker leave`. The hands are
ranked and named in the example's `client/cards.lua`: high card, pair,
two pair, three of a kind, straight (the ace counts low too), flush, full house, four of a kind,
straight flush and royal flush, with kickers breaking ties and split pots shared.

## Dominoes & five finger fillet

`/dominoes` deals seven of the 28 double-six tiles to each of four seats and plays a block game:
each seat plays a tile on an open end of the line, or passes, and the first to empty its hand
scores the pips left in the others. Your seat shows your tiles; the bots' show their points, and
the totals stack the line's open ends and their sum. The domino sets have no face down tile (each
`dominos_set_<n>` holds only the 28 faces, `DOMINO_0_0` to `DOMINO_6_6`), so the bots' tiles and
the boneyard don't show.

![The dominoes player stack: three bot seats showing 0 points with Played and Passed lines, and the player's seat at the bottom showing two tiles](/screenshots/minigames/dominoes-seats.webp)

`/fillet` shows the knife game's HUD for you and an opponent: five lives each over the hand
background, and the score timer counting each round down with both scores. The example plays no knife game; each round only decides at random who slipped, striking a life.
