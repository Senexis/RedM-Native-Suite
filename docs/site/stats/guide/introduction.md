# Introduction

`native-stats` shows the game's own player stats screen. The pause menu's own Player tile shows
the same pages as soon as the resource runs (`Config.fillPauseMenu`). It has three levels:

1. **The first screen**: two large tiles, the player (with their name) and their horse.
2. **The player's page**: one card each for General, Health, Stamina, Dead Eye and General
   Stats. A card shows a picture, up to eight short lines (such as "Core % Remaining 75%") and
   condition icons (weight, temperature, toxicity, wellbeing).
3. **A detail page**: picking a card (or the horse's tile) shows its rows on the left, grouped
   under headings, and an info box on the right for the row the player is on: a title, a
   description, a picture, the core rings, and lines with values, icons or bars.

The game fills every page from its own values: the cores, the
attribute levels and points, and the horse's rings, levels, speed and acceleration. Resources add
to any page with [builders](/stats/screen/builders): a function that gets the page as a table and
changes it, such as adding a row with the player's job level or a card line with their bounty.

## What it is not

- It doesn't keep stats. A builder reads values from wherever your resource keeps them.
- It has no values for General Stats: it starts empty and shows no card until a builder gives it
  rows.
- The screen's layout is the game's: five cards, six pages, and the rows and lines each holds.

## Where to go next

- [Installation](./installation)
- [Quick Start](./quick-start)
- [Pages](/stats/screen/pages): what each page holds and the keys of a page table.
