# Introduction

`native-map` lets your resource use the game's own pause map. Give
a blip a card and the panel beside the map shows it when the player hovers the blip: a picture,
a title, a subtitle and a body, and on a playlist card a prompt the player can use from the map
and two stickers over the picture. Over a town or a region, the map can show a tag under the
cursor and a footer of your own.

![The pause map with Valentine's town card in the side panel, the town's tag under the cursor and the footer](/screenshots/map/map-card.webp)

*A town card for a blip, with the zone tag and footer.*

The map stays the game's. The player opens it from the pause menu as always, and a resource can
open it on a point with `NativeMap.Open`. Cards and zones show however the map was opened.

## Concepts

| Word | Meaning |
| --- | --- |
| **Card** | The panel beside the map for one blip. Each blip has at most one. |
| **Card type** | Which of the game's card templates it uses: `"mission"`, `"town"`, `"job"`, `"player"` or `"playlist"`. |
| **Town card** | The game's own card for one of its eleven towns. |
| **Zone** | A town, a district or a state, as the game names them: `"VALENTINE"`, `"HEARTLANDS"`, `"NEWHANOVER"`. |
| **Tag** | The text under the cursor while it is over a zone and no blip. |
| **Footer** | The line under the map's side panel that names where the cursor is. |

## What it doesn't do

- Make blips. Your resource makes its own with the game's natives, such as `BlipAddForCoords`,
  and gives native-map their handles.
- The legend, the blip filters, waypoints and points of interest: the map runs them itself.

## Where to go next

- [Installation](./installation) to get it running.
- [Quick Start](./quick-start) for a first card.
- [Cards](/map/features/cards) for every key of a card.
