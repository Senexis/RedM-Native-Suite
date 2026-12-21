# Items & Stamps

## Items

![Two grid cells with brand, label, picture, description and price](/screenshots/catalog/item-cells.webp)

```lua
{
    id = "beans",
    label = "Canned Beans",
    brand = "Acme",                    -- grid pages only
    subtitle = "Kentucky Saddler",     -- horse pages only
    description = "Restores a little health.", -- grid cells and the item panel
    image = { "inventory_items_mp", "consumable_baked_beans" },
    advert = { "catalog_interior", "advert_1" }, -- image pages: a full-page picture instead
    price = { cash = 0.75, was = 1, tokens = 2, label = "Price", rank = 5, text = "Sold Out" },
    stats = { { label = "Damage", value = 70, potential = 85 } }, -- single pages, up to 6
    owned = true, new = "unseen", locked = true, -- stamps, see below
    stamps = { "sale", "limitedstock" },
    enabled = true,                    -- false: Select and Buy do nothing
    itemDatabase = "CONSUMABLE_APPLE", -- fills label, description, image and price
    opens = "hats",                    -- Select opens this Native Suite menu
    data = { ... },
    prompts = { ... },
    read = { "Line one", "Line two" }, -- the Read overlay's lines; false hides Read
    debug = "Line", selection = "Line", inspect = false, -- the template's other fields, below
    -- counter only, see Opening & the Counter:
    weapon = "WEAPON_RIFLE_SPRINGFIELD", components = { ... }, weaponView = false,
    customize = "sights", model = "P_AMMOBOX01X", camera = { x, y, z, rx, ry, rz, fov },
    -- handlers: onSelect, onBuy, onView, onFocus, onBlur, onPrompt, onCustomize
}
```

- **Price**: `cash` in dollars or `gold` in bars, as for menus. `was` shows a
  "WAS $1.00" line, `text` replaces the amount, and `tokens` show on grid cells and the horse
  page. `rank` shows a "RANK 5" line. `rank = { level = 5, texture = "MENU_ICON_TICK" }`
  also swaps the [item panel](./prompts#the-item-panel)'s rank badge for a texture from the
  `menu_textures` dictionary, such as `MENU_ICON_TICK`, `MENU_ICON_CLOCK` or `MENU_ICON_LOCK`;
  a texture from another dictionary draws nothing. The fields derived from these can be set too:
  `dollars`, `cents` and `symbol` (single pages' split price and its `$`), `wasText` (the old
  price line) and `rankText` (the rank line).
- **The template's other fields**: `debug` writes the line every page template has under the
  item (`Debug`), `selection` the line under the first item (`ItemSelection`), and `inspect = true`
  sets `IsFocused`, which asks for the catalog inspection camera. They are empty and false by
  default.
- **Stats**: `label` is any text, `value` 0..100 (the white bar), `potential` 0..100 (the bar
  behind it). A stat without a label is hidden.
- **itemDatabase**: fills the same keys as for [menu items](/shop/menus/game-items), plus what the
  game's catalog shows: the item's catalog picture for its slot, its brand and its catalog
  description. `NativeCatalog.GetItemPictures(name)` gives an item's catalog picture for each
  layout.
- **opens**: Select opens that [Native Suite](/shop/) menu over the open book (`native-shop` must
  be running). The book takes no input while the menu is open. When the player backs out of the
  menu, they are back in the book at the item; holding Back closes the book too.
- `enabled` defaults to `false` for a locked or rank-locked item.

::: details Prices
![The Prices section spread: On Sale with WAS $12.50 over $8.00, Gold Bars with the gold icon, Mail Order with RANK 5, Out of Stock with a SOLD OUT stamp and text, With Tokens, Rank Locked with RANK 12 and Hold to Buy, and the item panel showing On Sale with the old price struck through before $8.00](/screenshots/catalog/prices.webp)
:::

## Stamps

An item gets these stamps from its own keys:

| Key | Stamp |
| --- | --- |
| `owned = true` | OWNED |
| `new = true` | NEW |
| `new = "unseen"` | NEW, until focus has been on the item and left it |
| `locked = true` or `price.locked = true` | LOCK |
| `price.rank` | LOCKED RANK |
| a `gold` price with no `cash` or `text` | the gold icon by the price |

OWNED wins over NEW, and LOCK over LOCKED RANK. Any other stamp goes in `stamps`, a name or a list
of names:

`sale`, `bestvalue`, `coupon`, `lastchance`, `justforyou`, `limitedstock`, `options`, `owned`,
`popular`, `soldout`, `outofstock`, `comingsoon`, `cash`, `gold`, `horsegold`, `lock`,
`lockedrank`, `new`, `unlockedrank`, `wishlist`, `collectorlocked`, `bountyhunterlocked`,
`traderlocked` and `moonshinerlocked`.

Some stamps share a place (BEST VALUE, LIMITED STOCK, COMING SOON and JUST FOR YOU top right; the
locks bottom left), so give an item only one of each place. Text stamps use the game's language.

![The Stamps section spread: Owned with the OWNED stamp, New with its star, On Sale with the SALE stamp, Sale & Best Value with two stamps, Locked, Gold Only with the gold icon, Coming Soon with its stamp and Custom Stamp with a red star in the sale stamp's place](/screenshots/catalog/stamps.webp)

### Custom stamps

A table in `stamps` takes the place of a game stamp with an image of your own:

```lua
stamps = {
    {
        like = "sale",                     -- the game stamp whose place and look it borrows
        image = { "my_dict", "my_stamp" }, -- a white shape on transparent; the color tints it
        color = { 200, 40, 40, 255 },      -- optional; the game stamp's color by default
        gold = false,                      -- optional; drawn gold, as the gold stamps are
    },
}
```

Some layouts leave stamps out of some slots; a stamp there is skipped.
