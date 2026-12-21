# Configuration

`native-death/config.lua` has no settings of its own.

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_death_debug 1` | Turns on [debug warnings](/death/guide/debugging#debug-mode). |
| `native_death_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-death/config.lua` holds the rules' settings:

| Setting | Default | Meaning |
| --- | --- | --- |
| `takeOverRespawn` | `true` | Whether the example turns RedM's `spawnmanager` auto spawn off, when it starts and on every death, so only the Respawn prompt brings the player back. |
| `killCam` | `true` | Whether the screen opens on the game's kill cam, looking at the killer. The screen's picture is the photo the kill cam takes. |
| `sampleKillCam` | `true` | Whether `/death show` runs the kill cam too, on the player, so the sample screen has a picture. |
| `respawnFallbackMs` | `30000` | How long after the screen shows the example brings the player back nearby itself when the Respawn prompt hasn't; `nil` turns it off. |
| `camp` | Valentine | Where Toggle Respawn can send the player (`position`, `heading`); `nil` hides Toggle Respawn. |
| `parley`, `pressCharges`, `feud` | `true` | Whether a player's killer offers each prompt. |
| `hintMs` | `10000` | How long the parley hint shows over the screen. |
| `checkIntervalMs` | `250` | How often the example looks for the player's death and the deaths they caused. |

The Respawn prompt's default timings: the prompts show with the screen, and Respawn fills by
itself 15 seconds later or after a 570 ms hold. To change them, set
the prompt's `autoFillMs`, `holdMs` or `screenWaitMs` keys (see [The Prompts](/death/screen/prompts)).
