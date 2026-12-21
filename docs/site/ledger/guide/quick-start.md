# Quick Start

## Fill a page

The pages keep what you set, whether the book is open or not:

```lua
-- client.lua
local contributions = NativeLedger.GetPage(1):GetContributions()
contributions:Set({
    visible = true,
    title = "Our Camp",
    totalVisible = true,
    total = "$45.00",
})
contributions:GetRow(1):Set({ visible = true, name = "Alex", description = "Cash", price = "$45.00" })

local upgrades = NativeLedger.GetPage(2):GetUpgrades()
upgrades:Set({ visible = true, title = "Provisions", sketch = "LEDGER_CAMP_PROVISIONS" })
upgrades:GetUpgrade(1):Set({ visible = true, title = "Basic provisions", crossedOut = true })
upgrades:GetUpgrade(2):Set({ visible = true, title = "Better provisions", price = "$100.00" })
```

## Open the book

```lua
RegisterCommand("readledger", function()
    local ped = PlayerPedId()
    local heading = GetEntityHeading(ped)
    local coords = GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.9, 0.0)

    local ok, reason = NativeLedger.Open({
        -- Where the book lies: on a table about a meter above the floor
        coords = vector3(coords.x, coords.y, coords.z + 0.1),
        heading = heading,
        onSelect = function(event)
            print("Picked " .. event.handle.id .. " on page " .. event.page)
        end,
        onClose = function(event)
            print("The ledger closed: " .. event.reason)
        end,
    })
    if not ok then
        print("The ledger didn't open: " .. reason)
    end
end)
```

`/readledger` lays the book, and the player opens it with the game's anim. The arrows point at
**$100.00**, Accept picks it, and `onSelect` hears of it. Nothing is bought: what a pick does is
up to you, such as striking the level through:

```lua
upgrades:GetUpgrade(2):Update({ crossedOut = true, price = "" })
```

A change shows at once on the open spread.

## Close it

```lua
NativeLedger.Close()
```

The player closes the book with the game's anim, and `onClose` gets `"script"`.

## Keep a camp's ledger

How the example fills each page, and buying upgrades from the camp's funds, are in
`example-ledger`: see [The Example's Camp](/ledger/display/camp) and copy what your server needs.

## Where to go next

- [The Pages](/ledger/display/pages) for every part and key.
- [Reading the Book](/ledger/display/reading) for the controls and events.
- [NativeLedger (Client)](/ledger/reference/api/client) for every call.
