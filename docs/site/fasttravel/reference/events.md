# Events

```lua
local off = NativeFastTravel.AddEventHandler("select", function(event)
    print(event.destination, event.price, event.region)
end)
```

The events of a menu reach the resource that opened it. With `{ allResources = true }` your
handlers also hear other resources' menus. The function returned stops listening.

| Event | When | Fields |
| --- | --- | --- |
| `open` | The menu opened. | none |
| `close` | It closed. | `reason`: `"select"` (the player picked a destination), `"back"`, `"script"` (`Close`), `"interrupt"`, `"disabled"` (the suite's UIs were turned off) or `"stopped"` (its owner stopped); `destination` with `"select"` |
| `focus` | The player moved to a destination. | `destination` (its id), `price`, `region`, `data` |
| `region` | The player moved the region filter. | `region` (its id) |
| `select` | The player picked a destination, which closes the menu. | `destination`, `price`, `region`, `data` |

`select` also has a `"before"` phase, which can refuse the pick and keep the menu open: see
[Refusing a Pick](/fasttravel/menu/traveling#refusing-a-pick). A handler for every resource's
menus can refuse a pick too, but its reason doesn't show.

The menu never moves the player, so there is no arrival event: your resource knows when its own
trip ends.

## Reading the state

`NativeFastTravel.IsOpen()` and `GetFocused()` (described as `focus` describes it) read the menu
at any time.
