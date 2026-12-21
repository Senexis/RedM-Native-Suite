# Specs

The design spec of each resource: what it shows, its API, the game's side and the decisions behind
it. Integrator documentation is the docs site (`docs/site/`); these pages are for building the
resources. Every suite resource is built on [native-lib](lib.md) and follows the
[UI-only rule](../notes/ui-only.md). `native-translate` has no spec of its own: its
[docs site section](../site/translate/) is the reference.

| Spec | Covers | In game |
| --- | --- | --- |
| [abilities.md](abilities.md) | `native-abilities`: the ability cards, loadout and upgrades | Tested; newer parts pending |
| [api.md](api.md) | `native-shop`'s API: menus, items, rows, prompts, events, server calls | Tested |
| [bounties.md](bounties.md) | `native-bounties`: the bounty board and its posters | Tested |
| [business.md](business.md) | `native-business`: business HUDs and the trader's menu | Tested |
| [camera.md](camera.md) | `native-camera`: the camera roll and photo mode lines | Test pending |
| [catalog.md](catalog.md) | `native-catalog`: the catalog book | Tested |
| [crafting.md](crafting.md) | `native-crafting`: the crafting menu | Tested |
| [death.md](death.md) | `native-death`: the MP death screen and respawn prompts | Test pending |
| [documents.md](documents.md) | `native-documents`: the journal's picture spreads and newspaper editions | Test pending |
| [emotes.md](emotes.md) | `native-emotes`: the emote wheel | EM1 passed (opening on PC); the rest pending, needs a real mouse for the pointer steps |
| [fasttravel.md](fasttravel.md) | `native-fasttravel`: the fast travel menu | Tested |
| [feed.md](feed.md) | `NativeLib.Feed`: every feed native and its structs | Test pending |
| [fishing.md](fishing.md) | `native-fishing`: the fish info card | Tested; the game's own card pending |
| [honor.md](honor.md) | `native-honor`: the honor bar | Tested; newer parts pending |
| [hud.md](hud.md) | `native-hud`: the MP match HUD and match screens | Tested; newer parts pending |
| [hub.md](hub.md) | `native-hub`: the online hub page's rewards and coupons tiles, and the coupons page | Test pending |
| [huntmap.md](huntmap.md) | `native-huntmap`: the legendary animal map | Tested; the close mode and the game's own map pending |
| [inspect.md](inspect.md) | `native-inspect`: the weapon inspect card | Tested; the game's own card pending |
| [leaderboard.md](leaderboard.md) | `native-leaderboard`: standings, results and the mini leaderboard | Tested |
| [ledger.md](ledger.md) | `native-ledger`: the camp ledger book | Tested; round 5 pending |
| [lib.md](lib.md) | `native-lib`: the contract every suite resource builds against | Tested; newer parts pending |
| [lobby.md](lobby.md) | `native-lobby`: the pre-match lobbies menu | Tested |
| [location.md](location.md) | `native-location`: the location bar | Tested |
| [locker.md](locker.md) | `native-locker`: the weapon locker | Tested |
| [map.md](map.md) | `native-map`: pause map cards, tags and footer | Tested |
| [minigames.md](minigames.md) | `native-minigames`: the table game HUD | Tested; round 4 pending |
| [missioninfo.md](missioninfo.md) | `native-missioninfo`: the mission info screen | Tested |
| [objectives.md](objectives.md) | `native-objectives`: the objective line and step dots | Tested |
| [player-menu.md](player-menu.md) | `native-playermenu`: the MP player menu (root, camp, stables, options, jobs) | Test pending |
| [playstyle.md](playstyle.md) | `native-playstyle`: the passive icon | Tested |
| [progress.md](progress.md) | `native-progress` (not built): the progress pages | Research |
| [quickselect.md](quickselect.md) | `native-quickselect`: the weapon, item, horse and fishing wheels | Tested |
| [rank.md](rank.md) | `native-rank`: the rank bar | Tested; newer parts pending |
| [rewards.md](rewards.md) | `native-rewards`: the season rewards page | Tested |
| [roles.md](roles.md) | `native-roles`: role progression screens | Tested |
| [satchel.md](satchel.md) | `native-satchel`: the satchel | Tested |
| [shelf.md](shelf.md) | `native-shelf`: the store shelves' prompts and the examine card | Tested |
| [stats.md](stats.md) | `native-stats`: the player stats screen | Tested |
| [tithing.md](tithing.md) | `native-tithing`: the tithing panel | Tested |
| [wanted.md](wanted.md) | `native-wanted`: the wanted display | Tested; round 4 pending |

A spec's Status line links its open test sets; finished runs are logged in
[in-game-results.md](../notes/in-game-results.md).
