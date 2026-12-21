# Quick Start

## Show the screen

```lua
-- client.lua
local screen = NativeDeath.GetScreen()

RegisterCommand("rip", function()
    screen:Set({
        opponent = "Wade Barrow",
        posse = "The Barrow Boys",
        cause = "Shot with a Cattleman Revolver",
        kills = 2,
        deaths = 3,
        ratioVisible = true,
    })
    screen:SetVisible(true)
end)
```

`/rip` shows the death screen: **Killed by** over **Wade Barrow** and his posse, the cause and
the tally. Nothing else happens: the player stays alive.

## Add the Respawn prompt

```lua
local respawn = NativeDeath.GetPrompt("respawn")
respawn:Update({ autoFillMs = 10000, visible = true })

NativeDeath.AddEventHandler("respawn", function(event)
    -- The player held Respawn, or it filled by itself: bring them back
    local ped = PlayerPedId()
    local position = GetEntityCoords(ped)
    NetworkResurrectLocalPlayer(position.x, position.y, position.z, GetEntityHeading(ped), false, false)

    event.screen:SetVisible(false)
    event.prompt:SetVisible(false)
end)
```

The prompt fills by itself in 10 seconds, or sooner when held. Its event carries the screen and
the prompt; native-death changes nothing until your handler does.

## Nobody to blame

When nobody killed the player, such as a fall, show only the cause, without the killer's
lines:

```lua
screen:Update({
    action = "",
    opponent = "",
    opponentLines = false,
    posseLines = false,
    causeLines = false,
    cause = "Fell",
})
```

## Run the example's rules

Noticing the death, the cause line from the weapon, the kill cam, the tally, the prompts a
player's killer offers and the respawn are in `example-death`: see
[The Example's Rules](/death/screen/rules) and copy what your server needs.

## Where to go next

- [The Screen](/death/screen/screen) and [The Prompts](/death/screen/prompts) for every key.
- [NativeDeath (Client)](/death/reference/api/client) for every call.
