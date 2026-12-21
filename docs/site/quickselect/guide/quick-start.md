# Quick Start

A resource that puts bread rolls in the item wheel and eats one when the player picks it, with the
server keeping the count.

```lua
-- fxmanifest.lua
dependency "native-quickselect"
client_script "@native-quickselect/client/api.lua"
client_script "client.lua"
server_script "server.lua"
```

```lua
-- client.lua
local BREAD <const> = "CONSUMABLE_BREAD_ROLL"

-- The server sends the count when the player joins and after each meal
RegisterNetEvent("my-food:count", function(count)
    NativeQuickSelect.SetItem(BREAD, count) -- 0 takes it out of the wheel
end)

-- The player picked it in the item wheel
NativeQuickSelect.AddEventHandler("select", function(event)
    if event.item == BREAD then
        TriggerServerEvent("my-food:eat")
    end
end)

TriggerServerEvent("my-food:ready")
```

```lua
-- server.lua
local counts = {}

RegisterNetEvent("my-food:ready", function()
    counts[source] = counts[source] or 3
    TriggerClientEvent("my-food:count", source, counts[source])
end)

RegisterNetEvent("my-food:eat", function()
    local player = source
    if (counts[player] or 0) < 1 then return end

    counts[player] = counts[player] - 1
    TriggerClientEvent("my-food:count", player, counts[player])
    -- ... and heal the player
end)
```

Hold the wheel key, move to the item wheel, and pick the bread.

## Where to go next

- [Items](/quickselect/wheels/items) for how items get in the wheel.
- [Events](/quickselect/reference/events) for the weapon wheel, the highlighted item and the rest.
