# Trader Menu

The butcher table's menu at camp: the game's own side menu (the `TRADER` app) with the game's
trader header, three rows for the trader business, an info panel under them, and a footer line.

![The trader menu with the materials, production and goods rows, the info panel and the footer line](/screenshots/business/trader.webp)

- **Materials**: how full the raw materials are, with "Empty", "Low" or "Plentiful". Its Donate
  prompt opens the game's satchel over the menu.
- **Production**: "Operational" or "Halted". While halted, its prompts order supplies (hold) or
  start a resupply mission (hold).
- **Goods**: the goods as "value/maximum". Left and right switch between a local and a distant
  delivery, and a held prompt starts it.

The info panel shows a line about the focused row; on the goods row it shows the delivery's
stats instead (the goods' total worth, the wagon's size and capacity, and the delivery's
amount). Under it, a price: the supplies' price on the production row, the delivery's payout on
the goods row.

```lua
local menu, reason = NativeBusiness.OpenTrader({
    materials = { value = 20, maximum = 100 },
    production = { halted = true, supplies = { cash = 2, was = 2.5 } },
    goods = { value = 40, maximum = 100 },
    delivery = {
        wagon = "medium",
        payout = { ["local"] = 16, distant = 28 },
        worth = { ["local"] = 16, distant = 28 },
    },
    board = true,
}, {
    onAction = function(action, details)
        if action == "deliver" then
            print("Start a " .. details.distance .. " delivery")
        end
    end,
    onClose = function(event)
        print("The trader menu closed: " .. event.reason)
    end,
})
```

