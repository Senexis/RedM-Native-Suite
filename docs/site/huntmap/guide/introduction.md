# Introduction

`native-huntmap` shows the game's hand-drawn hunt map: a folded paper map. The player unfolds it
in both hands, filling the screen, and the map shows a pencil sketch of an animal in each area
that is marked on it. Each of its 28 areas is a handle with
a setter for whether it's marked and which drawing it shows.

![The hunt map unfolded in both hands, with a pencil sketch of an animal in each of its areas](/screenshots/huntmap/map.webp)

*Every zone marked, as `/huntmap all` leaves it.*

`native-huntmap` decides nothing: it doesn't know about animals, treasure or unlocks. Your
resource picks which areas are marked and when the map comes out. `example-huntmap` does that for
a treasure hunt, and for legendary animals, written for a server
to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Map** | The folded paper map in the player's hands. One shows at a time. Put Away (F) puts it away. |
| **Zone** | One of the map's 28 areas, each at a fixed spot of the drawing. See [The Marked Areas](/huntmap/display/zones). |
| **Marked** | A zone that shows on the map. The others don't show at all. |
| **Animal** | The drawing a zone shows. The map has 14 animal drawings, each in two zones. |
| **Hunts** | Which zones the example marks for a treasure hunt or an unlocked animal. See [The Example's Hunts](/huntmap/display/hunts). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to mark an area and open the map.
- [The Marked Areas](/huntmap/display/zones) for every zone and key.
