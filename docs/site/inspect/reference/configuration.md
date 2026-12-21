# Configuration

Server owners set the card's settings in `native-inspect/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.hudContext` | `"HUD_CTX_INSPECT_ITEM"` | The HUD context turned on while the card shows (it takes the radar away), or `false` for none. |
| `Config.flowTimeoutMs` | `5000` | How long the card waits for its flow block to load before it gives up. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_inspect_debug 1` | Turns on [debug warnings](/inspect/guide/debugging#debug-mode). |
| `native_inspect_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-inspect/config.lua` holds how the example reads a weapon:

| Setting | Default | Meaning |
| --- | --- | --- |
| `wearEffect` | `0.25` | How much of a stat a fully dirty weapon loses, from 0 to 1. |
| `cleanMs` | `3000` | How long `/inspect clean` takes. |
| `statMax` | `100` | How far each stat bar's track runs. |
