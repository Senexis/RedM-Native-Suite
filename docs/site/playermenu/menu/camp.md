# The Camp Pages

Camp & Properties' Camp row opens the camp page. Its Set Camp Location row goes on to the camp
size page (unless `Config.campLocationNext` is `false`; see
[Configuration](/playermenu/reference/configuration)), and picking a size to the location page; `NativePlayerMenu.Open({ page = "campSize" })`
opens the menu straight on the size page.

## Camp

`NativePlayerMenu.GetPage("camp")`

| Key | Default | What it shows |
| --- | --- | --- |
| `hasCamp` | `false` | The location row reads **Size and Location** with a camp, **Set Camp Location** without. |
| `locationEnabled` | `true` | The location row |
| `statsEnabled` | `true` | The Camp Stats row |
| `flag` | none | The flag stepper: `{ values = { "Raised", "Lowered" }, index = 1, enabled = true }`. Hidden without values. |
| `district` | `""` | Camp Stats: the district |
| `size` | `""` | Camp Stats: the camp's size |
| `dailyFee` | `0` | Camp Stats: the daily fee, in dollars |
| `description` | `""` | Camp Stats: the location's description |
| `image` | none | Camp Stats: the picture, `{ dict, texture }` |

A stepper's label is the game's (**Camp Flag** for `flag`) unless the value has a `label`.
Turning it sends `change` and keeps the stepper's `index`.

## Camp size

`NativePlayerMenu.GetPage("campSize")`

| Key | Default | What it shows |
| --- | --- | --- |
| `smallEnabled` | `true` | Small Camp |
| `largeEnabled` | `true` | Large Camp |
| `description` | `""` | The text under the sizes |
| `dailyFee` | `0` | The daily fee, in dollars |
| `dailyFeeEnabled` | `true` | The fee shown bright, not grayed |

Picking a size sends `select` with `item` `"small"` or `"large"`, and the page goes on to the
locations. Set `description` and `dailyFee` on `focus` to show the focused size's.

## Camp location

`NativePlayerMenu.GetPage("campLocation")`

| Key | Default | What it shows |
| --- | --- | --- |
| `title` | `""` | The page's header |
| `titleArrows` | `false` | The header's arrows |
| `locations` | none | The list: `{ { id = "valley", label = "Big Valley", checked = true, enabled = true }, ... }`. `checked` ticks a row. |
| `image` | none | The district's picture, `{ dict, texture }` |
| `price` | `0` | The price, in dollars |
| `priceEnabled` | `false` | The price shown bright, not grayed |

Focusing and selecting a row sends `focus` and `select` with `item` `"location"` and the row's
`id`.
