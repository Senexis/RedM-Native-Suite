# Quick Start

## Show a mission

```lua
-- client.lua
local screen = NativeMissionInfo.GetScreen()

RegisterCommand("briefing", function()
    CreateThread(function()
        screen:Set({
            title = "The Widow's Ledger",
            subtitle = "MISSION",
            image = { "map_card_story_clay2_rhodes", "image" },
            description = "Meet the widow at the general store in Rhodes.",
            players = "1-4 Players",
            footer = "Rhodes, New Hanover",
        })

        local ok, reason = NativeMissionInfo.Open()
        if not ok then
            print("The screen didn't open: " .. reason)
        end
    end)
end)
```

`/briefing` slides the mission in at the left of the screen. **Back** closes it. Call `Open` from a
thread: it waits for the picture and for the game to launch the screen.

## A lobby

```lua
screen:Update({
    sideVisible = true,
    startTimerEnabled = true,
    startTimerText = "Mission Start",
    startTimerTime = "0:30",
    teamName = "Posse",
    teamCount = "1/4",
    readyVisible = true,
    readyEnabled = true,
    readyText = "Ready Up",
})
```

Keys change on screen as soon as they're set, so a timer is a key you set every second.

## Answer Ready Up

```lua
local ready = false

NativeMissionInfo.AddEventHandler("readyUp", function(event)
    ready = not ready
    event.screen:SetReadyText(ready and "Not Ready" or "Ready Up")
end)
```

The screen does nothing on its own when a prompt is pressed: it sends the event, and you set what
changed.

The core draws **Ready Up** and the profile prompt itself. See [The prompts](/missioninfo/screen/menu#the-prompts).

## Where to go next

- [The Mission Menu](/missioninfo/screen/menu) and [The Lobby Panel](/missioninfo/screen/lobby)
  for every key.
- [NativeMissionInfo (Client)](/missioninfo/reference/api/client) for every call.
