# The Pages

The book has 2 pages by default; the book's handle sets how many:

```lua
NativeLedger.GetBook():SetPages(6) -- three spreads
```

Odd pages lie on the left, even pages on the right. Each page can show three parts, which you
turn on with their `visible` key: the contributions, the upgrades, and a top and a bottom half.

```lua
local page = NativeLedger.GetPage(1)
page:GetContributions()   -- the page's list of who gave what
page:GetUpgrades()        -- the page's upgrade with levels
page:GetHalf("top")       -- or "bottom": half a page with one upgrade
```

Every handle takes `Set(key, value)`, `Set(table)`, `Update(patch)`, `Get(key)` and a
`Set<Key>`/`Get<Key>` pair per key, such as `SetTitle` and `GetTitle`. Nil gives a key back to its
default, and `NativeLedger.unset` clears one in a patch. The last resource to set a key wins, and
when a resource stops, the keys it set go back to their defaults. A change shows at once while its
page is on the open spread.

Texts take a string, a text value or `false` for none. A value of the wrong kind is refused: the
setter returns `false` and warns in the F8 console. Prices show as they are given, such as
`"$12.50"`. A sketch is a texture dictionary's name, the same as its texture's, such as `"LEDGER_CAMP_PROVISIONS"`.

## Camp money

The book's handle also takes two camp money fields: `campMoney`, the
camp's funds in dollars, and `campLevel`, the supplies level line beside them. Both are written
while the book is open, and are `false` (empty) by default. `campMoney` takes dollars from 0 or
`false`, `campLevel` a text or `false`, and `pages` a whole number from 1.

```lua
NativeLedger.GetBook():Set({ campMoney = 125.5, campLevel = "Level 2" })
```

The game draws them in its camp cash panel on the HUD. That panel stays hidden while the book is
open, so the fields have no visible effect then.

## Contributions

`page:GetContributions()`: a title, the balance carried over, 12 rows and a total.

| Key | Default | Meaning |
| --- | --- | --- |
| `visible` | `false` | Whether the contributions show on the page. |
| `title` | none | The title, such as the camp's name. |
| `carriedVisible` | `false` | Whether the balance carried over shows, under the title. |
| `carried` | `""` | The balance carried over. |
| `totalVisible` | `false` | Whether the total shows, at the bottom. |
| `total` | `""` | The total, such as the camp's funds. |

### Rows

`contributions:GetRow(1)` to `GetRow(NativeLedger.ROW_COUNT)` (12):

| Key | Default | Meaning |
| --- | --- | --- |
| `visible` | `false` | Whether the row shows. |
| `name` | none | Who gave. |
| `description` | none | What they gave. |
| `price` | `""` | How much. |

## Upgrades

`page:GetUpgrades()`: a title, a subtitle, a sketch, 4 levels and a restock line.

| Key | Default | Meaning |
| --- | --- | --- |
| `visible` | `false` | Whether the upgrades show on the page. |
| `title` | none | The upgrade's name. |
| `subtitle` | none | A line under it. |
| `sketch` | `false` | The sketch's texture, or `false` for none. |
| `restock` | `false` | Whether the restock line shows, under the levels. |
| `restockDivider` | the UI's | The restock line's divider texture. |

### Levels

`upgrades:GetUpgrade(1)` to `GetUpgrade(NativeLedger.UPGRADE_COUNT)` (4):

![A struck-through level over the next level, whose price $100.00 is circled in pencil](/screenshots/ledger/upgrade-hover.webp)

*A bought level with `crossedOut`, and the next level's price circled while the player points at it.*

| Key | Default | Meaning |
| --- | --- | --- |
| `visible` | `false` | Whether the level shows. |
| `title` | none | The level's name. |
| `notes` | none | A line under it. |
| `crossedOut` | `false` | Whether the level is struck through, as once it's bought. |
| `crossOut` | the UI's | The texture of the line that strikes it through. |
| `price` | `""` | Its price; `""` or `false` shows none, and the player can't point at it. |
| `priceVisible` | the UI's | Whether the price shows. |
| `priceCrossedOut` | `false` | Whether the price is crossed out. |
| `priceCrossOut` | the UI's | The texture of the line that crosses the price out. |

### Restock prices

`upgrades:GetRestock(1)` to `GetRestock(4)`, along the restock line:

| Key | Default | Meaning |
| --- | --- | --- |
| `visible` | `false` | Whether the price shows. |
| `price` | `""` | The price. |
| `crossedOut` | `false` | Whether it is crossed out. |
| `crossOut` | the UI's | The texture of the line that crosses it out. |

## Halves

`page:GetHalf("top")` or `page:GetHalf("bottom")`: one upgrade on half a page.

| Key | Default | Meaning |
| --- | --- | --- |
| `visible` | `false` | Whether the half shows. |
| `title` | none | The upgrade's name. |
| `notes` | none | A line under it. |
| `sketch` | `false` | The sketch's texture, or `false` for none. |
| `crossedOut` | `false` | Whether the notes are struck through, as once it's bought. |
| `price` | `""` | Its price. |
| `priceVisible` | the UI's | Whether the price shows. |
| `priceCrossedOut` | `false` | Whether the price is crossed out. |
| `priceCrossOut` | the UI's | The texture of the line that crosses the price out. |

A key whose default is "the UI's" isn't written until you set it, so the ledger's own UI decides
how it shows.

## The sketches

The ledger's UI has these textures, each a dictionary of the same name:

| Texture | Shows |
| --- | --- |
| `LEDGER_CAMP_PROVISIONS` | Provisions |
| `LEDGER_CAMP_TENT` | A tent |
| `LEDGER_CAMP_BOAT` | A rowboat |
| `LEDGER_CAMP_CHICKENS` | Chickens |
| `LEDGER_CAMP_HORSE_STATION` | A horse station |
| `LEDGER_CAMP_LEATHER_WORKING_TOOLS` | Leather working tools |
| `LEDGER_CAMP_MEDICINE` | Medicine |
| `LEDGER_CAMP_MUNITIONS` | Munitions |
| `LEDGER_CAMP_LINE_01` to `LEDGER_CAMP_LINE_04` | Lines that strike a level through |
| `LEDGER_CAMP_LINE_CROSSED_01` | A line that crosses a price out |
| `LEDGER_CAMP_LINE_CIRCLED_01` | A circle around a price |

::: warning Not checked in game
The strike-through, the crossed-out restock and the pencil circle have been seen working in game,
with these keys left at the UI's defaults. Not checked: setting each texture here by name, which
of the four `LEDGER_CAMP_LINE_01` to `_04` the UI picks, the look of each line texture, and the
look of each sketch.
:::
