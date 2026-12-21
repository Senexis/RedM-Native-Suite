# Installation

`native-stats` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-stats` in your resources folder and start them, in that order,
before anything that adds to the stats screen:

```
ensure native-lib
ensure native-stats
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-stats` lines.

With nothing else, `NativeStats.Open()` shows the screen with the game's own values.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-stats"
client_script "@native-stats/client/api.lua"
-- To open the screen from the server
server_script "@native-stats/server/api.lua"
```

It defines `NativeStats` in your scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-stats`, which adds live values to the screen as soon as it
starts: the session time and temperature on the General card (the card's temperature icon lights
when it is cold or hot), a Conditions group on the General page, and session stats on General
Stats. The Health, Stamina and Dead Eye pages get a level line, session rows and, while the
character's own level is below 2, an example level with its icon; without a horse of your own,
the horse page shows an example horse, Boadicea, with its rings, bars and levels.

```
ensure native-lib
ensure native-stats
ensure example-stats
```

| Command | What it does |
| --- | --- |
| `/stats_example` | Lists the demos in the F8 console. |
| `/stats_example open` | Opens the stats screen on its first screen. |
| `/stats_example general` | Opens the General page alone. `health`, `stamina`, `deadeye` and `horse` open theirs. |
| `/stats_example off` | Removes the example's builders. |
| `/stats_example on` | Adds them again. |
| `/stats_example photo` | Turns the pause menu's photo mode item on (`photoMode`, `photoModeVisible`), or gives it back to the game. |
| `/stats_example stars` | Turns the pause menu's new-content stars on (`hubStar`, `progressStar`), or off. |
| `/stats_example completion` | Sets a Total Completion page from the session's goals and opens the story progress pages. |
| `/stats_example benchmark` | Shows or hides the benchmark overlay's frame rate. |
| `/stats_example endscreen` | Shows the benchmark overlay's end screen. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

How often an open page is written again, and whether the pause menu's Player tile is filled too,
are set in `native-stats/config.lua`. See [Configuration](/stats/reference/configuration).
