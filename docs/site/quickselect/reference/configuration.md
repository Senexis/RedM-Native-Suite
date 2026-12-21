# Configuration

`native-quickselect/config.lua` has only the library's settings: what the wheels show, such as
the [horse panel](/quickselect/wheels/horse) and the [Put Away](/quickselect/wheels/fishing#put-away)
prompt, is set through the API (`SetHorsePanel`, `SetPutAway`).

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) start from the `"none"` preset (every check off), with `apps
= { "shop_menu", "abilities" }` set for the `app` check: nothing closes the wheels until you turn a
check on, such as `NativeLib.SetInterrupt("app", true)`. The game opens the wheels, so there is no
open to pass an `interrupts` option to. See
[Keeping the Wheels Closed](/quickselect/wheels/closing#interrupts).

## Convars

| Convar | Meaning |
| --- | --- |
| `native_quickselect_debug 1` | Turns on [debug warnings](/quickselect/guide/debugging#debug-mode). |
| `native_quickselect_trace 1` | Prints when the wheel opens and closes, why it closed, and the wheels' UI events. |
| `native_quickselect_damage_check`, `native_quickselect_combat_check` | How the `damage` and `combat` [interrupts](/lib/guide/interrupts#how-each-check-is-noticed) are noticed. |

## The example's settings

`example-quickselect/config.lua` has one setting, `command` (default `"quickselect_example"`), the
name of the example's command.
