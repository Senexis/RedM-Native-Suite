# Quick Start

## Open the menu

```lua
-- client.lua
NativePlayerMenu.GetPage("main"):Update({
    header = "Player Menu",
    footer = "Pick a page",
})

RegisterCommand("menu", function()
    CreateThread(function()
        local ok, reason = NativePlayerMenu.Open()
        if not ok then
            print("The menu didn't open: " .. reason)
        end
    end)
end)
```

Call `Open` from a thread: it waits for the pages' pictures and for the game to launch the menu.
**Back** on the root page closes it.

## Fill a page

```lua
NativePlayerMenu.GetPage("options"):Update({
    voice = { values = { "Everyone", "Posse Only", "Off" }, index = 1 },
    hostility = "Low",
    hostilityColor = "COLOR_GREEN",
    text = "Who hears you, and how others can attack you.",
})

NativePlayerMenu.GetPage("jobs"):Update({
    raceVisible = true,
    raceEnabled = true,
})
```

## Answer the player

```lua
NativePlayerMenu.AddEventHandler("select", function(event)
    if event.page == "jobs" then
        print("Matchmaking for " .. event.item)
    end
end)

NativePlayerMenu.AddEventHandler("change", function(event)
    print(("%s is now %s"):format(event.key, event.value))
end)
```

The menu changes only the stepper the player turned; everything else changes when you set it.
