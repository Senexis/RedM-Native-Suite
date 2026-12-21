# Configuration

Server owners set the HUD's timings in `native-hud/client/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.hudContext` | `"HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"` | The HUD context enabled while a HUD shows (with a layout or only the [corner lines](/hud/parts/corner)), or `false` for none. |
| `Config.baitHudContext` | `"HUD_CTX_FISHING"` | The HUD context enabled while the [bait counter](/hud/parts/bait-counter) shows, or `false` to enable one yourself. The game's own also hides the ammo, cash and honor and fades the radar out. |
| `Config.capitaleContext` | `"HUD_CTX_MP_OUTLAW_MISSIONS_MENU"` | The HUD context enabled while the [capitale counter](/hud/parts/capitale) shows, or `false` for none. |
| `Config.countdownMs` | `3500` | How long the [3-2-1 countdown](/hud/parts/countdown)'s trigger stays set. |
| `Config.flowTimeoutMs` | `5000` | How long the HUD waits for the game's flow block (and each [match screen](/hud/parts/match-screens)'s) to load. |
| `Config.exitTimeoutMs` | `1000` | How long a layout change waits for the old layout to exit, and a match screen for its flow to exit when it goes. |
| `Config.dictTimeoutMs` | `3000` | How long a HUD waits for its icons' texture dictionaries before it shows without them. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_hud_debug 1` | Turns on [debug warnings](/hud/guide/debugging#debug-mode). |
| `native_hud_trace 1` | Prints the HUD's steps to the F8 console: how long its state machine took to exit, and each bait counter key that is set. See [Tracing](/hud/guide/debugging#tracing). |

Set them with `setr` in `server.cfg`, or in the client console.
