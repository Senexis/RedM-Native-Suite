# The Fillet Prop

Five finger fillet draws its six key icons on the knife game's own prop, `p_fivefingerfillet_rt`,
not on the screen. The icons are one of the game's flow blocks, `minigames/fivefingerfillet_rt_flow`,
entered at its default entry point, with the state machine the game's fillet script creates. The flow draws onto the
prop's model by itself, so no render target is needed: you give the prop, and the icons show on it.
It is separate from the [table HUD](./table): both can be open, and each shows for the resource
that opened it. One prop screen shows at a time.

```lua
local screen = NativeMinigames.OpenFillet(prop) -- a p_fivefingerfillet_rt prop
```

`OpenFillet` refuses an entity that doesn't exist, one that isn't a `p_fivefingerfillet_rt`, and
a prop screen another resource has open. Opening again from the same resource replaces the
screen. The prop is yours: native-minigames neither creates nor deletes it, and the screen doesn't
follow it, so close the screen before you delete the prop.

The prop lies flat as it is made. To stand it in portrait with the icons upright, facing a viewer
looking along `heading` (for the player's view, the gameplay camera's heading,
`GetGameplayCamRot(2).z`), set its rotation after placing it:

```lua
SetEntityRotation(prop, 0.0, -90.0, heading + 90.0, 2, true)
```

Only the icons draw: the card itself is clear, and the icons show on its front face alone, so
from behind, or turned the other way, nothing shows. The six icons spread over an area larger than
the prop's card (about 0.21 x 0.43 m), so the ones at the edges draw past it. They are small: from
the gameplay camera, which sits a few metres behind the player, a prop beside the player is a few
pixels across, so hang it close to the camera to read them.

## The icons

`screen:GetIcon(index)` gives one of the six icons, from 1 to 6. Every icon starts hidden.

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `name` | The input whose icon shows | An input name, such as `"INPUT_MINIGAME_FFF_A"` | `"INPUT_MINIGAME_FFF_A"` |
| `visible` | Whether the icon shows | `true` or `false` | `false` |
| `pulsing` | Whether the icon pulses | `true` or `false` | `false` |

The fillet inputs are `INPUT_MINIGAME_FFF_A`, `INPUT_MINIGAME_FFF_X`,
`INPUT_MINIGAME_FFF_Y` and `INPUT_MINIGAME_FFF_B`, which show as the keys of the player's controls
(A, W, S and D on a keyboard). `INPUT_MINIGAME_FFF_ZOOM` shows the mouse icon.

```lua
local icon = screen:GetIcon(1)
icon:SetName("INPUT_MINIGAME_FFF_Y")      -- Set<Key>(value)
icon:Set("visible", true)                  -- Set(key, value)
icon:Update({ pulsing = true })
icon:GetName()                             -- Get<Key>()
```

Each setter returns `false` when it refused the value, with a warning in the F8 console. `nil`
(or `NativeMinigames.unset` in a table) gives a key back to its default. Keys change on screen as
soon as they're set.

## Closing

`NativeMinigames.CloseFillet()` (or `screen:Close()`) takes the flow off the prop and removes the
`FiveFingerFillet` datastore. The screen also closes when the resource that opened it stops. When
`native-minigames` restarts, the API opens the screen again on the same prop and gives it every
key you set.

## The example

`/filletprop` in `example-minigames` hangs a frozen prop without collision 0.8 m ahead of the
gameplay camera, 0.25 m to the right and 0.05 m below it, upright and facing the camera, so the
icons show beside you, clear of your body, for screenshots. It shows the
six icons and cycles them: each icon pulses in turn, the first swaps to the mouse icon and back, and
each hides in turn. `/filletprop leave` stops it and deletes the prop.

![The six fillet key icons, W, A, S, D, A and W, in the air beside the camera](/screenshots/minigames/fillet-icons.webp)
