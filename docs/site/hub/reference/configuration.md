# Configuration

`native-hub/config.lua` holds every setting native-lib reads. The tile and coupons aren't config: a
resource sets them with [`NativeHub.GetTile`](/hub/pages/hub) and [`NativeHub.AddCoupon`](/hub/pages/coupons).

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
| `native_hub_debug 1` | Turns on [debug warnings](/hub/guide/debugging#debug-mode). |
| `native_hub_trace 1` | Prints the pages' UI events and the rows written to the F8 console. |
| `native_hub_damage_check`, `native_hub_combat_check` | How the `damage` and `combat` [interrupts](/lib/guide/interrupts#how-each-check-is-noticed) are noticed. |

Set them with `setr` in `server.cfg`, or in the client console.
