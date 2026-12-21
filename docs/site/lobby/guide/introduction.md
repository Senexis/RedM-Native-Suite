# Introduction

`native-lobby` shows the game's lobbies menu, the pre-match lobby: the main page with the teams and position steppers, the players page with
a tab per team, the player options, the game details and options, the outfits, the side pages
(stable, starting inventory, weapon loadout, purchases, nominate, invites and invite players),
the **Ready Up**, **Join Team** and **Show Stable** prompts, the start and team lock timers, and the leave alert.

![The lobby's main page: Shootout, Team Shootout, the rows from Team to Nominate, the game details picture and the footer, with the timers, team count and prompts at the right](/screenshots/lobby/main.webp)

`native-lobby` decides nothing. It doesn't matchmake, keep teams, start a match or move anyone:
your resource gives the lobby its teams and players, and hears what the player does in it as
events. `example-lobby` plays a team shootout lobby that way, written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Lobby** | The menu itself, with its own keys: the title, the subtitle, the footer, the details and the right-hand counters. See [The Main Page](/lobby/menu/main). |
| **Row** | One of the main page's 15 rows, such as **Players**, **Game Options** or **Quit to Free Roam**. Each is a handle; most are hidden until you show them. |
| **Stepper** | A row that steps through values with the arrows: the teams and preferred position rows, and each game option. |
| **Prompt** | **Ready Up**, **Join Team** and **Show Stable** at the bottom of the pages. |
| **Timer** | The game start timer and the teams lock timer at the right. |
| **Team**, **Player**, **Outfit** | The lists your resource gives, each item with an id. See [Teams & Players](/lobby/menu/players). |
| **Option** | One of the seven game options, such as **Target Score** or **Weather**. See [Options & Outfits](/lobby/menu/options). |
| **Action** | One of the player options (Invite, Kick, Add Friend, Remove Friend, Profile, Report, Mute) for the player picked on the players page. |
| **Page** | A side page with tabs: the stable, purchases, nominate, invites and invite players pages. Its `tabs` and `tab` are yours. |
| **Slot** | One of the weapon loadout page's six slots, such as **Longarm Back**. See [Loadout & Purchases](/lobby/menu/loadout). |
| **Horse**, **Item**, **Weapon**, **Purchase**, **Mission**, **Invite**, **Invitee** | The side pages' rows, lists your resource gives like the players. See [Stable & Inventory](/lobby/menu/stable), [Loadout & Purchases](/lobby/menu/loadout) and [Missions & Invites](/lobby/menu/missions). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to open a lobby.
- [Events](/lobby/reference/events) for what the lobby tells your resource.
