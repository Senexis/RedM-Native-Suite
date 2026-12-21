# Introduction

`native-minigames` shows the game's table game HUD for a poker, dominoes or five finger fillet
table: the player stack at the bottom
left, with a seat for each player (its picture, money, a line saying what it did, the dealer
button, a turn timer, and its cards, tiles or lives), the totals stack at the top right with
the community cards and the pots, the score timer at the top and a rules menu. Each part is a
handle with a setter for each property the game's HUD shows.

`native-minigames` plays no game: it has no deck, no rules, no bets and no winners. Your
resource deals the cards, takes the turns and pays the pot, and sets what the HUD shows.
`example-minigames` plays Texas hold'em that way, written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Table** | The HUD for one game, opened with `NativeMinigames.Open("poker")`. One table shows at a time, for the resource that opened it. See [The Table](/minigames/hud/table). |
| **Game** | Which layout the table has: `"poker"` (6 seats, 2 cards each, 5 community cards), `"dominoes"` (4 seats, 15 tiles each) or `"fillet"` (2 seats, 5 lives each). |
| **Set** | The look of the cards (9 sets) or dominoes (6 sets). |
| **Seat** | One player in the player stack: a picture, money, a line, the dealer button, a turn timer and a hand. See [The Seats](/minigames/hud/seats). |
| **Token** | A card, a domino or a life in a seat's hand, or a community card: a texture of the set. |
| **Total** | A row of the totals stack: a text and an amount, such as **Pot** and **$5.00**. See [The Totals, Timer & Menu](/minigames/hud/totals). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show a table.
- [The Example's Poker](/minigames/hud/poker) for the example's poker.
