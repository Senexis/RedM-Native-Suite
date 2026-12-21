# Bars

Every bar on a board is a small table:

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `value` | number | `0` | How full it is, from 0 to `maximum`. |
| `maximum` | number | `100` | The full bar's value. |
| `low` | boolean | `false` | Shows the bar and its icon red. The moonshiner's `mash` bar keeps a white fill (only its background and icon turn red). |
| `preview` | number | none | The trader's `materials` only: a fainter bar behind the value, up to this value. It sits behind the bar, so only a preview above `value` shows. |
| `threshold` | `25` or `50` | none | The trader's `goods` and the moonshiner's `bottles` only: a divider at 25% or 50% of the bar. The panel only has these two places for it. |
| `track` | `"low"` or `"normal"` | follows `low` | The moonshiner's `flavoring` only: the track behind the fill red or normal, apart from the fill. Without it the track has the fill's color. |

Values are rounded to whole numbers and kept within `0..maximum`; a `maximum` below 1 counts as
1.

## Changing a bar

`board:Update` and `board:SetBar` merge a bar's keys, so the keys you leave out stay:

```lua
board:SetBar("goods", { value = 30 })       -- keeps the maximum, low and threshold
board:SetBar("goods", { threshold = false }) -- false on a key sets it back to its default
board:SetBar("goods", false)                 -- false on the bar empties it
```

A key a bar doesn't take, or a value it can't show (such as `threshold = 75`), is left out, with
a warning in [debug mode](/business/guide/debugging#debug-mode).
