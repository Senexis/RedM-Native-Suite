# Configuration

Server owners set the overlay's HUD context, timings and interrupts in
`native-translate/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.hudContext` | `"HUD_CTX_TRANSLATE_OVERLAY"` | The HUD context enabled each frame while the overlay shows, or `false` for none. |
| `Config.showTimeoutMs` | `1000` | How long the overlay may take to show after it launched; past it the page closes with `"error"`. |
| `Config.notifyDurationMs` | `4000` | How long the notice stays that tells the player why the overlay doesn't open or closed. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `carrying = false` and
`inspecting = false` over it. The
`interrupts` option of [`NativeTranslate.Open`](/translate/pages/opening) changes them for that
open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_translate_debug 1` | Turns on [debug warnings](/translate/guide/debugging#debug-mode). |
| `native_translate_trace 1` | Prints the overlay's steps to the F8 console. |
| `native_translate_damage_check` | How damage is noticed: `event` (default), `natives` or `health`. |
| `native_translate_combat_check` | What counts as combat: `enemies` (default), `game` or `either`. |

Set them with `setr` in `server.cfg`, or in the client console.
