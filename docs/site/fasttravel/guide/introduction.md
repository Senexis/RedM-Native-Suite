# Introduction

`native-fasttravel` opens the game's own fast travel menu. It has the header "Fast Travel", a region filter the
player moves through with left and right, the destinations with their fares, the focused destination's description, a red
bounty line and a footer ("Travel to Valentine.").

![The Fast Travel menu with the All region filter, fifteen destinations with their fares, Annesburg focused with its description, and the footer Travel to Annesburg](/screenshots/fasttravel/menu.webp)

Your resource gives the destinations and decides the rules:

- **Destinations** with a label, a description, a fare, a region and a position. Any can be
  turned off with a reason, such as "You can't afford this route".
- **Regions**: the game's own (All, Ambarino, Lemoyne, West Elizabeth, New Hanover, New Austin),
  your own, or none.
- **Events** for the menu opening and closing, each destination the player focuses, the region,
  and the pick (which your resource can refuse first).

This resource only shows the menu and tells your resource what the player did; charging the fare
and moving the player are your resource's.

## Concepts

| Word | Meaning |
| --- | --- |
| **Destination** | One row of the menu: where the player can go. |
| **Region** | An entry of the filter above the list. "All" shows every destination. |
| **Owner** | The resource that opened the menu. One menu is open at a time, and only its owner can change or close it. |
| **Trip** | The move your resource makes after a pick, such as `example-fasttravel`'s behind a screen fade. |

## Where to go next

- [Installation](./installation) to get it running.
- [Quick Start](./quick-start) for a first menu.
- [Destinations](/fasttravel/menu/destinations) for every key a destination takes.