`NativeBusiness.OpenTrader` gives back the menu, or `nil` and why it didn't open: `"busy"` while
any trader menu (or the game's own) is open, `"disabled"`, `"bad menu"`, `"error"`, `"stopped"`, or
the name of the [interrupt](/lib/guide/interrupts) that kept it from opening. Open it from a
thread or a command.

## Keys

Every key is optional. Each part is a table that `menu:Update` merges key by key; `false` sets a
key, or a whole part, back to its default.

### `materials`

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `value` | number | `0` | How full the materials are, from 0 to `maximum`. |
| `maximum` | number | `100` | The full bar's value. |
| `status` | text | the game's | The row's line in place of "Empty" (0), "Low" (25% or less, both in red) or "Plentiful". |
| `donate` | boolean | `true` | `false` turns the Donate prompt off. It is also off while the materials are full or `locked` is set. |
| `progress` | number | `value / maximum` | The bar's fill, from 0 to 1. |
| `enabled` | boolean | the game's rule | Whether Donate works, over the rule above. |

### `production`

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `halted` | boolean | `false` | "Halted" (red, with an empty bar) or "Operational". The resupply prompts only work while halted. |
| `status` | text | the game's | The row's line in place of "Operational" or "Halted". |
| `supplies` | price | none | The supplies' price, `{ cash = 2 }` or `{ gold = 1 }` with an optional `was` (the full price, shown struck through after the price paid), `rank` (as for `price` below) and `canBuy = false`. Gold is in whole bars. Without it the Order Supplies prompt is off. |
| `missions` | boolean | `true` | `false` turns the resupply mission prompt off. |
| `progress` | number | `0` halted, else `1` | The bar's fill, from 0 to 1. |
| `quickResupply`, `missionResupply` | boolean | the game's rule | Whether Order Supplies and the resupply mission work, over the rules above. |

### `goods`

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `value` | number | `0` | The goods, from 0 to `maximum`. |
| `maximum` | number | `100` | The full bar's value. |
| `status` | text | `value/maximum` | The row's line. |
| `deliver` | boolean | `true` | `false` turns the delivery prompts off. They are also off without goods, for a member who isn't the `leader`, and while `locked`. |
| `progress` | number | `value / maximum` | The bar's fill, from 0 to 1. |
| `enabled` | boolean | the game's rule | Whether the delivery prompts work, over the rules above. |
| `hint` | text | the game's | The delivery hint for the distance picked. |

### `delivery`

The player picks a local or distant delivery on the goods row; the menu always opens on local,
since the picker is the game's own. `onDistance` tells you when it changes.

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `wagon` | `"small"`, `"medium"` or `"large"` | `"small"` | The wagon's size, as the game's text. |
| `capacity` | number | the wagon's | The goods the wagon carries: 25, 50 or 100. |
| `amount` | number | goods up to the capacity | The goods this delivery takes. |
| `payout` | dollars, or `{ local, distant }` | none | What the delivery pays, shown as the price on the goods row while there are goods. Without it the row shows no price. |
| `worth` | dollars, or `{ local, distant }` | `$0.00` | What all the goods are worth, in the stats. |
| `totalText`, `wagonText`, `capacityText`, `amountText` | text | worked out from the keys above | The four stats lines, as you write them. |

### The rest

![The trader menu's info panel line for the materials row](/screenshots/business/formula.webp)

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `info` | `{ materials, production, goods, showStats }` | the game's | The info panel's line for each row, in place of the game's; `showStats` shows or hides the delivery stats (shown on the goods row). |
| `price` | `{ label, price, canBuy }` | the row's | The offer under the info panel in place of the row's (Order Supplies, the delivery's payout). `price` is `{ cash }` or `{ gold }` with an optional `was` and `rank`. `rank` is a rank badge with this number, or `{ level = 12, texture = "MENU_ICON_TICK" }` to show a texture from the `menu_textures` dictionary instead, such as `MENU_ICON_CLOCK` or `MENU_ICON_LOCK`. |
| `leader` | boolean | `true` | `false` is a posse member who isn't the leader: no deliveries, and the footer says only the leader can deliver. |
| `locked` | boolean | `false` | Locks every prompt, with the game's red "Missions locked while content running" footer. |
| `footer` | text or `{ text, color }` | the game's | The footer line in place of the game's, in white or a `COLOR_*` name. |
| `board` | boolean | `false` | Shows the [trader board](/business/boards/trader) beside the menu with the same materials, goods and production, and hides it when the menu closes. The goods' divider follows the wagon. |

Texts are strings, [game texts](/lib/building/texts) or your own texts, as anywhere in the suite.

## The game's footer

Without a `footer`, the line follows the game's rules for the focused row:

| Row | Footer |
| --- | --- |
| Materials | "Donations are required." in red at 25% or less, else "Raw Materials are Plentiful." |
| Production | "No action required." while operational; while halted, the materials' red line when they are low |
| Goods | "Local deliveries are lower risk." or "Rival players may attack distant deliveries.", or "Only the Posse Leader can choose when to deliver goods" for a member |

## Options and callbacks

`OpenTrader(definition, options)` takes `options.interrupts` (a table of checks over the
[configuration](/business/reference/configuration)'s, or `false` for none; with `false` the
player isn't told why the menu didn't open or closed) and these callbacks:

| Option | Gets | When |
| --- | --- | --- |
| `onAction` | `action`, `{ distance, focus }` | A prompt was used: `"donate"`, `"orderSupplies"`, `"resupply"` or `"deliver"`. |
| `onFocus` | `row` | The player moved to `"materials"`, `"production"` or `"goods"`. |
| `onDistance` | `distance` | The player switched the delivery to `"local"` or `"distant"`. |
| `onClose` | `{ reason, shown }` | The menu closed: `"player"` (Back), `"script"` (`menu:Close`), `"resupply"`, `"deliver"`, `"stop"`, `"disabled"`, `"error"` or an interrupt's name. |

The menu doesn't change your business: update it from `onAction` with `menu:Update`. `"resupply"`
and `"deliver"` close the menu, since a mission or a delivery starts.
`"orderSupplies"` keeps it open. `"donate"` keeps it open too, with the game's satchel over it at
its shop entry; the menu comes back when the satchel closes.

## The menu object

| Call | What it does |
| --- | --- |
| `menu:Update(parts)` | Merges keys into the menu. |
| `menu:Set(key, value)`, `menu:Set(table)`, `menu:Set<Key>(value)` | The same as `menu:Update` for one key or several. |
| `menu:Get(key)`, `menu:Get<Key>()` | A copy of one key as the menu has it. |
| `menu:Close()` | Closes it, with its close animation. |
| `menu:IsOpen()` | Whether it is still open. |
| `menu:GetFocus()` | The row the player is on. |
| `NativeBusiness.CloseTrader()` | Closes the menu your resource opened. |
| `NativeBusiness.IsTraderOpen()` | Whether any trader menu is open. |

A menu belongs to the resource that opened it, closes when that resource stops (its `onClose`
doesn't run then), and closes for the
[interrupts](/lib/guide/interrupts) in the [configuration](/business/reference/configuration).
