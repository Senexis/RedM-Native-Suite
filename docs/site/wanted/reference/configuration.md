# Configuration

`native-wanted/config.lua` has no settings of its own.

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

This resource changes none of them, so every [interrupt](/lib/guide/interrupts) check is off.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_wanted_debug 1` | Turns on [debug warnings](/wanted/guide/debugging#debug-mode). |
| `native_wanted_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-wanted/config.lua` holds the show's settings:

| Setting | Default | Meaning |
| --- | --- | --- |
| `bountyDollars` | `12.5` | The bounty the spotted message shows when `/wanted spotted` has none; `0` shows **No Bounty**. |
| `crime` | `"murder"` | The crime the messages name when a command has none. |
| `playSounds` | `true` | Whether the witness's message plays the game's `Witness` sound as it shows. The spotted message's `Wanted_Spotted` comes with its flash, which the HUD plays, so it plays either way. |
| `warningTitle`, `warningText` | `false` | The bounty hunter warning's texts, set as the example starts; `false` keeps the game's. They are thought to show only when the example starts before the warning first shows in the session, and going back to `false` to show the game's again only after a rejoin (not yet checked in game). See [The texts](/wanted/display/warning#the-texts). |
