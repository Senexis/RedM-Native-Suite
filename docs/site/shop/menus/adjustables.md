# Options, Sliders & Palettes

Left and right on a row change its value on rows with options, a palette or a slider (and on the
ranges and toggles of [Value Rows](./values)), and `onChange` runs after the screen is updated,
or once the player stops with [debounce](./values#debounce). To refuse a change, set the value back in the
handler. Then, on any row, `onAdjust` runs with `direction` -1 or 1, so a row with nothing to
adjust can still use left and right. A grayed Adjust prompt (`adjust = { enabled = false }`)
blocks both.

## Options

Stepper rows pick one of a list of texts:

```lua
{
    label = "Size",
    options = { "Small", "Medium", "Large" },
    value = 2,    -- 1-based, default 1
    wrap = true,  -- default; false stops at the ends (both arrows still show)
    onChange = function(event)
        print(event.value, event.option) -- 3, "Large"
    end,
}
```

An option can also be a table, `{ label, description, tooltip, prompts }`, whose
[details](./values#option-details) show while it is chosen, or `{ label, permission, enabled, reason }`
for one the player can step to but not use, such as one only admins may pick. While it is chosen, its text grays out,
Select, Option and Toggle do nothing and the tooltip says why; see
[Checks & Results](./results#options-that-can-t-be-used).

## Sliders

On the `slider` scene, an item's `slider` shows a row of pips:

```lua
slider = { value = 4, max = 10, reachable = 8 }
```

`max` is the pips shown (1 to 10, default 10) and `reachable` the highest the player can go
(default `max`; pips above it are gray). The value stays within 1..`reachable` and stops at the
ends. `enabled = false` shows the slider grayed. A menu's `details.slider` is the default for items
without their own `slider`; `slider = false` on an item hides it.

![A Length slider at 4 of 10: seven white pips up to reachable 8, the rest gray, over the price](/screenshots/shop/panels/slider.webp)

## Palettes

Palette rows hold a strip of color swatches. The strip shows on the `palette` scene; elsewhere
left and right change the value and the row's color box only.

```lua
{
    label = "Bandana",
    palette = {
        value = 3,  -- 1-based
        swatches = {
            { "swatches", "swatch_red", name = "Red" },
            { "swatches", "swatch_blue", name = "Blue", owned = true },
            { "swatches", "swatch_gold", name = "Gold", locked = true, new = true, prompts = { select = "Unlock" } },
        },
    },
    onSelect = function(event)
        print(event.value.name) -- the chosen swatch
    end,
}
```

- Each item has its own swatches and value.
- A swatch's `prompts` override the item's while it is chosen, and a `locked` swatch grays Select
  unless its own `prompts.select` says otherwise.
- `owned`, `equipped` and `new` mark a swatch, and `enabled = false` grays it in the strip.
- Left and right on a palette always wrap.
- The row's `icon` follows the chosen swatch unless the item sets its own.

![Two palette rows, Bandolier 1 and 2, with their color boxes, and a strip of six drawn swatches at Tint 1 of 6 over the price](/screenshots/shop/styles/drawn-colors.webp)

*Palette rows whose swatches are [generated](#generated-swatches) when the menu opens.*

## Generated swatches

![A tailor grid of eight color tiles with swatches the game draws](/screenshots/shop/tailor-palette.webp)

In place of `{ "dict", "texture" }`, a swatch (or a tile's or hair row's `image`) can name an item
whose swatch the game draws:

```lua
{ generate = "CLOTHING_ITEM_M_BANDOLIER_000_TINT_001", ped = "male", name = "Tint 1" }
```

- `generate` is the item's name or hash. `color` tints the swatch.
- `ped` is `"male"`, `"female"` or `"horse"`; left out, the player's ped decides.
- The menu's `swatches` key picks when they are made: `"focus"` (default) as an item gets focus
  and its rows come into view, or `"open"` for all of the menu's at once when it opens.
- Up to 40 can exist at once; more logs a warning and the rest show no texture.
