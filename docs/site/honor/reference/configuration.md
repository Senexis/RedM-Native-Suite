# Configuration

Server owners set the bar's settings in `native-honor/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.hudContext` | `"HUD_CTX_HONOR_SHOW"` | The HUD context that shows the bar. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_honor_debug 1` | Turns on [debug warnings](/honor/guide/debugging#debug-mode). |

Set it with `setr` in `server.cfg`, or in the client console.
