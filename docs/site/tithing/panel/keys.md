# The Panel

A panel is a table of six keys, all optional. `NativeTithing.Show` takes them all. The panel's
handle changes them in any of these forms, which all do the same:

```lua
panel:SetCampFunds(1685.25)                   -- Set<Key>(value)
panel:Set("campFunds", 1685.25)               -- Set(key, value)
panel:Set({ campFunds = 1685.25, text = "" }) -- Set(table)
panel:Update({ text = NativeTithing.unset })  -- Update(patch): unset or false clears a key
print(panel:GetCampFunds(), panel:Get("text")) -- Get<Key>() and Get(key)
```

Keys left out stay as they are, and `nil` in `Set(key, nil)` clears the key. `panel:GetSupplies()`
returns a copy of the supply colors, `{ health = "COLOR_RED", ... }`, with the icons hidden left
out. A key the panel doesn't take does nothing (a debug-mode warning names it).

| Key | Value | Shows |
| --- | --- | --- |
| `text` | A string, a number or a game text from `NativeTithing.GetGameText(key)`. | The top line's text. |
| `supplies` | `{ health, ammo, food }`, each a color's name (`"COLOR_RED"`), `true` (white) or `false`. | An icon for each supply given, in its color, after the text. |
| `campFunds` | Dollars, 0 or more, such as `16.8`. | The middle row, next to the tent. |
| `playerCash` | Dollars, 0 or more. | The bottom row, next to the cash icon. |
| `campFundsSign`, `playerCashSign` | A string, a number or a game text; `false` gives the `$` back. | What shows before that row's amount instead of `$`. |

## Text

The top line is one line of the game's rich text, right aligned, so it takes the game's color tags
such as `~COLOR_RED~`. Leave it out, or set it to `false`, for a line with only the icons.

## Supplies

Each supply you give shows its icon after the text, always in the order: health, ammo, food, in
the color you give it: any of the game's color names, such as `"COLOR_RED"`, or `true` for white.
The panel knows no supply levels. Your resource picks the colors; example-tithing colors an icon
by its level like this:

| Level | Color |
| --- | --- |
| 0 to 30 | `"COLOR_RED"` |
| above 30, up to 75 | `"COLOR_WHITE"` |
| above 75 | `"COLOR_YELLOW"` |

```lua
local function getSupplyColor(level)
    if level <= 30 then return "COLOR_RED" end
    if level <= 75 then return "COLOR_WHITE" end
    return "COLOR_YELLOW"
end

panel:SetSupplies({ ammo = getSupplyColor(camp.ammo) })
```

Supplies merge by supply: `panel:SetSupplies({ ammo = "COLOR_RED" })` changes ammo only,
`{ ammo = false }` hides its icon, and `supplies = false` hides all three.

## Money

Both amounts are in dollars and round to the nearest cent; the game writes them as money
(`$1,680.00`). An amount that isn't a number of 0 or more warns and shows `$0.00`, and so does
`false`.

Both rows always show: the game's panel has no way to hide one. Give the player's cash from your
framework; the panel never reads the game's own cash.

```lua
panel:Update({
    campFunds = gang.funds,
    playerCash = player.cash,
})
```

## Sign

Each row shows `$` before its amount. `campFundsSign` and `playerCashSign` replace it with any
text, such as `"-"` for a debt or another currency's symbol. Clearing one gives the
`$` back.

```lua
panel:Update({ campFundsSign = camp.funds < 0 and "-" or false, campFunds = math.abs(camp.funds) })
```
