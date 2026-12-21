# Configuration

`native-playstyle/config.lua` has no settings of its own.

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off, as
the icon never closes.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_playstyle_debug 1` | Turns on [debug warnings](/playstyle/guide/debugging#debug-mode). |
| `native_playstyle_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-playstyle/config.lua` holds the playstyle's settings:

| Setting | Default | Meaning |
| --- | --- | --- |
| `enableDelayMs` | `30000` | How long going Defensive takes, while the icon pulses. |
| `disableDelayMs` | `30000` | How long leaving Defensive takes. |
| `revokedShowMs` | `3000` | How long the red icon shows after a revoke. |
| `setPassive` | `true` | Whether Defensive sets the passive flag. |
| `revokeOnAttack` | `true` | Whether hurting another player revokes Defensive. |
| `remember` | `true` | Whether the playstyle is kept for the next session. |
| `tickers` | `true` | Whether switches post feed tickers. |
| `sounds` | `Defense_Enabled` and `Defense_Disabled` | The sounds of `enabled` and `disabled`: `{ name, soundSet }`, or `false` for none. |
