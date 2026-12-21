# Configuration

Server owners set how the wheel behaves in `native-emotes/client/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.openOnGamePrompt` | `true` | Opens the wheel on the game's emote prompt (holding the emote control). |
| `Config.useOnRelease` | `true` | Sends the focused slot's `use` event when the player lets go of the emote control. |

How emotes play, the game's slot buttons, how the people around answer, gun spinning and keeping
favorites are the example's settings, in `example-emotes/config.lua`: `playback`,
`gameButtons`, `remember`, `gunSpinning` and `reactions` (see
[People Around](/emotes/wheel/reactions) and [Gun Spinning](/emotes/wheel/gun-spinning)).

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `damage = false`, `pause =
true`, `combat = false`, `melee = true`, `vehicle = true`, `looting = true`, `crouching = true`,
`cover = true`, `flag = true`, `cinematic = true`, `apps = { "shop_menu", "abilities" }` over it.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_emotes_debug 1` | Turns on [debug warnings](/emotes/guide/debugging). |
| `native_emotes_trace 1` | Prints the wheel's own steps to the F8 console. |
| `native_emotes_damage_check`, `native_emotes_combat_check` | How the `damage` and `combat` [interrupts](/lib/guide/interrupts#how-each-check-is-noticed) are noticed. |

Set them with `setr` in `server.cfg`, or in the client console.
