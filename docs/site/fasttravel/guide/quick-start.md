# Quick Start

A fast travel post that takes the player to Valentine or Rhodes, with the server taking the fare.

```lua
-- fxmanifest.lua
dependency "native-fasttravel"
client_script "@native-fasttravel/client/api.lua"
client_script "client.lua"
server_script "server.lua"
```

```lua
-- client.lua
local POSITIONS <const> = {
    valentine = vector3(-175.067, 640.543, 114.133),
    rhodes = vector3(1269.275, -1297.568, 76.957),
}

RegisterNetEvent("my-travel:open", function(cash)
    local rhodesFare = 8
    NativeFastTravel.Open({
        destinations = {
            {
                id = "valentine",
                label = NativeFastTravel.GetGameText("STATION_VALENTINE"),
                description = NativeFastTravel.GetGameText("NFT_VALENTINE_DESC"),
                price = 5,
                region = "new_hanover",
            },
            {
                id = "rhodes",
                label = NativeFastTravel.GetGameText("STATION_RHODES"),
                description = NativeFastTravel.GetGameText("NFT_RHODES_DESC"),
                price = rhodesFare,
                region = "lemoyne",
                -- the menu doesn't know the player's cash: disable what they can't afford
                disabled = rhodesFare > cash and NativeFastTravel.GetGameText("NFT_CANT_AFFORD_SHORT") or nil,
            },
        },
    })
end)

-- The player picked a destination: the menu closed, and the server takes the fare
NativeFastTravel.AddEventHandler("select", function(event)
    TriggerServerEvent("my-travel:pay", event.destination)
end)

-- The server took it: move the player your way, such as behind a screen fade
RegisterNetEvent("my-travel:go", function(destination)
    local position = POSITIONS[destination]
    SetEntityCoords(PlayerPedId(), position.x, position.y, position.z, false, false, false, false)
end)
```

```lua
-- server.lua
local FARES <const> = { valentine = 5, rhodes = 8 }

RegisterNetEvent("my-travel:pay", function(destination)
    local player = source
    local fare = FARES[destination]
    if not fare then return end

    -- ... take the fare from the player's money in your framework, then:
    TriggerClientEvent("my-travel:go", player, destination)
end)
```

Picking a destination only closes the menu and tells `select`: the menu never takes money or
moves the player. The client moves the player once the server answered; see
[Traveling](/fasttravel/menu/traveling) for the screen fade `example-fasttravel` makes.

## Where to go next

- [Destinations](/fasttravel/menu/destinations) for everything a destination can show.
- [Events](/fasttravel/reference/events) for the focus, the region and refusing a pick.
