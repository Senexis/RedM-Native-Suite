# Configuration

`native-abilities/config.lua` has no settings of its own. The cards, prices and slots aren't config:
resources set them through [the handles](/abilities/cards/cards).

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
| `native_abilities_debug 1` | Turns on [debug warnings](/abilities/guide/debugging#debug-mode). |
| `native_abilities_trace 1` | Prints the resource's own steps to the F8 console. |
| `native_abilities_damage_check`, `native_abilities_combat_check` | How the `damage` and `combat` [interrupts](/lib/guide/interrupts#how-each-check-is-noticed) are noticed. |
