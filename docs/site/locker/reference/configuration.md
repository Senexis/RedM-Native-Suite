# Configuration

Server owners set the locker's rules in `native-locker/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.reasonMs` | `4000` | How long a refused move's reason stays in the footer. |
| `Config.notifyDurationMs` | `4000` | How long the notice at the top left that says why the locker closed (such as getting on a horse) shows. |
| `Config.sounds` | game sounds | The sounds of `equip`, `store`, `stow` and `refused`, as `{ name, sound set }`, or `false` for none. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `melee = true`, `mounted =
true`, `vehicle = true`, `cover = true`, `horse = "open"`, `cinematic = true`, `apps = {
"shop_menu", "satchel", "abilities" }` over it. An open's `interrupts` option changes them for that
open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_locker_debug 1` | Turns on [debug warnings](/locker/guide/debugging#debug-mode). |
| `native_locker_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

The sidearm rule and the holster on open are `example-locker`'s, not settings: see
[The sidearm the player must keep](/locker/usage/moves#the-sidearm-the-player-must-keep).
