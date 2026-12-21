# Configuration

`native-roles/config.lua` holds the client's settings, and every setting native-lib reads. The
roles aren't config: your resource adds them with [`NativeRoles.AddRole`](/roles/roles/roles).

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.toasts` | `{ rankUp = true }` | Whether `role:ShowRankUp` shows its toast. |
| `Config.sounds` | the game's | The sounds of `unlock` (a role unlocked while the screens are open), `take` (a kit item owned while they are open) and `toast`: `{ name, soundSet }`, or `false` for none. |
| `Config.screenEffect` | `"MP_RewardsExposureLoop"` | The screen effect while a role's page shows; `false` for none. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset. An open's `interrupts` option
changes them for that open.

## Texts

The game's own texts come first: the five roles' names, descriptions and tooltips, the tiers, the
kits, the rank lines, the prompts and the rank-up toast. The texts the game words for one role
only, such as "Unlocks when you reach Trader Rank 3", are the resource's own, in
`native-roles/locales/en.lua`. Any of them can be replaced through a role's, rank's or item's
text keys.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_roles_debug 1` | Turns on [debug warnings](/roles/guide/debugging#debug-mode). |
| `native_roles_trace 1` | Prints the client's own steps to the F8 console. |
| `native_roles_damage_check`, `native_roles_combat_check` | How the `damage` and `combat` [interrupts](/lib/guide/interrupts#how-each-check-is-noticed) are noticed. |
