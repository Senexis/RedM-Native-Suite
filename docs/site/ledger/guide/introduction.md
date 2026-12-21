# Introduction

`native-ledger` shows a ledger book: the player walks up to the book on
a table, opens it and reads it, turning the pages. The book lists who gave what to the camp, and
the upgrades the camp can buy, struck through once bought. Each part of each page is a handle with
a setter for each property the game's ledger shows.

![The open ledger: the camp's contributions and total funds on the left page, the provisions upgrade with its levels, sketch and restock line on the right](/screenshots/ledger/ledger.webp)

`native-ledger` decides nothing, and it never takes money: when the player points at a price or
picks it, your resource hears of it and decides what happens. `example-ledger` keeps a camp's
ledger that way, written for a server to copy.

::: tip A game asset
The ledger's assets load in the game session that RedM runs. If
the book opens blank or `onClose` gets `"error"`, see [Debugging](/ledger/guide/debugging).
:::

## Concepts

| Word | Meaning |
| --- | --- |
| **Book** | The ledger on a table, which the player reads. One shows at a time. Its handle holds how many pages it has. |
| **Page** | A page of the book. Odd pages lie on the left, even pages on the right. |
| **Spread** | The two pages that show at once, such as pages 1 and 2. |
| **Contributions** | A page's list of who gave what: a title, the balance carried over, 12 rows and a total. |
| **Upgrades** | A page's upgrade with levels: a title, a sketch, 4 levels with notes and prices, and a restock line. |
| **Half** | Half a page with one upgrade: a title, notes, a sketch and a price. A page has a top and a bottom half. |
| **Price** | A price the player can point at with the arrows and pick with Accept. |

See [The Pages](/ledger/display/pages) for every part and key.

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to fill a page and open the book.
- [Reading the Book](/ledger/display/reading) for the controls and events.
