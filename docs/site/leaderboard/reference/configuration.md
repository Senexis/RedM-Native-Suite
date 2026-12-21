# Configuration

Server owners set the leaderboard's settings in `native-leaderboard/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.holdControl` | `"INPUT_SELECT_RADAR_MODE"` | The key a board with [`hold`](/leaderboard/board/screens#holding-to-look) shows its standings on while it is held. |
| `Config.holdBlocks` | `{ "INPUT_HUD_SPECIAL" }` | The game's controls on the same key that are turned off while the hold key shows the standings. In RedM, holding the key also switches the radar's display. |
| `Config.closeControls` | `{ "INPUT_FRONTEND_CANCEL", "INPUT_FRONTEND_PAUSE", "INPUT_FRONTEND_PAUSE_ALTERNATE" }` | The keys that close the standings, which have no Back of their own. They are turned off while the standings show, so Esc doesn't open the pause menu. |
| `Config.blockedControls` | `{ "INPUT_MAP", "INPUT_OPEN_SATCHEL_MENU", "INPUT_OPEN_WHEEL_MENU" }` | The game's controls turned off while a screen a script opened shows. The pause menu is closed at once there too. |
| `Config.cursorControls` | `{ axes = { "INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD" }, up = { "INPUT_FRONTEND_UP" }, down = { "INPUT_FRONTEND_DOWN" } }` | The controls that move a board's [cursor](/leaderboard/board/screens#the-cursor): each of `axes` (the game's scoreboard scroll, which the arrow keys drive on PC) moves one row each time it goes past half way (down positive), one row a frame at most; `up` and `down` are presses (the arrow keys). Each is turned off while read. The mouse wheel reads on no control while the leaderboard app runs, so it can't be added here. |
| `Config.cursorBlocks` | `{ "INPUT_OPEN_WHEEL_MENU", "INPUT_RADIAL_MENU_SLOT_NAV_NEXT", "INPUT_RADIAL_MENU_SLOT_NAV_PREV", "INPUT_RADIAL_MENU_SLOT_NAV_NEXT_ALTERNATE", "INPUT_RADIAL_MENU_SLOT_NAV_PREV_ALTERNATE", "INPUT_SELECT_NEXT_WEAPON", "INPUT_SELECT_PREV_WEAPON", "INPUT_NEXT_WEAPON", "INPUT_PREV_WEAPON", "INPUT_SNIPER_ZOOM", "INPUT_SNIPER_ZOOM_IN_ONLY", "INPUT_SNIPER_ZOOM_OUT_ONLY", "INPUT_IRON_SIGHT" }` | The game's controls turned off while a cursor can move, so the mouse wheel and the arrow keys don't open the weapon wheel, switch weapons, zoom a scope or toggle iron sights. |
| `Config.sounds` | the game's | The sounds of the standings (`show`, `hide`), the results (`accept`, `like`, `dislike`) and the cursor (`move`, the shop menus' step sound): `{ name, soundSet }`, or `false` for none. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Change or add a call there to change one
for this resource only, such as `NativeLib.SetLaunchWaitMs(5000)` or
`NativeLib.SetInterrupt("mounted", true)`.

Its [interrupts](/lib/guide/interrupts) start from the `"none"` preset (every check off), with
`pause = true`, `app = true`, `fade = "close"` over it. An open's `interrupts` option changes them
for that open.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_leaderboard_debug 1` | Turns on [debug warnings](/leaderboard/guide/debugging#debug-mode). |
| `native_leaderboard_trace 1` | Prints why the hold key didn't open the standings, and the app's events the screens don't handle. |
| `native_leaderboard_input_probe 1` | Each frame a screen shows, prints every scroll-related control that reads something (just pressed, released, normal; enabled and disabled; pads 0 and 2). Off by default: it prints a line every frame a control reads. |

Set them with `setr` in `server.cfg`, or in the client console.
