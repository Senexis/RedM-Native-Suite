# World States Example

A menu of every world state the game's online script sets up: map pieces, interiors, doors, navmeshes, blockers and more. Each is a row to turn on or off, or a list of options where the game's flags rule each other out. Rows are listed by town or district, by kind or by the scripts that change them, and a search finds any of them. Option teleports to a row's changes and Info shows its details. The Map Pieces menu lists every map piece, door and interior set one row at a time. Changes go through the server's callbacks (with the ace permission, a rate limit and the audit log), which save them and send them to every player. Switching the world mode and Reset All ask first, starting on No. A row that opens a list (a place, a group, Story Start or Endless Summer) shows a number badge counting its world states changed from the defaults in use, which Reset All or a Switch puts back.

The menus' texts are in `locales/en.lua`, English only; add a file per language to translate them. The world state names, map piece notes and the inspector's readouts are data and stay English.

## Setup

```
ensure native-shop
ensure example-world-states
add_ace group.admin worldstates allow
```

`/world_states` opens it; changing a row needs the `worldstates` ace permission. The command, the permission, the rate limit and the other settings are in `config.lua`.

## Attribution

- [femga's RDR3 Discoveries](https://github.com/femga/rdr3_discoveries/), for the map piece names and the map piece and door positions
- [kibook's RedM IPLs](https://github.com/kibook/redm-ipls), for checking the search for missing map pieces
