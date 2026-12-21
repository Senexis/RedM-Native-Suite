# Quick Start

## A first card

```lua
-- fxmanifest.lua
dependency "native-map"
client_script "@native-map/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua

-- A blip of your own, made with the game's natives
local blip = BlipAddForCoords(`BLIP_STYLE_SHOP`, -281.0, 790.0, 118.0)
SetBlipSprite(blip, `BLIP_MP_GAME_TREASURE_HUNT`, true)

-- Its card: hover the blip on the map to see it
NativeMap.SetCard(blip, {
    title = "Lost Mine",
    subtitle = "Old Prospect",
    description = "An old silver mine. Nobody who went in last winter came back out.",
    image = { "ZONE_ANNESBURG", "ZONE_ANNESBURG" },
})
```

## A job the player starts from the map

```lua
NativeMap.SetCard(raceBlip, {
    type = "playlist",
    title = "Horse Race",
    description = "Five laps around the field.",
    image = { "ZONE_TUMBLEWEED", "ZONE_TUMBLEWEED" },
    prompt = { label = "Join Race" },
    stickers = { "STAMP_X2_XP", "STAMP_NEW" },
})

NativeMap.AddEventHandler("prompt", function(event)
    if event.blip == raceBlip then
        TriggerServerEvent("races:join")
    end
end)
```

Using the prompt closes the pause menu.

## The game's town card, a tag and the map opened on a point

```lua
NativeMap.SetCard(valentineBlip, { town = "VALENTINE" })
NativeMap.SetZone("VALENTINE", { tag = "~COLOR_RED~No Guns in Town" })

CreateThread(function()
    NativeMap.Open({ coords = vector3(-281.0, 790.0, 118.0) })
end)
```

## Where to go next

- [Cards](/map/features/cards) for every key of a card and the five types.
- [Zones & the Footer](/map/features/zones) for tags and footers.
- [Events](/map/reference/events) for what your resource hears.
