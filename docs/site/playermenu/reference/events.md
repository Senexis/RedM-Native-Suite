# Events

Listen with `NativePlayerMenu.AddEventHandler(name, handler)`, which returns a function that stops
listening. The menu's events go to the resource that opened it.

| Event | Fields | When |
| --- | --- | --- |
| `opened` | `page` | The menu you opened shows, on `page`. |
| `closed` | `reason`, `interrupt` | The menu you opened closed. `reason` is `"back"` (the player closed it), `"script"` (`Close`), `"interrupt"` (with `interrupt`, which one), `"disabled"` (a resource turned the suite's UIs off) or `"stopped"`. |
| `focus` | `page`, `item`, `hash`, and `id` for a list row (`category` too for an emote) | The player moved onto a row. |
| `select` | `page`, `item`, `hash`, and `id` for a list row (`category` too for an emote); `player` on the player options page; `landing` when the Posse row opens; `alert` (`"solo"` or `"posseMember"`) on Quit to Free Roam's confirm (`item` `"quitPrompt"`); on Free Roam Missions the Details prompt's `id` is the focused mission's; the stables' Info prompt (`item` `"view"`) adds `view` and the focused row's `id`; the invites' prompts carry the focused invite's `id` | The player picked a row or a prompt. A row native-playermenu doesn't know has only `hash`. |
| `change` | `page`, `key`, `index`, `value`; `id` for the Free Roam Missions difficulty | The player turned a stepper, or the Free Roam Missions or invites tab filter (`key` `"tabs"`). `index` is from 1, `value` the text there. The stepper's key keeps the new `index`. |
| `start` | | native-playermenu started again. Your API has given it the keys you set first. |

The rows each page sends are on [The Root Page](/playermenu/menu/root),
[The Camp Pages](/playermenu/menu/camp), [Online Options & Jobs](/playermenu/menu/options),
[Quick Join, Emotes & Styles](/playermenu/menu/lists), [Players](/playermenu/menu/players),
[Posse](/playermenu/menu/posse), [Stables](/playermenu/menu/stables),
[Mission Menus](/playermenu/menu/missions) and [Invites](/playermenu/menu/invites). Selecting Set Camp Location on the camp page sends
`select` with `item` `"setLocation"`. The rows that wait for a script to move the flow on (Set
Camp Location, the posse pages' rows, Owned Horses, Dismount, Quit to Free Roam, the Log's
checklist, the posse settings' flag and persistence rows, Posse Versus' Swap Team) move on by
themselves; the event tells you they did.

Most rows send `focus` with the same `item` as `select`: a row's description or price can follow
the focused row from your `focus` handler. The pages the menu shows but doesn't fill send these
too:

| Page | `page` | `item` |
| --- | --- | --- |
| The Log (single player) | `"invites"` | `"accept"`, `"delete"`, `"profile"` (the invite prompts it shares with [Invites](/playermenu/menu/invites)) |
| The Log's checklist | `"log"` | `"checklist"` |
| A custom job | `"jobs"` | `"customJob"` |
| Legendary Bounties | `"bountyReplay"` | `"read"` (the Read prompt) |
| Horse and vehicle specialty pages | `"horses"`, `"vehicles"` | `"specialtyRace"`, `"specialtyCoop"`, `"specialtyCompetitive"`, `"specialtyFreeroam"` |
| Horse and vehicle lists | `"horses"`, `"vehicles"` | `"swapStats"` (the stats toggle), `"accessMenu"` |
| Report a player | `"playerOptions"` | `"reportCheating"`, `"reportCheatingSubmit"`, `"reportAbusiveChat"`, `"reportDisruptive"`, `"reportOffensive"`, `"reportOffensiveName"`, `"reportOffensiveHorseName"` |
| Posse member positions | `"posse"` | `"hierarchy"`, `"position"` (a member row), `"promote"`, `"demote"` (with the last focused or selected member's `id`) |
| Posse Versus' infighting | `"posse"` | `"startInfighting"`, `"swapTeam"` |
