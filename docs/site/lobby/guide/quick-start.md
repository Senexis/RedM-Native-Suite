# Quick Start

## Open a lobby

```lua
-- client.lua
RegisterCommand("showdown", function()
    CreateThread(function()
        local ok, reason = NativeLobby.Open({
            title = "SHOWDOWN",
            subtitle = "Most Wanted",
            description = "Every player for themselves. The highest bounty wins.",
            playerCount = "2-8 Players",
            rows = {
                options = { visible = true },
            },
            options = {
                timeLimit = { visible = true, values = { "5 Minutes", "10 Minutes" } },
            },
            players = {
                { id = "you", name = GetPlayerName(PlayerId()), rank = "24" },
                { id = "colter", name = "Colter Hayes", rank = "57" },
            },
        })

        if not ok then
            print("The lobby didn't open: " .. reason)
        end
    end)
end)
```

`/showdown` opens the lobby with its title, the **Players**, **Game Details**, **Game Options**
and **Quit to Free Roam** rows, and the two players. `Open` waits for the game's menu, so call it
from a thread.

## Hear what the player does

```lua
NativeLobby.AddEventHandler("ready", function()
    -- The player pressed Ready Up: mark them ready on your server
end)

NativeLobby.AddEventHandler("option", function(event)
    print(event.option.id, event.index, event.value) -- timeLimit 2 10 Minutes
end)

NativeLobby.AddEventHandler("exit", function(event)
    -- The player left; event.posse is true when they left with their posse
end)
```

The lobby never does anything by itself: pressing **Ready Up** only sends `ready`. What it means
is your resource's.

## Change what it shows

```lua
NativeLobby.GetPrompt("readyUp"):SetText("Not Ready (1/2)")
NativeLobby.GetPlayer("colter"):SetIcon({ "generic_textures", "tick" })

local timer = NativeLobby.GetTimer("start")
timer:Update({ enabled = true, time = "0:10" })
```

Every key has a setter: `handle:Set(key, value)`, `handle:Set({ ... })`, or
`handle:SetName(value)`. `nil` or `NativeLobby.unset` gives a key back to its default.

## Close it

```lua
NativeLobby.Close()
```

## Where to go next

- [The Main Page](/lobby/menu/main) for the lobby's keys, rows, prompts and timers.
- [Teams & Players](/lobby/menu/players) for the lists and the player options.
- [NativeLobby (Client)](/lobby/reference/api/client) for every call.
