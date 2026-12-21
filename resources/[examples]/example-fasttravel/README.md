# Fast Travel Example

A tour of Native Fast Travel, written only against the public API: every train station as a destination with the game's own names and descriptions, a fare by distance, the game's regions, the player's cash, a bounty line, a refused route, a move the resource makes itself, and a console line for every menu event.

## Setup

```
ensure native-lib
ensure native-fasttravel
ensure example-fasttravel
```

## Commands

| Command | What it does |
| --- | --- |
| `/fasttravel_example` | Opens the fast travel menu with every station. |
| `/fasttravel_example cash <dollars>` | Sets the cash the menu says you have ($15.00 at the start); stations that cost more can't be picked. |
| `/fasttravel_example bounty` | Shows a bounty line under the description, or hides it. |
| `/fasttravel_example refuse` | Refuses Saint Denis, with the reason in the footer, or allows it again. |
| `/fasttravel_example manual` | Has the example move you itself, after a stand-in for the server took the fare, or the menu again. |
| `/fasttravel_example events` | Prints every menu event in the F8 console, or stops. |

## What to try

- Open the menu, move through the stations: each one's description and "Travel to ..." show under the list, and its fare on the right.
- Use left and right to go through the regions: All, Ambarino, Lemoyne, West Elizabeth, New Hanover and New Austin.
- Pick a station: the screen fades, you arrive there, and a notice says what the trip cost.
- Pick one on a horse or a wagon: you arrive on the road closest to the station, still riding, facing along it, with the wagon's horses still in its harness.
- The station you are at can't be picked, and says so in the footer.
