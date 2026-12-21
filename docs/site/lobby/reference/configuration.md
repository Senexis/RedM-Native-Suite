# Configuration

Server owners set the lobby's setting in `native-lobby/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.notifyDurationMs` | `4000` | How long the notice at the top left that says why the lobby closed (such as getting on a horse) shows. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `melee = true`, `mounted =
true`, `vehicle = true`, `cover = true`, `horse = "open"`, `cinematic = true`, `apps = {
"shop_menu", "satchel", "abilities" }` over it. A definition's `interrupts` changes them for that
open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_lobby_debug 1` | Turns on [debug warnings](/lobby/guide/debugging#debug-mode). |
| `native_lobby_trace 1` | Prints the lobby's opens and closes, the UI events it gets and the events it sends to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-lobby/config.lua` holds the sample lobby's settings:

| Setting | Default | Meaning |
| --- | --- | --- |
| `teamSize` | `4` | How many players each team takes; **Join Team** is disabled on a full team. |
| `readyDelayMs` | `4000` | How long each sample player waits before readying up, in ms. |
| `teamsLockSeconds` | `60` | How long the teams lock timer runs from the open, in seconds; then the teams lock. |
| `countdownSeconds` | `10` | How long the start countdown runs once everyone is ready, in seconds. |
