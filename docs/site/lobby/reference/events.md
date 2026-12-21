# Events

Listen with `NativeLobby.AddEventHandler(name, handler, options)`, which returns a function that
stops listening. A handler hears your own resource's lobby; `{ allResources = true }` hears
every resource's. The elements an event is about come as handles, so `event.player:GetName()`
works; with `allResources`, they are plain ids.

| Event | Fields | When |
| --- | --- | --- |
| `open` | none | The lobby opened. With `{ before = true }`, a handler runs before it opens and can stop it with `event.Cancel()` or by returning `false`. |
| `close` | `reason` | The lobby closed: `"script"` (your resource closed it), `"exit"` (the player left), `"stopped"` (your resource or native-lobby stopped), `"disabled"` (the suite's menus were turned off), `"interrupt"` (an interrupt closed it) or `"back"` (the game closed its menu, as when the player backs out of it). |
| `focus` | `row`, `option`, `action`, `player`, `outfit`, `slot`, `horse`, `item`, `weapon`, `purchase`, `mission`, `invite` or `invitee` | The player moved onto a row. An action's focus also has the `player` picked. |
| `select` | `row`, `player`, `outfit`, `slot`, `horse`, `item`, `weapon` (with its `slot`), `mission`, `invite` or `invitee` | The player picked a main page row, a player (the player options open for them), an outfit, a loadout slot (its weapons open), a side page's row, or accepted an invite. |
| `action` | `action`, `player` | The player used a player option on the player picked. |
| `ready` | none | The player pressed **Ready Up**. |
| `joinTeam` | `team` | The player pressed **Join Team** on the team shown. |
| `showStable` | none | The player pressed **Show Stable** on the players page. |
| `team` | `team`, `index` | The teams stepper or a players page tab showed another team. |
| `position` | `index`, `value` | The player turned the preferred position stepper. |
| `option` | `option`, `index`, `value` | The player turned a game option. |
| `exit` | `posse` | The player answered the leave alert; `posse` is `true` when they left with their posse. The lobby closes after it. |
| `tab` | `page`, `index` | The player turned a side page's tab; the page shows that tab. |
| `view` | `page`, `view` | The player turned the stable's horse panel between `"stats"` and `"info"`. |
| `buy` | `purchase`, `max` | The player held to buy a purchase; `max` is `true` for **Buy Max**. |
| `inviteAll` | `index` | The player used **Invite All** on the invite players page; `index` is the tab shown. |
| `profile` | `invite` or `invitee` | The player asked for the profile of an invite's sender or of a player on the invite players page. |
| `delete` | `invite` | The player deleted an invite. |

The lobby changes nothing on these events but the stepper it turned, the team or tab it shows, the
loadout slot whose weapons it shows and the stable panel's view: what an event means is your
resource's.

## Client events

Local client events, for resources that don't load the API:

| Event | Arguments |
| --- | --- |
| `native-lobby:opened` | the resource whose lobby opened |
| `native-lobby:closed` | the reason, as `close` gives it |
