# The Root Page

`NativePlayerMenu.GetPage("main")` holds the menu's frame (its header and footer), the root page's
rows and Camp & Properties' rows. A row's `...Enabled` key grays it when `false`; the player can't
open it. The rows of pages native-playermenu doesn't build yet start disabled.

## The frame

| Key | Default | What it shows |
| --- | --- | --- |
| `header` | `""` | The menu's title at the top, on the root page and the screens without a header of their own. |
| `headers` | `{}` | Each page's or screen's own title, `{ [page or screen] = text or false }`: replaces the game's title there; `false` shows `header` there. |
| `footer` | `""` | The tooltip line at the bottom. |
| `footerColor` | `"COLOR_WHITE"` | The tooltip's color, a color name such as `"COLOR_RED"`. |
| `rank` | `nil` | The local player's rank in the root page's sub header, in the rank shield after the name; `nil` hides both. |
| `status` | `"normal"` | The status icon before the local player's name: `"normal"`, `"speaker"` (talking), `"speakerOff"` (muted) or `"leader"` (posse leader). |

The line under the header names the page open; the game fills it.

The root page's sub header shows the local player's name, written each time
the root page shows (on opening and when a screen goes back to it), in the posse ally color with
the voice status icon. The rank badge stays hidden: the menu has no rank to show.

The menu titles each screen with its own header while it shows, and goes back to `header` on the
root page. It follows the screen from the app's current activity
(`_GET_UIAPP_CURRENT_ACTIVITY_BY_HASH`), which names the screen shown. A game header is written as
a label var string, written again once the label's text loads.

A page's entry in `headers` titles every screen of that page; a screen's entry (its activity name
below) titles only that screen and comes first. The `main` entry titles Camp & Properties' screens,
never the root page.

| Page | Screen (activity) | Header |
| --- | --- | --- |
| root page | `pm_mp` | `header` |
| `main` | `pm_camp_and_properties`, `pm_moonshine_property` | CAMP & PROPERTIES (`CAMP_AND_PROPERTIES_HEADER`) |
| `main` | `pm_property_players_invite` | INVITE (`PROPERTY_INVITE_HEADER`) |
| `camp` | `pm_camp`, `pm_camp_stats` | CAMP (`CAMP_HEADER`) |
| `campSize` | `pm_camp_size` | CAMP LOCATION (`CAMP_LOCATION_HEADER`) |
| `campLocation` | `pm_camp_location` | CAMP LOCATION (`CAMP_LOCATION_HEADER`) |
| `stables` | `pm_stables` | STABLES (`STABLES_HEADER`) |
| `horses` | `pm_stable_horses` | STABLES (`STABLES_HEADER`) |
| `horses` | `pm_horses` | OWNED HORSES (`OWNED_HORSES_HEADER`) |
| `horses` | `pm_horse_defaults` | SPECIALTY (`HORSE_SPECIALTY_HEADER`) |
| `horses` | `pm_horse_defaults_freeroam_selection` | FREE ROAM HORSE (`HORSE_SPECIALTY_FREEROAM_SELECTION_HEADER`) |
| `horses` | `pm_horse_defaults_race_selection` | RACE HORSE (`HORSE_SPECIALTY_RACE_SELECTION_HEADER`) |
| `horses` | `pm_horse_defaults_coop_selection` | STORY MISSION HORSE (`HORSE_SPECIALTY_COOP_SELECTION_HEADER`) |
| `horses` | `pm_horse_defaults_competitive_selection` | COMPETITIVE HORSE (`HORSE_SPECIALTY_COMPETITIVE_SELECTION_HEADER`) |
| `vehicles` | `pm_stable_vehicles` | STABLES (`STABLES_HEADER`) |
| `vehicles` | `pm_vehicles` | OWNED VEHICLES (`OWNED_VEHICLES_HEADER`) |
| `options` | `pm_options` | ONLINE OPTIONS (`ONLINE_OPTIONS_HEADER`) |
| `emotes` | `pm_emotes`, `pm_emotes_specific_type` | EMOTES (`EMOTES_HEADER`) |
| `walkStyles` | `pm_player_walk_styles` | WALKING STYLE (`PLAYER_WALK_STYLES_HEADER`) |
| `gunSpinning` | `pm_player_gun_spinning` | GUN SPINNING (`PLAYER_GUN_SPINNING_HEADER`) |
| `jobs` | `pm_jobs` | QUICK JOIN (`MATCHMAKING_HEADER`) |
| `players` | `pm_players` | PLAYERS (`PLAYERS_HEADER`) |
| `players` | `pm_invite_players` | INVITE (`POSSE_INVITE_HEADER`) |
| `playerOptions` | `pm_player_options` | PLAYER OPTIONS (`PLAYERS_OPTIONS_HEADER`) |
| `playerOptions` | `pm_player_report`, `pm_player_report_offensive`, `pm_player_report_cheating` | REPORT PLAYER (`PLAYER_REPORT_HEADER`) |
| `posses` | `pm_posse_list`, `pm_posse_list_empty` | POSSE (`POSSE_HEADER`) |
| `posse` | `pm_posse_options`, `pm_view_current_posse`, `pm_posse_versus` | POSSE (`POSSE_HEADER`) |
| `posse` | `pm_posse_versus_infighting` | TEAM INFIGHTING (`POSSE_VERSUS_INFIGHTING_HEADER`) |
| `posse` | `pm_posse_players_invite` | INVITE (`POSSE_INVITE_HEADER`) |
| `posseSettings` | `pm_posse_settings` | POSSE (`POSSE_HEADER`) |
| `posseCreate` | `pm_posse_create` | POSSE (`POSSE_HEADER`) |
| `moonshine` | `pm_moonshine_properties` | SHACK LOCATION (`MOONSHINE_LOCATIONS_HEADER`) |
| `cloudDrop` | `cloud_drop_mission_info` | Missions (`CLOUD_DROP_SUBH`) |
| `telegrams` | `cloud_drop_mission_playlists` | Telegrams (`TELEGRAMS_HEADER`) |
| `bountyReplay` | `legendary_bounty_replay` | BOUNTY BOARD (`BOUNTY_REPLAY_HEADER`) |
| `gfhMissions` | `gfh_missions` | Free Roam Missions (`GFH_MISSIONS`) |
| `minigame` | `pm_minigame_options`, `pm_minigame_details`, `pm_minigame_landing`, `pm_minigame_jip_landing` | POKER (`MINIGAME_POKER_HEADER`) |
| `minigame` | `pm_minigame_players` | PLAYERS (`PLAYERS_HEADER`) |
| `postOffice` | `pm_post_office` | DELIVERIES (`POST_OFFICE_HEADER`) |
| `invites` | `pm_mp_invites` | INVITES (`INVITES_HEADER`) |
| `log` | `pm_log` | LOG (`LOG_HEADER`) |

