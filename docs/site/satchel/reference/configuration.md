# Configuration

Server owners set how the satchel behaves in `native-satchel/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.openControl`, `Config.openHoldMs` | `"INPUT_OPEN_SATCHEL_MENU"`, `250` | The key that opens it and how long it is held; `false` for no key. |
| `Config.notifyDurationMs` | `4000` | How long the notice at the top left shows when the satchel doesn't open or closes for an interrupt (swimming, deep water, combat, ...). |
| `Config.blockControls` | `true` | Keeps the controls the game's satchel blocks (jump, sprint, melee, the wheels, ...) from acting while it is open. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `damage = false`, `combat =
false`, `melee = true`, `vehicle = true`, `horse = "open"`, `cinematic = true`, `apps = {
"shop_menu", "abilities" }` over it. An open's `interrupts` option changes them for that open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_satchel_debug 1` | Turns on [debug warnings](/satchel/guide/debugging#debug-mode). |
| `native_satchel_trace 1` | Prints the satchel's own steps to the F8 console. |
| `native_satchel_damage_check`, `native_satchel_combat_check` | How the `damage` and `combat` [interrupts](/lib/guide/interrupts#how-each-check-is-noticed) are noticed. |
