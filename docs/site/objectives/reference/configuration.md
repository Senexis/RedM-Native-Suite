# Configuration

Server owners set the objective line's settings in `native-objectives/client/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.maxSteps` | `6` | The most [step dots](/objectives/objective/steps) an objective shows. |
| `Config.checkIntervalMs` | `250` | How often a [timed line](/objectives/objective/line#timed-lines) is checked while it shows. |
| `Config.expireGraceMs` | `1000` | How long past its duration a timed line counts as ended when the game's feed never says so. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_objectives_debug 1` | Turns on [debug warnings](/objectives/guide/debugging#debug-mode). |
| `native_objectives_trace 1` | Prints each line posted and what ended a timed line to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.
