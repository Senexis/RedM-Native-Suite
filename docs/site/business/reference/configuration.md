# Configuration

`native-business/client/config.lua` holds the [trader menu](/business/menus/trader-menu)'s
settings. A board has none: it shows what a resource gives it, in the game's own panels.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.showTimeoutMs` | `1000` | How long the trader menu may take to show after it launched before it counts as not shown (`onClose` reason `"error"`). |
| `Config.notifyDurationMs` | `4000` | How long the notice stays that tells the player why the trader menu didn't open or closed. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `mounted = true`, `carrying =
false`, `apps = { "shop_menu" }` over it. An open's `interrupts` option changes them for that open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_business_debug 1` | Turns on [debug warnings](/business/guide/debugging#debug-mode). |
| `native_business_trace 1` | Prints each HUD context the boards turn on or off, the trader menu opening and closing, its prompts, and any event it sends that has no meaning yet. |

Set them with `setr` in `server.cfg`, or in the client console.
