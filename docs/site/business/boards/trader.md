# Trader

The butcher table's panel at camp: a materials bar, the production status, and a goods bar.

```lua
local board = NativeBusiness.Show({
    business = "trader",
    materials = { value = 40, maximum = 100, preview = 55 },
    halted = false,
    goods = { value = 10, maximum = 100, threshold = 25 },
    showCash = false,
})
```

![The trader board: the materials bar with the pelt icon, the status Operational with the tools icon, and the goods bar with its divider and the barrel icon](/screenshots/business/hud-production.webp)

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `materials` | [bar](/business/boards/bars) | empty | The materials bar, with the raw materials icon. Takes `preview`. |
| `goods` | [bar](/business/boards/bars) | empty | The goods bar, with the goods icon. Takes `threshold`. |
| `halted` | boolean | `false` | The status line: the game's "Operational" in white, or "Halted" in red with a red icon. |
| `showCash` | boolean | `false` | Shows the player's cash and gold above the bars, from the game's own wallet. RedM doesn't fill that wallet and no script can, so it shows zeros. |

## Updating the board

A board changes only when you update it. The halted board below shows both bars, their icons and the status in red:

![The halted trader board: both bars, their icons and the status Halted all in red](/screenshots/business/hud-halted.webp)

```lua
-- Your resource's production loop: materials go into goods
board:Update({
    materials = { value = materials, low = materials < 25 },
    goods = { value = goods, low = goods == 0, threshold = goods < 25 and 25 or 50 },
    halted = materials == 0 or goods >= 100,
})
```
