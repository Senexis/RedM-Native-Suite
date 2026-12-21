# Quick Start

## From a client script

```lua
-- fxmanifest.lua
dependency "native-honor"
client_script "@native-honor/client/api.lua"
```

```lua
-- The icon moves to level 12 and the bar shows for 4 seconds
NativeHonor.SetLevel(12)

-- Change it without showing the bar, such as when the player joins
NativeHonor.SetLevel(5, { show = false })

-- The same, in the suite's other forms
NativeHonor.Set("level", 5, { show = false })
NativeHonor.Set({ level = 5 }, { show = false })

-- Keep the bar up while a menu about honor is open
NativeHonor.Show()
-- ...
NativeHonor.Hide()
```

## From the server

Most servers keep honor on the server. Turn your points into a level and set it for the player:

```lua
-- fxmanifest.lua
dependency "native-honor"
server_script "@native-honor/server/api.lua"
```

```lua
local function onHonorChanged(player, points)
    -- Points from -100 to 100: 0 is level 9
    NativeHonor.SetLevelFor(player, NativeHonor.GetLevelFor(points, -100, 100))
end
```

When your resource stops, the level it set is cleared and its shows end.
