# Introduction

`native-missioninfo` shows the game's mission info screen: a menu at the
left of the screen with the mission's name,
its type, its map card, what it is about and how many players it takes. The same screen holds a
panel at the right for a lobby: the player's wallet and ammo, a start timer, a lock timer, the
posse's count. The screen is one handle with a setter for each property it shows. It takes no
controls: the player keeps walking, looking around and using the weapon wheel while it shows.

`native-missioninfo` decides nothing: it starts no mission and keeps no lobby. Your resource picks
what the screen says, when it shows and what its prompts do. `example-missioninfo` shows a
briefing that way, written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Screen** | The mission info screen, the one handle `NativeMissionInfo.GetScreen()` returns. One resource opens it at a time. |
| **Menu** | The part at the left: title, subtitle, picture, description, player count, footer and the two prompts. See [The Mission Menu](/missioninfo/screen/menu). |
| **Lobby panel** | The part at the right, hidden by default: wallet, ammo, the two timers, the posse's count and the queue. See [The Lobby Panel](/missioninfo/screen/lobby). |
| **Prompts** | **Ready Up** and the profile prompt. The game launches this screen without input, so the core draws them as ordinary prompts at the bottom right. See [The Mission Menu](/missioninfo/screen/menu#the-prompts). |
| **Briefing** | What the screen says and when it shows: the example's. See [The Example's Briefing](/missioninfo/screen/briefing). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show a mission.
- [The Example's Briefing](/missioninfo/screen/briefing) for a lobby with a countdown.
