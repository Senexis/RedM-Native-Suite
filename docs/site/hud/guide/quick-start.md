# Quick Start

## A first HUD

```lua
-- fxmanifest.lua
dependency "native-hud"
client_script "@native-hud/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua
local hud = NativeHud.Show({
    layout = "timerScores",
    timer = { countdownMs = 5 * 60 * 1000, lowBelowMs = 30 * 1000 },
    scores = {
        left = { value = 0, color = "COLOR_BLUE" },
        right = { value = 0, color = "COLOR_RED" },
    },
    onTimerEnd = function()
        TriggerServerEvent("match:timeUp")
    end,
})

hud:PlayCountdown()
```

That shows a five-minute countdown that turns red under 30 seconds, two scores and the 3-2-1
countdown. The timer ticks by itself and `onTimerEnd` runs once when it reaches zero.

## Changing it

```lua
hud:SetScore("left", 1)                     -- one part's value
hud:Update({ message = "Overtime" })        -- any parts at once; the rest stay
hud:Update({ scores = false })              -- false hides a part
hud:Set("message", "Overtime")              -- also Set(table) and SetMessage(...)
print(hud:GetLayout(), hud:Get("scores"))  -- read a part back
hud:SetLayout("timerScoresTug", { tug = { left = { value = 50 }, right = { value = 50 } } })
```

`hud:Get(part)` gives a copy of the part, with meters, avatars and corner lines by index. It gives
nil for a part the HUD doesn't have, or once the HUD is no longer on screen.

## Hiding it

```lua
hud:Hide()
```

Another resource that shows a HUD replaces yours; see [Who Owns the HUD](/hud/parts/ownership).

## Where to go next

- [Layouts](/hud/parts/layouts) for which parts each layout has.
- [Timer & Message](/hud/parts/timer) for every way a timer counts.
- [NativeHud](/hud/reference/api/native-hud) for every call.
