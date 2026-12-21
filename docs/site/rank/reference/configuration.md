# Configuration

Server owners find the rank bar's settings in `native-rank/config.lua`. The bar has no settings of
its own: what it shows comes from the resources that set a rank.

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_rank_debug 1` | Turns on [debug warnings](/rank/guide/debugging#debug-mode). |
| `native_rank_trace 1` | Prints every write of the bar to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.
