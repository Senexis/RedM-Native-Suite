# Configuration

Server owners set the display's settings in `native-camera/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.hudContext` | `"HUD_CTX_PLAYER_CAMERA_MODE"` | The HUD context `visible` turns on: it shows the display's lines and hides most of the rest of the HUD. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_camera_debug 1` | Turns on [debug warnings](/camera/guide/debugging#debug-mode). |
| `native_camera_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-camera/config.lua` holds the example's camera:

| Setting | Default | Meaning |
| --- | --- | --- |
| `rollCapacity` | `30` | How many photos the example's roll holds. |
| `intensity` | `100` | The filter intensity `/camera filter` uses when the command gives none. |
