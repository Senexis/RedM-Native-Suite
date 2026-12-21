# Configuration

`native-location/config.lua` has no settings of its own.

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_location_debug 1` | Turns on [debug warnings](/location/guide/debugging#debug-mode). |
| `native_location_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-location/config.lua` holds the rules' settings:

| Setting | Default | Meaning |
| --- | --- | --- |
| `durationMs` | `4000` | How long the bar shows. |
| `showOnReveal` | `true` | Whether the bar shows when the player reveals the HUD. |
| `showOnArrival` | `true` | Whether the bar shows on the way into a town or settlement. |
| `showOnDistrictChange` | `true` | Whether the bar warns on the way into another state while wanted, or into a restricted district. |
| `showEpilogueNames` | `false` | Whether Pronghorn Ranch, Shepherd's Rise and Beecher's Hope show their names. |
| `checkIntervalMs` | `250` | How often the example checks where the player is, for arriving and changing districts. |
