# Map Example

A tour of Native Map, written only against the public API: five named blips around the player, each with a card of another kind, the game's own card for Valentine, a race the player joins from the map, tags over Valentine and Big Valley, and a footer over the Heartlands.

## Setup

```
ensure native-lib
ensure native-map
ensure example-map
```

## Commands

| Command | What it does |
| --- | --- |
| `/map_example` | Puts the blips around you and opens the map on them. |
| `/map_example valentine` | The same, with the map opened on Valentine. |
| `/map_example clear` | Takes the blips, cards and tags away. |

## What to try

- Press Space for the map's index: it lists each blip by its name, and hovering a blip shows its name.
- Move the cursor onto each blip and select it: its card opens beside the map.
- The Lost Mine counts how often its card opened.
- On the Horse Race card, use the prompt: the map closes and you join the race; the card then says you joined.
- Move the cursor over Valentine or Big Valley for their tags, and over the Heartlands for the footer.
