# Showing the Bar

The bar is hidden until something shows it.

## When the level changes

`NativeHonor.SetLevel` shows the bar for 4 seconds when the level changes, and the icon moves from the old level to the new one.

```lua
NativeHonor.SetLevel(10) -- Shows for 4 seconds
NativeHonor.SetLevel(11, { showMs = 8000 }) -- Shows for 8 seconds
NativeHonor.SetLevel(12, { show = false }) -- Doesn't show
```

`showMs` is in milliseconds, and `4000` when it isn't a number. Setting the level it already has
shows nothing, and neither does clearing a level.

## For a time, or held up

```lua
NativeHonor.Show(2000) -- Shows for 2 seconds
NativeHonor.Show() -- Shows until this resource calls NativeHonor.Hide
NativeHonor.Hide()
```

A show that starts while another runs keeps the bar up until the later one ends. A resource's own
timed shows end at the later of their times.

## Each resource's shows

Each resource's shows are its own. `NativeHonor.Hide` ends only the calling resource's shows,
so the bar stays up while another resource holds it or its time hasn't run out.
`NativeHonor.IsShown` says whether the bar is up for any resource. When a resource stops, its
shows end.

Shows the server API starts (`ShowFor`, or `SetLevelFor` with a changed level) belong to the
server-side resource, apart from the same resource's client shows. End them with `HideFor`;
`NativeHonor.Hide()` on the client doesn't.

Holding the reveal HUD input shows the bar too, with the level last set, whatever
`native-honor` is doing.
