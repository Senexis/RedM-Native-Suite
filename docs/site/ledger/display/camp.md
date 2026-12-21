# The Example's Camp

`example-ledger` keeps a camp's ledger, in `client/camp.lua`.
`native-ledger` only shows the pages and says what the player picked: the funds, the gifts and
every rule are the example's. Its money is its own and never touches the player's.

## The book

Six pages, three spreads:

| Page | Part | Shows |
| --- | --- | --- |
| 1 | Contributions | The camp's name, the balance carried over, the newest 12 gifts (who gave, what and how much) and the camp's funds as the total. |
| 2 | Upgrades | Provisions: four levels and a restock line, with the provisions sketch. |
| 3 | Upgrades | Lodging: four levels, with the tent sketch. |
| 4 | Halves | A camp boat on top, a horse station below. |
| 5 | Halves | A chicken coop on top, leather working tools below. |
| 6 | none | Blank. |

## The upgrade rules

The example writes an upgrade with levels like this:

- Levels up to the one after the bought level show; the rest are hidden.
- The bought levels are struck through, without a price.
- The next level shows its price, and the player can buy it.
- The restock line shows a price per bought level; the lower ones are crossed out, so only the
  current level's restock can be bought.

A half's notes are struck through and its price crossed out once it's bought.

## Buying

When the player picks a price, the example finds what it buys:

| Picked | Bought when |
| --- | --- |
| A level | It's the next level, and the funds cover it. |
| A restock price | It's the current level's, and the funds cover it. |
| A half | It isn't bought yet, and the funds cover it. |

A purchase takes the price from the funds, rewrites the part and the total, and plays the
ledger's `"PURCHASE"` sound. Anything else plays `"UNAFFORDABLE"` and says why at the top left.

## Giving

`/ledger donate [dollars]` adds a row for the player and adds the money to the funds.

![Horseshoe Overlook's contributions with the player's row You, Cash, $40.00 under the others and Total Camp Funds $290.00, beside the provisions page](/screenshots/ledger/camp.webp)

## Where the book lies

`/ledger` lays the book `bookDistanceM` in front of the player, `bookHeightM` above the floor,
facing them, on a crate (`tableModel`). The game's scene stands the player that far under the
book, so the player's hands meet the pages.
