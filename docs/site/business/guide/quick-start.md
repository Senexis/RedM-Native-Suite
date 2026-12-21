# Quick Start

## A first board

```lua
-- fxmanifest.lua
dependency "native-business"
client_script "@native-business/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
local board = NativeBusiness.Show({
    business = "trader",
    materials = { value = 40, maximum = 100 },
    goods = { value = 10, maximum = 100, threshold = 25 },
})
```

That shows the trader's panel: a materials bar at 40%, a goods bar at 10% with a divider at
25%, and "Operational".

## Changing it

```lua
board:SetBar("goods", { value = 30 })            -- one bar's keys; the rest stay
board:Update({ halted = true, materials = { value = 0, low = true } })
board:Update({ goods = false })                   -- false sets a bar back to empty
board:SetHalted(false)                            -- also Set("halted", false) and Set(table)
print(board:GetGoods().value)                     -- read a key back
```

## Hiding it

```lua
board:Hide()
```

Another resource that shows a board replaces yours; see
[Who Owns the Board](/business/boards/ownership).

## Where to go next

- [Trader](/business/boards/trader), [Stew Pot](/business/boards/stew-pot) and
  [Moonshine](/business/boards/moonshine) for each board's keys.
- [Bars](/business/boards/bars) for the keys every bar takes.
- [NativeBusiness](/business/reference/api/native-business) for every call.
