# Configuration

Server owners set how the menu behaves in `native-fasttravel/config.lua`. The menu never moves
the player: the trip is your resource's (see [Traveling](/fasttravel/menu/traveling)), so its
only settings are the library's.

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `melee = true`, `apps = {
"shop_menu", "abilities" }` over it. An open's `interrupts` option changes them for that open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_fasttravel_debug 1` | Turns on [debug warnings](/fasttravel/guide/debugging#debug-mode). |
| `native_fasttravel_trace 1` | Prints when the menu opens and closes, and why. |
| `native_fasttravel_damage_check`, `native_fasttravel_combat_check` | How the `damage` and `combat` [interrupts](/lib/guide/interrupts#how-each-check-is-noticed) are noticed. |

## The example's settings

`example-fasttravel/config.lua` holds the example's own rules and the trip it makes:

| Setting | Default | Meaning |
| --- | --- | --- |
| `command` | `"fasttravel_example"` | The example's command. |
| `farePerKm` | `0.5` | Dollars per kilometer from the player to a station. |
| `minimumFare` | `2` | The lowest fare, in dollars. |
| `hereDistanceM` | `150.0` | Within this many meters of a station the player is at it, and the station is disabled. |
| `cash` | `15.0` | The cash the example says the player has, until `/fasttravel_example cash` changes it. |
| `serverDelayMs` | `1500` | How long the stand-in for a server takes to take the fare, with `manual` on. |
| `fadeMs` | `1000` | How long the screen takes to fade out before the move, and back in after it. |
| `groundWaitMs` | `5000` | How long the move waits at most for the ground to load before the screen fades in. |
| `withMount` | `true` | The player's horse or wagon travels with them. |
| `roadDistanceM` | `80.0` | A horse or wagon arrives on the closest road within this distance of the station, along it; with none, at the station. |
| `roadWaitMs` | `2000` | How long the move waits at most for the roads around the station to load. |
| `groundRangeM` | `10.0` | Ground is taken within this many meters of the arrival's height; with none, the player goes back where they were and gets the fare back. |
