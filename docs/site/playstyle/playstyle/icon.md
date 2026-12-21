# The Passive Icon

The icon is a handle with a setter for each binding the HUD reads (the `PassiveIcon`
container):

| Key | Binding | Value | Default |
| --- | --- | --- | --- |
| `visible` | `isVisible` | `true` shows the shield | `false` |
| `state` | `setState` | `"pending"` (pulses), `"defensive"` or `"revoked"` (red) | `"defensive"` |

![The minimap with the Defensive shield in red at its bottom left](/screenshots/playstyle/revoked.webp)

*The shield in its `revoked` state. It shows with the rest of the HUD, such as while the weapon wheel is open.*

```lua
local icon = NativePlaystyle.GetIcon()

icon:SetVisible(true)                 -- Set<Key>(value)
icon:Set("state", "pending")          -- Set(key, value)
icon:Set({ state = "revoked" })       -- Set(table)
icon:Update({ visible = false })      -- Update(table)
icon:Get("state")                     -- Get(key)
icon:GetVisible()                     -- Get<Key>()
```

Each setter returns `false` when it refused the key or the value (`visible` takes a boolean,
`state` one of the three names), with a warning in the F8 console. `nil` (or
`NativePlaystyle.unset` in a table) gives a key back to its default. Keys set while
`native-playstyle` isn't started are kept and given to it when it starts.

## Who sets it

The last resource to set a key wins, and `Get` returns the key as it shows, whoever set it. When
a resource stops, the keys it set go back to their defaults. When native-playstyle restarts, each
resource's API gives it the keys that resource set again. native-playstyle hides the icon when it
starts and when it stops.

Nothing in native-playstyle sets the icon: it shows only what resources set. For an example that
runs a Defensive playstyle, see [The Example's Playstyle](./modes).
