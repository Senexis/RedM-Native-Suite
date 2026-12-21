# Details

Details are what the scene shows around the list for the focused item: its description, price,
stats and so on. They are item keys, with fallbacks in the menu's `details` table. Each shows only
on [scenes](./scenes) that have that panel. Setting a detail to `false` hides it.

| Key | Value |
| --- | --- |
| `tooltip` | text, under the list. Shows on every scene but `horse_infobox`. |
| `description` | text, or `{ text = "...", dimmed = true }` |
| `info1`, `info2` | `{ text = "...", icon = image, align = "left" or "center", color = "COLOR_..." }`; `color` is for `info1` on the `menu` scene only |
| `warmth` | 0..4, or `{ level = 2, dimmed = true }`. The game draws an icon for 0, 3 and 4 only; 1 and 2 show their text alone. |
| `climate` | `"hot"`, `"average"`, `"cold"` or `"all"`, or `{ rating = "cold", dimmed = true, opacity = 1 }` (`opacity` is the game's `Opacity` field, `1` by default). Never shown together with `warmth`. |
| `price` | see [Price](#price) |
| `horseStats` | `{ speed = bar, acceleration = bar, handling = text }` |
| `horseInfo` | `{ type = text, breed = text, coat = text, gender = text }` |
| `vehicleStats` | `{ maxSpeed = text, acceleration = text, steering = text }` |
| `vehicleDescription` | text |
| `weaponStats` | `{ power = w, range = w, accuracy = w, fireRate = w, reload = w }`, see [Weapon stats](#weapon-stats) |
| `saddleStats`, `stirrupStats` | lists of [stat rows](#stat-rows) |
| `recipe` | see [Recipes](#recipes) |
| `effects` | see [Effects](#effects) |
| `business` | see [Business](#business) |
| `slider` | see [Sliders](./adjustables#sliders) |
| `infoBoxTitle` | text, the title of the info-box scenes |

::: details vehicleStats
![The vehicle panel demo: Max Speed Fast, Acceleration Average and Steering Responsive over the price, with the control rows that set them](/screenshots/shop/panels/vehicle.webp)
:::

## Price

![The price footer reading $0.85, with a line of text under it](/screenshots/shop/price-footer.webp)

```lua
price = { cash = 12.5, was = 15, label = "Price" }
```

A price needs at least one of `cash` (dollars: `12.5` shows $12.50, `0` shows "Free"), `gold`
(whole bars) or `text`. With both `cash` and `gold`, the footer shows cash first. These keys are
all optional:

| Key | Shows |
| --- | --- |
| `was` | The old price, struck through, in the same currency. |
| `tokens` | A token count. |
| `locked` | A lock icon. |
| `rank` | A rank badge with this number, or `{ level = 12, texture = "MENU_ICON_TICK" }` with a texture of the `menu_textures` dictionary, the one the badge (`shop_rank`) loads, such as `MENU_ICON_TICK`, `MENU_ICON_CLOCK` or `MENU_ICON_LOCK`; a texture of another dictionary draws nothing. |
| `affordable = false` | Dims every part of the price, tokens too. |
| `dim = true` | Dims the cash or gold amount but not the tokens. |
| `label` | Text left of the price. The game's "Price" by default; `""` leaves it empty. |
| `text` | Text instead of a price, such as `"Sold Out"`. |
| `dollarsPerGold` | How many dollars one gold bar is worth when this price is [converted to gold](#gold). `Config.dollarsPerGold` (25) by default. |

A price shows on the row too: a priced row with no `style` is an [inventory row](./styles#prices-on-rows)
whenever that row can draw every key it sets. The inventory row shows the cash or gold amount
only: `tokens` and the "Free" of a zero price show in the footer alone (a free price reads "$0.00"
on the row). A `text` price shows as the right text of a row that has one, unless the item sets
its own `rightText`. The game writes the amounts on the row and in the footer itself, with no
thousands separator: $1000.00, where [`NativeShop.FormatMoney`](/shop/guide/formatting) writes
$1,000.00.

### Buying is held

Select on a priced row has to be held when its total (with the [quantity](./items#quantity)) is
over $25 (`Config.holdToBuyOverCash`) or it is in gold, so nothing is bought by accident. A row's
own `prompts.select.hold` wins either way. Owned rows buy nothing and are never held.

### Gold

A cash price can be paid in gold: over $25 (`Config.convertOverCash`), Toggle reads the game's
"Use Gold" and switches the price to gold, then "Use Cash" switches it back. A price with only gold
never converts to cash.

![A stables menu where a gold-only horse shows its gold price on the row and in the footer](/screenshots/shop/stables-horses.webp)

```lua
{ label = "Rifle", price = { cash = 60 } }                     -- $60, or 3 gold
{ label = "Saddle", price = { cash = 40, gold = 1 } }          -- its own gold amount
{ label = "Lantern", price = { cash = 30, dollarsPerGold = 10 } } -- 3 gold at its own rate
{ label = "Ticket", price = { cash = 40 }, convert = false }  -- cash only
```

- Gold is the cash divided by the rate (`dollarsPerGold`, or `Config.dollarsPerGold`), rounded up
  to whole bars, as the game shows gold. `was` converts with it.
- A price that sets both `cash` and `gold` can always switch, whatever its amount.
- The row, the footer and the hold follow the currency picked, and every event of the row carries
  `event.currency` (`"cash"` or `"gold"`) and `event.amount` (the total in that currency), so
  `onSelect` knows what to take.
- `convert = false` turns it off for a row, and so does a row or menu that handles Toggle
  (`onToggle`) or sets its `toggle` prompt.

## Bars

Horse `speed` and `acceleration` are a number 0..10 (white pips) or
`{ value, min = 0, max = 10, capacity, equipment }`. `equipment` adds yellow pips after the
value, up to the equipment value (what the horse's gear adds); `capacity` adds gray pips up to the
most it can reach.

![Horse speed and acceleration pips with a handling text, above a gold price](/screenshots/shop/horse-stats-gold.webp)

::: details Equipment and capacity pips
![The horse panel demo: speed 6 and acceleration 5 with a yellow gear pip and gray room-to-grow pips, under the control rows that set them](/screenshots/shop/panels/horse.webp)
:::

## Weapon stats

![Five weapon stat bars above a footer that reads Owned](/screenshots/shop/weapon-stats-owned.webp)

Each stat is a number 0..100 (a white bar), or `{ value = 45, current = 30, preview = 60 }`:

- `value` is the stat at the weapon's full potential.
- `current` is what is left as the weapon wears: white up to `current`, gray from there up to
  `value`, the part cleaning brings back. Defaults to `value`.
- `preview` is the stat with a change the player is looking at, such as another scope. Higher
  than `value`: the gain shows gray up to `preview`. Lower: the white bar stops at `preview` and
  the loss shows red up to `value`.

A stat at 0 grays its label.

## Business

![A moonshiner menu with business rows and the business footer of three images and a text](/screenshots/shop/moonshine-production.webp)

The `menu` scene's footer:

```lua
business = { text = "Ready to sell", goods = { "toast_mp_roles", "BUTCHER_TABLE_GOODS" } }
```

- `text` and the `materials`, `production` and `goods` images: an image left out shows the
  game's own.
- The footer has no price: buying reads the item's own `price`. The game's delivery stat lines
  (Total Goods, Wagon Size, Wagon Capacity, Delivery Amount) and the footer's own price draw
  nothing in this menu, so they take no keys.

::: details The footer alone
![The business panel demo: three stage images joined by + and = over the text Materials, production and goods](/screenshots/shop/panels/business.webp)
:::

## Stat rows

Saddle and stirrup stats are lists of rows: `{ label = "Weight", text = "Light" }` or
`{ label = "Comfort", bar = 60 }`, plus `icon`, `endIcon` (an image with `color`), `red` and
`rank` (a rank badge with this text).

- `bar` is 0..100 and shows as 10 pips. Use `text` or `bar` on a row, not both.
- With `bar`: `equipment` (0..100, yellow pips after the bar) and `capacity` (0..100, faded pips
  up to it).
- `red = "value"` turns the value red, `red = "row"` the whole row.

Saddle and stirrup stats are one or the other ([views](./scenes#views)); stirrup stats also show
the `horseStats` bars.

![The saddle stat rows Weight, Comfort and Durability as pips over the price, under the demo's control rows](/screenshots/shop/panels/saddle-stirrup.webp)

## Recipes

```lua
recipe = {
    entries = {
        { name = "Hide", image = { "inventory_items_mp", "provision_hide" }, count = 2 },
        { name = "Feathers", image = { "inventory_items_mp", "provision_feather" }, enabled = false },
    },
    buyers = { { name = "Butcher", image = { "generic_textures", "tick" } } },
}
```

- `entries` lists ingredients and `buyers` lists buyers. An item may have both: they share one
  spot and Option switches between them.
- An entry is `{ name, image, count, enabled }`. `enabled = false` fades the image,
  `count = false` hides the count, and `hidden = true` leaves the entry's image out.
- `title` picks the footer title: `"ingredients"`, `"info"` or `"buyers"`; by default the title
  of the list shown.
- The recipe and the description share the screen too: Info switches to the description.
- The footer has room for 4 entries; more fall off screen.

![The Recipe footer: three ingredient pictures with counts 2 and 1 and a faded third, named Corn, Sugar and a gray Fruit](/screenshots/shop/panels/recipe.webp)

## Effects

Keys `health`, `stamina`, `deadeye`, `healthCore`, `staminaCore`, `deadeyeCore`,
`healthHorse`, `staminaHorse`, `healthCoreHorse` and `staminaCoreHorse`. An effect is a level
number or `{ level = 2, duration = 1..4 }`. `health` is the bar, `healthCore` the core.

![Two effect icons above an item description](/screenshots/shop/effects-description.webp)

::: details Horse provisions
![The stables' provisions on the All tab: priced rows from Apple to Horse Stimulant, four effect icons for the focused Apple, its description, the price and the footer None bought yet](/screenshots/shop/stables-provisions.webp)
:::

## Details that clash

The game's UI does not make room: some combinations draw on top of each other or push the price
off screen. The core does not block them, because what fits depends on the item, but debug mode
warns:

| Scene | Clash |
| --- | --- |
| `palette` | Stats cover the palette strip. |
| `saddle` | Stats cover `info2`. |
| `weapon` | `description`, `info1`, `info2`, `climate` and `warmth` cover the weapon bars: use them only on items without `weaponStats`. |
| `menu` | `business` covers the `info1` icon and clashes with `description`. |
| `effects`, `weapon` | A long `tooltip` plus every stat pushes the price off screen. |
| `effects`, `grid` | `description`, `info1`, `info2` and `warmth` or `climate` together do not fit: on `effects` with a long list they push the tabs over the title and the price off screen, on `grid` they run up into the tiles. |

## Horse icons

The health and stamina cores and the bonding icon above the horse stats always show the horse the
player last rode. They are the game's own data and cannot be changed from script.
