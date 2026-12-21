# Timer & Message

Every [layout](./layouts) has a timer, except `fiveMeters`. It shows fixed text, counts down or
counts up, and `native-hud` ticks it by itself, so your resource never updates it every frame.

## Timer

![The timer layout: 4:58 on a black strip](/screenshots/hud/timer.webp)

```lua
timer = { text = "LAP 2/3" }                          -- fixed text
timer = { countdownMs = 300000, lowBelowMs = 30000 }  -- counts down from now
timer = { endsAt = endTime, clock = "network" }       -- counts down to a moment
timer = { countUp = true, decimals = 2 }              -- a stopwatch
```

| Key | Meaning |
| --- | --- |
| `text` | fixed text, shown as is |
| `countdownMs` | counts down from this many ms, starting now |
| `endsAt` | counts down to this time (ms on `clock`) |
| `countUp` | counts up, from `startsAt` or now |
| `startsAt` | with `countUp`, the time it counts from |
| `clock` | `"game"` (`GetGameTimer()`, the default) or `"network"` (`GetNetworkTime()`, the same on every client, for times a server hands out) |
| `decimals` | 0-3 digits after the seconds: `4:05`, `4:05.3`, `4:05.31`, `4:05.312` |
| `lowBelowMs` | turns red at or under this many ms left |
| `low` | red now |
| `paused` | starts paused |

A countdown stops at `0:00` and runs the definition's `onTimerEnd` once. Pause and resume with
`hud:PauseTimer()` and `hud:ResumeTimer()`; `hud:GetTimeMs()` gives the ms left (or gone), or
`nil` for fixed text.

## Message

A message in the timer's place: `message = "Capture the flag"` or
`message = { text = "Overtime", low = true }` (red). `hud:SetMessage(text, low)` sets it and
`hud:SetMessage(nil)` clears it.

The message and the timer overlap, so they never show together: while a message shows, the
timer's text stays empty. The timer keeps counting, `onTimerEnd` still fires, and the timer
shows again once the message clears.

