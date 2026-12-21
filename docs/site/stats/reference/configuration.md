# Configuration

Server owners set the stats screen's settings in `native-stats/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.refreshIntervalMs` | `1000` | How often the cards and the page that shows are built again while the screen is open, so live values follow; `0` builds them only when a page shows. |
| `Config.fillPauseMenu` | `true` | Whether the game's pause menu shows the pages too. Its Player tile opens the same screens, which nothing fills in RedM; while the pause menu is open native-stats fills and answers them as it does its own screen. |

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
| `native_stats_debug 1` | Turns on [debug warnings](/stats/guide/debugging#debug-mode). |
| `native_stats_trace 1` | Prints the library's traces to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.
