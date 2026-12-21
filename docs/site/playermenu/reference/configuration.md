# Configuration

Server owners set the menu's settings in `native-playermenu/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.campLocationNext` | `true` | Whether the camp page's Set Camp Location row goes on to the size page by itself. With `false`, the row only sends `select` and the page stays. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset with `mounted` and `vehicle` off,
so the menu opens on horseback: melee, cover, cinematic cameras and the shop,
satchel, abilities and lobbies apps close it. `Open` takes `interrupts` to change them for one
open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_playermenu_debug 1` | Turns on [debug warnings](/playermenu/guide/debugging#debug-mode). |
| `native_playermenu_trace 1` | Prints every key a resource sets, every event the menu sends and when it opens and closes, to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.
