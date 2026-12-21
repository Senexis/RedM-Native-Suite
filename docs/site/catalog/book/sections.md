# Sections & Layouts

## Sections

```lua
{
    id = "provisions",
    label = "Provisions",      -- its index row and the header of its pages
    image = { dict, texture }, -- optional title page before its items
    advert = { dict, texture },-- a picture on its first page instead of a full title page
    layout = "grid4",          -- how its items fill pages
    items = { ... },           -- items laid out by layout
    pages = { ... },           -- or: pages laid out by hand
    sections = { ... },        -- or: sub-sections, listed on a sub-index of their own
    visible = true,            -- false: left out of the book and the index
    prompts = { ... },         -- overrides the catalog's prompts for its items
    -- handlers: onSelect, onBuy, onView, onFocus, onBlur, onPrompt, onCustomize, onTurn
    -- weaponView = false: keeps View on the panel for its items
}
```

Content becomes pages in one of two ways, which can mix across sections:

- **`items` with `layout`**: native-catalog fills pages of that layout with the items, in order: 4 per
  `grid4` page, 2 per `grid3` or `grid3b` page, 1 per single-item page. `layout` may also be a
  list that repeats (`{ "grid3", "grid4", "grid4" }`). The default is `grid4`.
- **`pages`**: each page names its layout and its items (`items = {...}` for grids,
  `item = {...}` for single-item layouts, `advert = image` for the advert cell, which shows
  the game's cover by default), for full control. A page holds as many items as its layout has
  slots; the rest are left out with a warning.

The first spread is the cover and the index. Each section's title page and pages follow. A section
with a title page (`image`) starts on a new spread, so the title page is always on the left; gaps
are filled with the game's blank note page.

- **Advert instead of a title page**: a section with `advert` opens with a `grid3` page: its first
  two items on top and the `advert` picture below. The rest of its items follow on its `layout`.
- **Sub-sections**: a section with `sections` gets a spread of its own: its title page on the
  left and a sub-index on the right. Its sub-sections follow, each as a section. One level only.
- **The index** is built by native-catalog. It lists the visible sections, at most 16 (two columns past
  8). Selecting a row turns to that section.

![The handheld catalog open in the player's hands on the index spread: the cover advert on the left and the Table of Contents on the right, with Prices pointed at between two hands](/screenshots/catalog/index.webp)

## Layouts

| Layout | Items | Item slots show |
| --- | --- | --- |
| `grid3` | 2 items on top, the page's advert below | grid fields |
| `grid3b` | the page's advert on top, 2 items below | grid fields |
| `grid4` | 4 items, 2 by 2 | grid fields |
| `single1` .. `single5` | 1 item, full page; the five differ in art layout | single fields, stats |
| `single` | 1 item, full page: the single layout the game draws the item's picture for, else `single1` | single fields, stats |
| `horse` | 1 item, full page | single fields, stats, subtitle, tokens |
| `image` | 1 picture, full page | picture, name |

**Grid fields**: `image` or `advert`, `brand` (a small line above the name), `label`,
`description`, `price` (with its `label` beside it), `was`, `tokens` and `rank`.

**Single fields**: `image`, `label`, `price`, `was`, `rank` and `stats` (up to 6 bars). `horse`
adds `subtitle` and `tokens`. Single pages have no description, brand or price label: the
[item panel](./prompts#the-item-panel) shows the description.

A single-item page with an `itemDatabase` item takes the template the item's full-page picture is
drawn for, since each picture leaves room for its own template's text.
