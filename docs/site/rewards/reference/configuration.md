# Configuration

`native-rewards/config.lua` holds the client's settings, and every setting native-lib reads. The
pass isn't config: a resource sets it with [`NativeRewards.SetPass`](/rewards/pass/passes).

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.sounds` | the game's | The sounds of `claim` (a handler set a reward's `owned`), `rank` (a handler set a rank's `rulerEnabled`: the player reached it), `vip` (a handler set the pass's `vip`) and `toast`, while the page is open: `{ name, soundSet }`, or `false` for none. |
| `Config.screenEffect` | `"MP_RewardsExposureLoop"` | The screen effect while the page is open; `false` for none. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset. An open's `interrupts` option
changes them for that open.

## Texts

The game's season texts come from data RedM doesn't load, so the page's texts are the resource's
own, in `native-rewards/locales/en.lua`, for every text a resource leaves unset.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_rewards_debug 1` | Turns on [debug warnings](/rewards/guide/debugging#debug-mode). |
| `native_rewards_trace 1` | Prints the client's own steps to the F8 console. |
| `native_rewards_damage_check`, `native_rewards_combat_check` | How the `damage` and `combat` [interrupts](/lib/guide/interrupts#how-each-check-is-noticed) are noticed. |
