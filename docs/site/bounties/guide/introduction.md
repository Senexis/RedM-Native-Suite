# Introduction

`native-bounties` shows the game's bounty board: wanted posters with a picture, a name,
a reward line and a text, and the legendary bounty
posters with their stars. The game draws the board on the bounty poster props in the world, not
on the screen. Each poster is a handle with a setter for each property the board shows.

While the player stands at the board, `native-bounties` can show the board's own prompts:
**Next** and **Previous** move the focus from poster to poster, and **Choose Bounty Poster**,
**Read**, **Change Poster** and **Legendary Bounties** are events that carry the focused poster.

`native-bounties` decides nothing: it starts no bounty, and no prompt changes the board by
itself. Your resource picks which posters hang and what taking one does. `example-bounties` is a
working board, written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Slot** | One of the board's three places: 1 (left), 2 (middle) and 3 (right), each on its own poster prop. A slot shows one poster at a time. See [The Posters](/bounties/board/posters). |
| **Poster** | A slot's wanted poster: a style, a header, a picture, a name, a reward line and a text. |
| **Legendary poster** | A slot's legendary bounty poster: a picture of the whole poster, which carries the name, and up to five stars. |
| **Advert** | The third slot's bounty hunter advert. The game has no drawing for it: it shows a blank sheet. |
| **Showing** | Drawing the board on the poster props near the player: `NativeBounties.Show()`. |
| **Browsing** | The board's prompts while the player stands at it: `NativeBounties.Open()`. See [Browsing the Board](/bounties/board/browsing). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to hang a poster and answer a pick.
- [The Example's Board](/bounties/board/example) for a working board.
