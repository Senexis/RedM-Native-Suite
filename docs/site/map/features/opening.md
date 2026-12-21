# Opening

```lua
CreateThread(function()
    NativeMap.Open()                                           -- as the pause menu opens it
    NativeMap.Open({ coords = vector3(-281.0, 790.0, 118.0) }) -- centered on a point
    NativeMap.Open({ coords = coords, radius = 50.0 })         -- and zoomed to 50 m around it
end)

NativeMap.Close()   -- closes the map and the pause menu it was opened from
NativeMap.IsOpen()  -- however it was opened
```

`Open` centers the map on `coords` (`radius` is 100 m by default) and launches it. Call it from a thread. It returns `true`, or
`false` and why:

| Reason | It means |
| --- | --- |
| `"stopped"` | `native-map` isn't running. |
| `"open"` | The map is already open. |
| `"disabled"` | A resource turned the suite's UIs off. |
| `"coords"` | `coords` isn't a `vector3` or a table with `x`, `y` and `z`. |
| `"busy"` | The game didn't launch the map, such as while another UI app is up. |
| an interrupt's name | That [interrupt](/lib/guide/interrupts) holds. |

![The full-screen map opened on Valentine, with the example's blips around the town and the prompts Add Marker, Index, Waypoint and Back at the bottom](/screenshots/map/opened.webp)

The interrupts only apply to `Open`, and all are off by default, since the player opens the map
from the pause menu wherever they are. `interrupts` turns some on for one open:

```lua
NativeMap.Open({ coords = coords, interrupts = { dead = true, combat = "open" } })
```

A check set to `true` or `"close"` also closes a map that `Open` opened once it holds.
