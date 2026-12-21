# Events

## Locker events

Listen with `NativeLocker.AddEventHandler(name, handler, options)`. A handler gets one
table. Your resource hears its own locker's events; `{ allResources = true }` hears every
resource's (and the server's) lockers.

| Event | Table | Before phase |
| --- | --- | --- |
| `open` | `tab` | Yes: with `{ before = true }`, return `false` or call `event.Cancel()` to keep it shut (`Open` returns `"canceled"`). |
| `close` | `reason`: `"back"` (the player backed out), `"script"`, `"server"`, `"interrupt"`, `"disabled"` or `"stopped"` | No |
| `focus` | `weapon`: the focused weapon's handle (its id for another resource's locker) | No |
| `tab` | `tab` | No |
| `move` | `weapon`, `action`, `slot`, `moves`, `Refuse`; see [Moves](/locker/usage/moves#the-move-event). Nothing moves until a handler moves it. | No |

```lua
NativeLocker.AddEventHandler("close", function(event)
    print("The locker closed: " .. event.reason)
end)
```

## Client events

Local client events, for resources that don't load the API:

| Event | Arguments |
| --- | --- |
| `native-locker:opened` | the resource that opened it, or nil for the server |
| `native-locker:closed` | the reason |

## Server events

| Event | Arguments |
| --- | --- |
| `native-locker:server:opened` | `player`, `ok`, `reason` |
| `native-locker:server:closed` | `player`, `reason` |
