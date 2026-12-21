# Debugging

## Debug mode

`setr native_lobby_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`, when the game refuses the leave alert, when a list item has no `id`
or repeats one (the lobby leaves it out), and when a call changes a lobby your resource didn't
open (it does nothing). `NativeLobby.SetDebug(true)` turns it on from a script.

## Tracing

`setr native_lobby_trace 1` prints to the F8 console when the lobby opens and closes (with the
reason), each UI event it gets (its channel, event, hash, number, datastore and the element it is
about) and each event it sends to your resource (with its keys).

## The state command

`/native_lobby state` prints the open lobby: the resource that opened it, its title, the team
shown, the focused row, the player picked, and each player with their team.

## Common problems

| You see | It means |
| --- | --- |
| `NativeLobby.Open` returns `false, "noDefinition"` | The argument isn't a table. |
| `NativeLobby.Open` returns `false, "open"` | A lobby is already open. One shows at a time. |
| `NativeLobby.Open` returns `false, "busy"` | The game's lobbies menu already runs, or the game didn't let the lobby open in time. |
| `NativeLobby.Open` returns `false, "disabled"` | The suite's menus are turned off. |
| `NativeLobby.Open` returns `false, "canceled"` | A `before` handler of the `open` event stopped it. |
| `NativeLobby.Open` returns `false, "error"` | Writing the lobby's keys failed; the F8 console shows the error. |
| `NativeLobby.Open` returns `false, "notRunning"` | native-lobby isn't started. |
| `NativeLobby.Open` returns `false` and an interrupt's name | The player can't open a menu now, such as on a mount. See [Configuration](/lobby/reference/configuration). |
| The lobby stays open while another app, such as the satchel, shows over it | The lobby counts as open while the game keeps it running or active, and it is driven again when that app closes, with its timers and rows. |
| A setter returns `false` | Your resource's lobby isn't open, or there is no such element: a row, prompt, timer, option or action id the lobby doesn't have, or a team, player or outfit not in its list. |
| A key does nothing | The element has no such key: each page lists the keys each element shows. |
| A row doesn't show | Most rows are hidden by default: `NativeLobby.GetRow(id):SetVisible(true)`. |
| A stepper shows no arrows | It has fewer than two values, or it is disabled. |
| Back does nothing on the main page | The main page leaves on a held Back (about 1.8 s), as the game's **Quit** prompt does. A tap does nothing there. |
| **Buy Max** does nothing | It is a long hold: about 2 seconds. |
| The lobby opens on a row further down | The game keeps the main page's focus from the last lobby. |
| The teams lock timer reads **Posse Locks** | `native-missioninfo` replaced the game's **Teams Lock In** with its `lockTimerText`. Stop it, or clear that key. |
| The players page shows nobody | The team shown has no players: each player's `team` must be a team's id. |
| Picking the stable or loadout does nothing | Those rows only send `select`. What they open is your resource's. |
