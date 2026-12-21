# Reading the Book

## Opening

```lua
local ok, reason = NativeLedger.Open({
    coords = vector3(x, y, z), -- where the book lies: on a table about a meter above the floor
    heading = 90.0,            -- the way the book faces, in degrees
    page = 1,                  -- the page it opens at
    interrupts = { combat = false }, -- optional: checks over the config, or false for none
    onSelect = function(event) end, -- { handle, page, mouse }
    onFocus = function(event) end,  -- { handle, page, mouse }
    onTurn = function(event) end,   -- { page }
    onClose = function(event) end,  -- { reason, shown }
})
```

The book is laid at `coords`, and the player steps up to it and opens it with the game's anim. The game's scene stands the player 1.066 meters under the book, so
lay it on something about that high, such as a crate or a table. The player's weapon goes into its
holster as the book opens, and stays there after it closes. A camera then cuts to
the open spread, looking down on it with a slight hand shake, and the radar hides until the book
closes. While the player points at a price the camera drifts a little left and up, and back when nothing is pointed at.

The book takes native-lib's `InfoBox` hold while it is open, so another resource's info card
(native-shop's cards, native-fishing's fish card) steps back until it closes.

`Open` returns `false` and a reason when the book doesn't open: `"busy"` (a book is open
already), `"disabled"` (a resource turned the suite's UIs off), `"bad place"` (`coords` isn't a
vector3 or a table with numeric `x`, `y` and `z`), `"stopped"` (`native-ledger` isn't started),
`"error"` or an interrupt's reason. `heading` defaults to `0.0`, and `page` is kept within the
book's pages (1 by default).

## Controls

| Control | Prompt | What it does |
| --- | --- | --- |
| `INPUT_GAME_MENU_TAB_LEFT` | Previous Page | Turns back a spread. Shows past the first spread. |
| `INPUT_GAME_MENU_TAB_RIGHT` | Next Page | Turns to the next spread. Shows before the last spread. |
| Arrows | none | Point at the previous or next price on the spread. |
| Mouse | none | Points at the price under the pointer. |
| `INPUT_GAME_MENU_ACCEPT` | Purchase | Picks the price the player points at. Shows on a price. |
| Click (`INPUT_CURSOR_ACCEPT`) | none | Picks the price under the pointer. |
| `INPUT_GAME_MENU_CANCEL` | Finish | Closes the book. |

The prompts show at the bottom right under the title **Ledger**,
and hide while a page turns. While the book is open the ledger sets the game's `Ledger` control
context each frame, and blocks moving, attacking and the wheels.

![The Lodging page beside the Camp Boat and Horse Station halves, with their sketches and prices, and the prompts Previous Page, Next Page and Finish under the title Ledger](/screenshots/ledger/upgrades.webp)

The player can point at each price that shows on the spread, in reading order: the left page,
then the right, each from the top half, through the levels and the restock line to the bottom half.
A price shows when its part and the price are visible and the price isn't `""`. The price pointed
at is circled in pencil. When it stops showing, such as a level's price you set to `""` once it is
bought, the pointer moves to the next price that shows (or the one before, at the end), and
`onFocus` tells you.

### The mouse

On a keyboard and mouse the game's pointer shows over the book while it is open, as it does over
the catalog. The ledger's UI maps the pointer onto the book's pages through its render target
(the book's entity goes in `Ledger.LedgerEntityIndex`) and marks the price under it as
`Hovered`; the ledger then points at that price, with a hand pointer, and a click picks it. Only
a price that shows can be pointed at this way. Moving the pointer off every price keeps the last
one pointed at, as the arrows do. Contribution rows have no `Hovered` in the game's UI, so the
pointer passes over them.

## Events

| Callback | Gets | When |
| --- | --- | --- |
| `onFocus` | `{ handle, page, mouse }` | The player points at another price. `handle` is that price's level, restock price or half; `mouse` is `true` when the pointer moved there. |
| `onSelect` | `{ handle, page, mouse }` | The player picks the price they point at. `mouse` is `true` for a click. Nothing else happens: your resource decides. |
| `onTurn` | `{ page }` | The player turned to another spread; `page` is its left page. |
| `onClose` | `{ reason, shown }` | The book closed. |

`NativeLedger.GetFocus()` gives the handle the player points at while the book is open.

The ledger plays the game's sounds: one as the book opens and closes, and
one for each arrow. `onSelect` plays none, so you can play `"PURCHASE"` or `"UNAFFORDABLE"` from
the `"Ledger_Sounds"` set, as `example-ledger` does.

## Closing

| Reason | When |
| --- | --- |
| `"player"` | The player pressed Back. |
| `"script"` | The resource that opened it called `NativeLedger.Close()`. |
| `"error"` | An asset didn't load in time, the book couldn't be laid or its flow block entered, or the open anim didn't reach the book in time, as when the player is held in another task. For the last, the player is told they can't use it right now. |
| `"stop"` | native-ledger or the resource that opened it stopped. |
| `"disabled"` | The ledger was turned off for the player. |
| an interrupt's reason | One of the [interrupts](/lib/guide/interrupts), such as `"dead"`. |

The player closes the book with the game's anim, and the book is taken away. A close before the
book has opened (`shown` is `false`) ends it at once, without the anim.

::: warning Not fully checked
The female player's anim and the camera's moves follow the game's scripts. The mouse pointing
has not been checked in game.
:::
