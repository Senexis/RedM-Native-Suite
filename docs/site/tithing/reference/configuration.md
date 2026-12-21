# Configuration

Server owners set the panel's HUD context and supply colors in `native-tithing/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.hudContext` | `"HUD_CTX_TITHING"` | The HUD context enabled while the panel shows. `"HUD_CTX_TITHING"` shows the panel and fades out the game's own cash, which the panel shows itself. `"HUD_CTX_IN_CAMP_WITH_SUPPLIES"` hides the panel in RedM, so don't use it. `false` enables none, for a resource that turns a context on itself. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_tithing_debug 1` | Turns on [debug warnings](/tithing/guide/debugging#debug-mode). |
| `native_tithing_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.
