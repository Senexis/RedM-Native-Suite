# Row Styles

An item's `style` picks the game's row template. Styles mix freely within one height group: any
short styles together, or any tall ones together. Mixing short and tall rows in one list makes
the game's UI jump back to the top, so the core warns about it. Tiles only exist on the `grid`
scene.

![Eight color tiles on the grid scene](/screenshots/shop/palette.webp)

*`tile` rows on the `grid` scene.*

| Style | Height | Picked automatically when |
| --- | --- | --- |
| `text` | short | default |
| `stepper` | short | the item has `options`, a `range` or a `toggle` |
| `palette` | short | the item has `palette` |
| `inventory` | short | the item has a cash or gold `price` and every row key it sets is one the inventory row draws |
| `stable` | short | |
| `saddle` | short | |
| `hair` | tall | |
| `coupon` | tall | |
| `business` | tall | |
| `tile` | grid | always, on the `grid` scene (the only style there) |

A menu's `style` applies to every item that sets none, before the price rule.

::: details hair
![Two hair rows with large pictures; the focused Side Part shows its text, Short and neat](/screenshots/shop/styles/hair.webp)
:::

::: details coupon
![Two coupon rows with large pictures; the focused Provisions Offer shows its text, 10% off provisions](/screenshots/shop/styles/coupon.webp)
:::

::: details business
![Two tall business rows with pictures; the focused Moonshine Shack shows its status line, Ready to sell](/screenshots/shop/styles/business.webp)
:::

::: details tile
![Four tiles on the grid scene: one with a tick and one with the owned stamp](/screenshots/shop/styles/tiles.webp)
:::

### Prices on rows

![An inventory row, Lantern, with the slot tick, a $4.25 price and a rank 12 lock badge, over the demo's rows that change it](/screenshots/shop/styles/inventory.webp)

*An `inventory` row with `price`, `slot` and `rank = 12`.*

A price belongs in the inventory row's own price field: it shows on the row, and the footer shows
it in the scene. So a priced item with no style of its own (on a menu with none) becomes an
inventory row, as long as the inventory row draws every row key the item sets: `label`, `enabled`,
`price`, `locked`, `owned`, `equipped`, `slot`, `rank`, `sale` and `new`. A
[quantity](./items#quantity), a slider and every detail work on any style.

The inventory row has no stepper, right text, icon or saddle, so an item with `options`, a
`range`, a `toggle`, an `input`, a `palette`, `rightText`, `icon` or `onHorse` keeps its style and
shows its price in the footer only. Use `rightText` for information, never for a price: in
[debug mode](/shop/guide/debugging) the core warns about a dollar amount in `rightText` or `text`, and
about `style = "text"` on a priced row the inventory row could draw.

## Row keys

Every style has `label`, except `tile`: a tile shows no text. The other keys a row shows depend on its style:

| Key | Styles | Type | Shows |
| --- | --- | --- | --- |
| `rightText` | text | text | Text on the right. |
| `icon` | text | image | An icon on the right, where the right text is. |
| `icon` | stepper, palette | image | An icon (palette: the color box). |
| `onHorse` | text, tile | bool | The saddle icon. |
| `sale` | text, stepper, palette, inventory, stable, saddle | bool | The sale icon on the left. |
| `new` | all | bool or `"unseen"` | The star. See [Unseen items](./items#unseen-items). |
| `equipped` | text, palette, inventory, tile | bool | A tick (inventory: only with `owned`, turning it white). |
| `rank` | stepper, inventory | number, or `{ level, texture }` | A lock badge with the rank; `texture` replaces the lock: a texture of the `menu_textures` dictionary, the one the badge (`shop_rank`) loads, such as `MENU_ICON_TICK`, `MENU_ICON_CLOCK` or `MENU_ICON_LOCK`; a texture of another dictionary draws nothing. |
| `options`, `value`, `wrap` | stepper | see [Options](./adjustables#options) and [Value Rows](./values) | The stepper text: the chosen option, a range's number or a toggle's On or Off. |
| `stepperIcon` | stepper | image, or a list (one per option) | An icon in place of the option text. The game draws it small (about 8 px), and its arrows stay white on a grayed-out row. |
| `palette` | palette | see [Palettes](./adjustables#palettes) | The swatch strip. |
| `price` | inventory | `{ cash = n }` or `{ gold = n }` | The price on the row. |
| `locked` | inventory, tile | bool | A lock. |
| `owned` | all | bool | See [Owned items](./items#owned-items). |
| `slot` | inventory, stable, saddle | image with `color` | A colored slot icon on the left. |
| `addSlot`, `back` | stable, saddle | image with `color` | An icon over the slot, and one on the right. |
| `image` | hair, coupon, business, tile | image, or a [generated swatch](./adjustables#generated-swatches) | The large icon or tile image. |
| `text` | hair, coupon, business | text | Text beside or under the label. |
| `tick` | hair | bool | The owned tick. |
| `quantity` | hair, coupon | number | A count on the image. |
| `full` | hair, coupon | bool | The count in red, for "can't hold more". |
| `timer` | coupon, business | bool | A clock. |
| `color` | coupon, business | color name | The label's color. |
| `progress` | business | number 0..1 | A background bar. |
| `leftImage`, `rightImage` | tile | image | A small image on the left; a big one at the bottom, where the game shows its owned stamp. |
| `number` | text, stepper, stable, saddle | whole number (1-99 shows) | A [number badge](#number-badges) on the right. |

Some keys share a spot and draw over each other; debug mode warns about them:

- On text rows, the star (`new`) and `sale` share a spot, and so do `rightText`, `icon`,
  `onHorse` and `equipped`. `number` draws over `rightText` and takes `icon`'s place; the tick
  and saddle sit to its left.
- On saddle rows the star draws over `slot`.
- A coupon's `quantity` draws over its `timer` clock.

## Number badges

`number` shows a round badge with a number from 1 to 99 on the right of the row, from the core's
own `menu_numbers` texture dictionary. Use it for counts instead of `rightText`:

```lua
{ label = "Letters", opens = "letters", number = 3 }

item:SetNumber(12)                -- or item:Set("number", 12), or item:Update({ number = 12 })
item:SetNumber(NativeShop.unset)  -- hides the badge
```

- It draws in the row's image on the right: `icon` on text and stepper rows (right of the
  stepper), `back` on stable and saddle rows. A row that sets that image itself shows its own
  image, and debug mode warns.
- The badge stays white on a grayed-out row.
- Palette, inventory, tile and the tall rows (hair, coupon, business) have no badge; debug mode
  warns that the style doesn't show the key.
- 0 or less hides the badge. Above 99 shows 99, and the core prints a warning in the F8
  console.
- The badge is also a plain image: `{ "menu_numbers", "7" }` works anywhere an image does.
- [`count`](./kept-rows#counts) uses the badge to show how many rows a menu has.
