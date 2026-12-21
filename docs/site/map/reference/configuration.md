# Configuration

Server owners set how the map behaves in `native-map/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.imageWaitMs` | `2000` | How long a card waits for its picture before it shows without it. |
| `Config.cardInfoType` | `200` | The map card type a blip with a card gets. The map only focuses a blip that has map card info; the game's own map script writes its own cards for the types 1 to 86, so the default is one it doesn't know. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off. The
interrupts only apply to `Open`: the player opens the map from the pause menu wherever they are.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_map_debug 1` | Turns on [debug warnings](/map/guide/debugging#debug-mode). |
| `native_map_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.
