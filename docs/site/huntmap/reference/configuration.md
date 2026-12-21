# Configuration

Server owners set the map's settings in `native-huntmap/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.showTimeoutMs` | `3000` | How long the map may take to come out in the player's hands after it opened; after that it closes with `"error"`. |
| `Config.notifyDurationMs` | `4000` | How long the notice stays that tells the player why the map doesn't open or closed. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `carrying = false` over it:
the map in the player's hands could count as carrying. An open's `interrupts` option changes them
for that open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_huntmap_debug 1` | Turns on [debug warnings](/huntmap/guide/debugging#debug-mode). |
| `native_huntmap_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-huntmap/config.lua`:

| Setting | Default | Meaning |
| --- | --- | --- |
| `treasureAreas` | `3` | How many areas a treasure hunt marks. |
| `notify` | `true` | Whether the player is told what a command marked, at the top left. |
| `notifyDurationMs` | `4000` | How long that notice stays. |
