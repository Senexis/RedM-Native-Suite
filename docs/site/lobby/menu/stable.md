# Stable & Inventory

## Tabs

The stable, purchases, nominate, invites and invite players pages can have tabs. Each is a
**page** with a handle, `NativeLobby.GetPage(id)`, or a definition's `pages`:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `tabs` | The tabs' names, in order | A list of strings or text values | `{}` (no tabs) |
| `tab` | The tab shown, from 1 | A whole number | `1` |

A row of these pages with a `tab` shows only on that tab; a row without one shows on every tab.
Turning a tab changes the page's `tab` and sends `tab` with the `page` and the `index`.

```lua
NativeLobby.GetPage("stable"):SetTabs({ "My Horses", "Loaned" })
```

## The stable

The **Stable** row opens a list of horses with a panel for the one focused. Show the row
(`rows = { stable = { visible = true } }`) and give the horses with `NativeLobby.SetHorses(list)`,
or a definition's `horses`. Each horse is a handle, `NativeLobby.GetHorse(id)`.

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `name` | The horse's name | A string or a text value | `""` |
| `tab` | The tab it shows on | A whole number or `nil` (every tab) | `nil` |
| `chosen` | A check at the end of its row | `true` or `false` | `false` |
| `type`, `breed`, `gender`, `coat` | The info view's lines | A string, a text value or `false` | `false` |
| `handling` | The stats view's **Handling** line, a text (such as **Standard**) | A string, a text value or `false` | `false` |
| `speed`, `acceleration` | The stats view's bars | A whole number | `0` |
| `speedMax`, `accelerationMax` | Where the bars end | A whole number | `10` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | `false` |
| `visible` | Whether it shows | `true` or `false` | `true` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |

The panel shows the horse focused, else the chosen one, else the first. Above the stats are two
core rings, which the game draws from the player's own horse. Each row's **Info** prompt (Tab on
a keyboard) turns the panel between its stats and its info, which is the stable page's `view` key
(`"stats"` or `"info"`), and sends `view`. A line whose key is `false` shows its name with no
value. Picking a horse sends `select` with the `horse`; moving the check and handing the player
the horse are your resource's.

```lua
NativeLobby.SetHorses({
    { id = "arabian", name = "White Arabian", chosen = true, breed = "Arabian", speed = 8, acceleration = 7 },
    { id = "mustang", name = "Mustang", speed = 6, acceleration = 6 },
})
```

## The starting inventory

The **Starting Inventory** row opens a list of items to start the match with, with a panel for
the one focused: its title, contents and price. Give them with `NativeLobby.SetItems(list)`, or a
definition's `items`; each is a handle, `NativeLobby.GetItem(id)`.

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `label` | The item's name | A string or a text value | `""` |
| `chosen` | A tick at the end of its row | `true` or `false` | `false` |
| `title` | The panel's title | A string, a text value or `false` | `false` |
| `contents` | The panel's text | A string or a text value | `""` |
| `price` | The panel's cash price, in cents | A whole number or `false` | `false` |
| `gold` | The panel's gold price, in hundredths of a bar | A whole number or `false` | `false` |
| `affordable` | Whether the price shows as one the player can pay | `true` or `false` | `true` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | `false` |
| `visible` | Whether it shows | `true` or `false` | `true` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |

The panel shows only while a focused item has a title, contents, a price or a gold price. Its
**Price** line shows with the panel and reads $0.00 when the item has no price (unless it has only
a `gold` price). Prices are in cents, so `price = 250` is $2.50. Picking one sends `select` with
the `item`; charging for it is your resource's. The example charges the item's price while it is
chosen and gives it back when another item is picked.
