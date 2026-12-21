# Configuration

Server owners set the book's timings, its counter camera and its interrupts in
`native-catalog/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.bookCloseMs` | `1500` | How long Back is held before the book closes. |
| `Config.counterCamera` | | The countertop camera: `fovDeg` (`44`), `zoomFovDeg` (`21`), `ease` (`0.5`), `yawSpeed` (`10`), `pitchSpeed` (`5`) and `shake` (`0.1`). |
| `Config.notifyDurationMs` | `4000` | How long the notice stays that tells the player why the book can't open or has closed. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset. An open's `interrupts` option
changes them for that open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_catalog_debug 1` | Turns on [debug warnings](/catalog/guide/debugging#debug-mode) for every resource. |
| `native_catalog_trace 1` | Prints the book's own steps to the F8 console. |
| `native_catalog_damage_check` | How damage is noticed: `event` (default), `natives` or `health`. |
| `native_catalog_combat_check` | What counts as combat: `enemies` (default), `game` or `either`. |

Set them with `setr` in `server.cfg`, or in the client console.
