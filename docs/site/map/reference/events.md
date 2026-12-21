# Events

```lua
local off = NativeMap.AddEventHandler("select", function(event)
    print("The player opened the card of blip " .. event.blip)
end)
```

Your handlers hear your own cards' events; with `{ allResources = true }` they hear every
resource's cards, and `event.resource` names the card's owner. Each handler runs in a thread of
its own. The function returned stops listening.

| Event | When | Fields |
| --- | --- | --- |
| `open` | The map opened, by the player or `Open`. | |
| `close` | It closed. | `reason`: `"back"` (the player closed it), `"script"` (`Close`), `"prompt"`, `"interrupt"` or `"disabled"` |
| `hover` | The cursor moved onto or off a blip with a card. | `blip`, `resource`, `hovered` |
| `select` | The player selected the blip (its panel is open). | `blip`, `resource` |
| `prompt` | The player used a `"playlist"` card's prompt. | `blip`, `resource` |
| `zone` | The zone, town or district under the cursor changed. Every resource hears it. | `zone`, `town`, `district` (unsigned hashes, `nil` when the cursor is over none), `townName`, `districtName` (the names in `NativeMap.Towns` / `NativeMap.Districts`, `nil` for others) |

`select` fires once per selection: not when hovering opens the panel, and not when a card that
shows is written again. In game the map selects a blip as soon as the cursor rests on it, so a
`select` follows every hover.
