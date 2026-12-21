# Stats Example

A tour of Native Stats, written only against the public API. When it starts it adds builders that put live values on the stats screen: the General card gets the session time and the temperature, with the card's temperature icon lit when it is cold or hot; the General page gets a Conditions group with a Temperature row; and General Stats gets session stats (time, distance traveled, jumps and deaths) counted since the example started. The Health, Stamina and Dead Eye cards get a level line and their pages session rows; while the character's own level is below 2 (no level icon), the Progression row shows an example level with its icon and points. Without a horse of your own, the horse's tile and page show an example horse, Boadicea, with its health and stamina rings, bonding, speed and acceleration bars and levels.

## Setup

```
ensure native-lib
ensure native-stats
ensure example-stats
```

## Commands

| Command | What it does |
| --- | --- |
| `/stats_example` | Lists the demos in the F8 console. |
| `/stats_example open` | Opens the stats screen on its first screen: the player's and the horse's tiles. |
| `/stats_example general` | Opens the General page alone, as the game's hostility toast does. Backing out closes the screen. |
| `/stats_example health` | Opens the Health page alone. `stamina`, `deadeye` and `horse` open theirs. |
| `/stats_example off` | Removes the example's builders, so the pages show only the game's values. |
| `/stats_example on` | Adds the builders again. |
| `/stats_example photo` | Turns the pause menu's photo mode item on (`photoMode`, `photoModeVisible`), or gives it back to the game. |
| `/stats_example stars` | Turns the pause menu's new-content stars next to Benefits and Progress on (`hubStar`, `progressStar`), or off. |
| `/stats_example completion` | Sets a Total Completion page from the session's goals (a percentage, the player picture, a checklist of four goals with opening the page ticked, rows) and opens the story progress pages; its Total Completion tile shows the page. |
| `/stats_example benchmark` | Shows or hides the benchmark overlay with the live frame rate. |
| `/stats_example endscreen` | Shows the benchmark overlay's end screen. |