![The Owned Horses page under the game's own OWNED HORSES header, over the list and the stats block](/screenshots/playermenu/stables-header.webp)

The minigame menus are titled POKER whatever the minigame; set `headers.minigame` for
another one. A screen not in the table keeps the header shown before it: an
invite's details, a Free Roam mission's details, the posse members' ranks, the vehicle specialty
pages and Legendary Animal Sightings, which shows
`header`.

```lua
NativePlayerMenu.GetPage("main"):Update({
    header = "Player Menu",
    headers = { invites = "Your Invites", postOffice = false, pm_horses = "My Horses" },
})
```

## The rows

| Key | Default | Row |
| --- | --- | --- |
| `playersEnabled` | `false` | Players (see [Players](/playermenu/menu/players)) |
| `invitesEnabled` | `false` | Invites; see [Invites](/playermenu/menu/invites) |
| `invitesBadge` | `false` | The invites row's count badge: the number of invites |
| `invitePlayersEnabled` | `false` | Invite Players (on the players pages) |
| `telegramsEnabled` | `false` | Telegrams; see [Mission Menus](/playermenu/menu/missions#telegram-playlists) |
| `pinnedEnabled` | `false` | Pinned |
| `logEnabled` | `false` | Log |
| `dailyChallengesEnabled` | `false` | Daily Challenges |
| `dailyChallengesFocused` | `false` | Daily Challenges' streak panel |
| `posseEnabled` | `true` | Posse (see [Posse](/playermenu/menu/posse)) |
| `campAndPropertiesEnabled` | `true` | Camp & Properties |
| `campAndPropertiesVisible` | `true` | Camp & Properties, shown at all |
| `stablesEnabled` | `true` | Stables |
| `jobsEnabled` | `true` | Jobs (Quick Join) |
| `jobsText` | the game's **Quick Join**, or **Quick Join [Matchmaking]** while `matchmaking`'s `active` | The jobs row's text |
| `jobsPromptVisible` | `true` | The jobs row's Select prompt |
| `optionsVisible` | `true` | Online Options, shown at all |
| `optionsEnabled` | `true` | Online Options |
| `quitVisible` | `false` | Quit to Free Roam |
| `quitAlert` | `"solo"` | Quit to Free Roam's confirm alert: `"solo"` or `"posseMember"` (below) |
| `cancelMatchmakingVisible` | `matchmaking`'s `active` | Exit Matchmaking |

Each row sends `focus` as the player moves onto it and `select` when picked, with `page` `"main"`
and `item` `"players"`, `"invites"`, `"telegrams"`, `"pinned"`, `"log"`, `"dailyChallenges"`,
`"posse"`, `"campAndProperties"`, `"stables"`, `"jobs"`, `"options"` or `"quitRow"`; Exit
Matchmaking sends `"cancelMatchmaking"`. Quit to Free Roam asks the player to confirm (`select`
with `item` `"quitPrompt"` and the `alert` it asked with), then sends `item` `"quit"`.

The plain alert asks "Are you sure you want to quit to Free Roam?" and the posse alert adds "You
will be leaving your current Posse behind.". native-playermenu doesn't know about posses, so
`quitAlert` picks it: `"posseMember"` for the posse alert, `"solo"` (the default) for the plain one.

## Camp & Properties

The Camp row sends `page` `"camp"`, `item` `"open"`; the Moonshine Shack row `page`
`"moonshine"`, `item` `"open"`, and the shack's rows `"propertyLocation"` and `"propertyInvite"`.

| Key | Default | Row |
| --- | --- | --- |
| `campEnabled` | `true` | Camp |
| `moonshineEnabled` | `false` | Moonshine Shack |
| `moonshineInviteEnabled` | `false` | The shack's Invite row |
| `moonshineLocationEnabled` | `false` | The shack's Location row |

## Stables

`NativePlayerMenu.GetPage("stables")`: the page the Stables row opens.

| Key | Default | Row |
| --- | --- | --- |
| `horsesEnabled` | `true` | Horses |
| `horsesVisible` | `true` | Horses, shown at all |
| `vehiclesEnabled` | `true` | Vehicles |
| `vehiclesVisible` | `true` | Vehicles, shown at all |

Its rows send `page` `"stables"`, `item` `"horses"` or `"vehicles"`. The horse and vehicle pages
behind them are on [Stables](/playermenu/menu/stables).
