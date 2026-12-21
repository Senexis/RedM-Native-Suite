# Introduction

`native-playermenu` shows the game's player menu: the side menu with Online
Options, Jobs, Stables and Camp & Properties. It is UI only. Your resource sets what each page
shows and answers what the player picks; the menu runs no camp, matchmaking or option itself.

![The player menu's root page with Players, Posse and Camp & Properties enabled and the unbuilt rows grayed](/screenshots/playermenu/root.webp)

## What it shows

| Page | Id | What it has |
| --- | --- | --- |
| The root page and its frame | `main` | The header and footer, and which root rows are enabled. See [The Root Page](/playermenu/menu/root). |
| Camp, Camp Stats | `camp` | Set Camp Location, the flag stepper and the camp's stats. See [The Camp Pages](/playermenu/menu/camp). |
| Camp size | `campSize` | Small and large camp, the description and the daily fee. |
| Camp location | `campLocation` | The district list, its picture and the price. |
| Stables | `stables` | The horses and vehicles rows. See [The Root Page](/playermenu/menu/root#stables). |
| Online Options | `options` | Respawn, the voice, session and passive steppers, hostility, Change Appearance and the details panel. See [Online Options & Jobs](/playermenu/menu/options). |
| Jobs | `jobs` | Each playlist row, the details picture and the Social Club prompt. |
| Quick Join | `matchmaking` | The matchmaking lines. Opening it lands on the root page. See [Quick Join, Emotes & Styles](/playermenu/menu/lists). |
| Emotes | `emotes` | Each emote type's emotes, equipped and favorite, and the details panel. |
| Walking Style | `walkStyles` | The walk styles. |
| Gun Spinning | `gunSpinning` | The tricks and the Preview prompt. |
| Players | `players` | The players list, its header and prompts. See [Players](/playermenu/menu/players). |
| Player options | `playerOptions` | Each option row, the voice chat channel and the Mute prompt. |
| Posse list | `posses` | The posses nearby and where the Posse row lands. See [Posse](/playermenu/menu/posse). |
| Posse options | `posse` | A posse's rows, its details, its members and Posse Versus. |
| Posse settings | `posseSettings` | The name, type and the privacy, outfit and friendly fire steppers. |
| Form a Posse | `posseCreate` | The steppers, camp, name and the fee. |
| Horses, vehicles | `horses`, `vehicles` | The stable lists, their access steppers and the stats block. See [Stables](/playermenu/menu/stables). |
| Moonshine shacks | `moonshine` | The shack locations, picture and price. See [Mission Menus](/playermenu/menu/missions). |
| Telegram playlists | `telegrams` | The playlists and the focused one's description. See [Mission Menus](/playermenu/menu/missions#telegram-playlists). |
| Telegram missions | `cloudDrop` | The missions and the details page. |
| Animal sightings | `animalSightings` | The sightings and the map picture. |
| Legendary bounties | `bountyReplay` | The bounties to replay, the stars and description. |
| Free Roam Missions | `gfhMissions` | The missions by tab, the difficulty and the Capitale cost. |
| Post office | `postOffice` | The mail as cards with an accept prompt. See [Mission Menus](/playermenu/menu/missions#post-office). |
| Invites | `invites` | The invites by tab, with a details card and accept, decline and profile prompts. See [Invites](/playermenu/menu/invites). |
| Single player Log | `log` | The tab it opens on; its Invites tab shows the invites. See [Invites](/playermenu/menu/invites#the-single-player-log). |
| Minigame menus | `minigame` | The minigame's menu, its landing pages and their prompts. |

## How it works

Each page is a handle, `NativePlayerMenu.GetPage(id)`, with a key per property. Keys you set stay
while the menu is closed, and show when it opens. `NativePlayerMenu.Open()` opens the menu on the
root page. `Open({ page = id })` opens it elsewhere:

| `page` | Opens on |
| --- | --- |
| `"main"` (default) | The root page. |
| `"campSize"` | The camp size page. |
| `"matchmaking"` | Quick Join's entry; the game's flow lands it on the root page. |
| `"emotes"` | The emote types. |
| `"moonshine"`, `"telegrams"`, `"cloudDrop"`, `"animalSightings"`, `"bountyReplay"`, `"gfhMissions"`, `"postOffice"` | A mission menu. |
| `"invites"` | The invites. |
| `"log"` | The single player Log. |
| `"minigame"`, `"minigameLanding"`, `"minigameJoin"` | A minigame menu. |

Any other `page` makes `Open` return `false, "page"`. The player moves between pages; what they
focus, select and turn comes to your resource as [events](/playermenu/reference/events).
