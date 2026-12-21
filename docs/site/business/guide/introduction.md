# Introduction

`native-business` shows the game's own Red Dead Online business HUDs, the small panels at the top
right of the screen: the **trader**'s materials and goods bars with the production status, the
**camp stew pot**'s quality, and the **moonshiner**'s mash, flavor and bottles. It also opens the
butcher table's **trader menu**, where the player donates materials, orders supplies and starts
deliveries. No NUI: only the game's UI files.

## How it works

- A **board** is one business's panel. `NativeBusiness.Show` puts one on screen and gives back a
  board object to change or hide it.
- There is one board at a time, because the panels share their spot. Showing a board replaces
  the one on screen, whichever resource showed it. See
  [Who Owns the Board](/business/boards/ownership).
- Your resource keeps the business: its stock, timers and deliveries. A board only shows what you
  give it. `board:Update(parts)` changes only the keys it names.
- Every text on the panels is the game's own, picked by value, so there are no texts to give.
- The board only writes what changed, and nothing runs while it is on screen. The game hides it
  wherever it hides the rest of the HUD.

## Businesses

| Business | Shows | Page |
| --- | --- | --- |
| `"trader"` | Materials and goods bars, and "Operational" or "Halted". | [Trader](/business/boards/trader) |
| `"stewPot"` | The camp stew's quality. | [Stew Pot](/business/boards/stew-pot) |
| `"moonshine"` | Mash and bottles bars, and the flavor or its time bar. | [Moonshine](/business/boards/moonshine) |

Every bar is the same small table; see [Bars](/business/boards/bars).

## The trader menu

`NativeBusiness.OpenTrader` opens the game's butcher table menu: the materials, production and
goods rows, the delivery's stats and price, and the game's footer lines, with prompts your
resource answers. It can show the trader board beside it. See
[Trader Menu](/business/menus/trader-menu).

## Where to go next

- [Installation](./installation) to get the boards running.
- [Quick Start](./quick-start) for your first board.
- [NativeBusiness](/business/reference/api/native-business) for every call.
