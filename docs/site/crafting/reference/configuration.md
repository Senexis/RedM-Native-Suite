# Configuration

Server owners set the menu's timings in `native-crafting/config.lua`. Its title, tabs and
prompts are set by the resource that opens it: see [Open options](/crafting/menu/recipes#open-options) and
[Prompts](/crafting/menu/prompts).

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.craftTimeoutMs` | `30000` | How long a craft waits for `onCraft` before it counts as failed. |
| `Config.blockControls` | `true` | Keeps the controls the game's crafting menu blocks (attacks, the wheels, the satchel, moving) blocked while it is open. |
| `Config.sounds` | `true` | Plays the game's crafting sounds. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `melee = true`, `mounted =
true`, `vehicle = true`, `scenario = false`, `cover = true`, `horse = "open"`, `cinematic = true`,
`apps = { "shop_menu", "satchel", "abilities" }` over it. An open's `interrupts` option changes them
for that open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_crafting_debug 1` | Turns on [debug warnings](/crafting/guide/debugging#debug-mode). |
| `native_crafting_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.
