# Installation

`native-leaderboard` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-leaderboard` in your resources folder and start them, in that
order, before anything that makes a board:

```
ensure native-lib
ensure native-leaderboard
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-leaderboard` lines.

Nothing shows until a resource calls `NativeLeaderboard.Create`.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-leaderboard"
client_script "@native-leaderboard/client/api.lua"
```

It defines `NativeLeaderboard` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-leaderboard`, a tour of every feature:

```
ensure native-lib
ensure native-leaderboard
ensure example-leaderboard
```

| Command | What it does |
| --- | --- |
| `/leaderboard_example` | Lists the demos in the F8 console. |
| `/leaderboard_example showdown` | Free-for-all standings of eight players, for ten seconds. |
| `/leaderboard_example teams` | Two teams with their totals, for ten seconds. |
| `/leaderboard_example live` | A minute-long match: the mini leaderboard follows the scores, and holding the leaderboard key shows the standings. |
| `/leaderboard_example results` | The results screen: winner, MVP, rewards, the vote and prompts. |
| `/leaderboard_example off` | Removes the board. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The hold key, the controls that close and block the screens and move the cursor, the sounds and
the interrupts are set in `native-leaderboard/config.lua`. See [Configuration](/leaderboard/reference/configuration).
