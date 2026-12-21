# Configuration

Server owners set the screen's settings in `native-missioninfo/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.closeOnBack` | `true` | Whether **Back** closes the screen. With `false`, only your resource closes it. |
| `Config.readyControl` | `"INPUT_GAME_MENU_ACCEPT"` | The control of the **Ready Up** prompt the core draws. |
| `Config.profileControl` | `"INPUT_GAME_MENU_OPTION"` | The control of the profile prompt. |
| `Config.imageWaitMs` | `2000` | How long an open waits for the picture's texture dictionary to load. A picture that loads later shows then. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) are the `"menu"` preset, with `mounted = true` and `aiming = true` over it: the screen shows next to play, so riding
off or drawing a gun closes it. `Open` takes `interrupts` to change them for one open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_missioninfo_debug 1` | Turns on [debug warnings](/missioninfo/guide/debugging#debug-mode). |
| `native_missioninfo_trace 1` | Prints the library's trace lines to the F8 console. |

Set them with `setr` in `server.cfg`, or in the client console.

## The example's settings

`example-missioninfo/config.lua` holds the briefing's settings:

| Setting | Default | Meaning |
| --- | --- | --- |
| `image` | `{ "map_card_story_clay2_rhodes", "image" }` | The mission's picture. |
| `minPlayers`, `maxPlayers` | `1`, `4` | How many players the mission takes. |
| `countdownSeconds` | `60` | How long the lobby's start timer counts down. |
| `readyCountdownSeconds` | `10` | What the start timer drops to once the player is ready. |
| `lockBeforeSeconds` | `5` | How long before the start the lock timer runs out. |
| `ammoClip`, `ammoReserve` | `6`, `48` | The ammo the lobby's panel shows. |
| `playSounds` | `true` | Whether the screen plays the game's sound as it shows and hides. |
