# Tithing Example

A tour of every Native Tithing feature, written only against the public API: the game's tithing panel with a camp's funds, the player's cash and the camp's supply levels, plus a tithing box spot that shows the panel only nearby, as the game does in its camps.

## Setup

```
ensure native-lib
ensure native-tithing
ensure example-tithing
```

## Commands

| Command | What it does |
| --- | --- |
| `/tithing` | Shows the panel: "Camp Supplies" with the three supply icons, $1,680.00 in camp funds and $50.27 in cash. |
| `/tithing donate <dollars>` | Moves cash into the camp's funds, such as `/tithing donate 5.25`, and says so in the F8 console. |
| `/tithing supplies <health> <ammo> <food>` | Sets the supply levels, 0 to 100: up to 30 is red, up to 75 white and above it yellow. `-` hides that icon. |
| `/tithing text <words>` | Sets the top line's text; `/tithing text` alone clears it. |
| `/tithing sign <sign>` | Shows the sign before both amounts instead of `$`, such as `/tithing sign -`; `/tithing sign` alone gives the `$` back. |
| `/tithing box` | Marks where you stand as a tithing box: the panel shows within 3 meters and hides farther away. Again to remove it. |
| `/tithing off` | Hides the panel. |
