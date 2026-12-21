# Installation

`native-rank` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases) of
the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-rank` in your resources folder and start them, in that order, before
anything that sets a rank:

```
ensure native-lib
ensure native-rank
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-rank` lines.

The bar shows in the weapon wheel as soon as `native-rank` starts, with rank 1 and the player's
name, until a resource sets a rank.

## Using it from your resource

Load the API in your resource's manifest, on the side you set the rank from:

```lua
dependency "native-rank"
client_script "@native-rank/client/api.lua" -- defines NativeRank in your client scripts
server_script "@native-rank/server/api.lua" -- defines NativeRank in your server scripts
```

See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-rank`, a tour of every feature. Hold the weapon wheel open to
see the bar after each command:

```
ensure native-lib
ensure native-rank
ensure example-rank
```

| Command | What it does |
| --- | --- |
| `/rankdemo` | Lists the demos in the F8 console. |
| `/rankdemo show` | Rank 12, 3,000 of the rank's 12,000 XP. |
| `/rankdemo gain` | XP comes in for ten seconds and the player ranks up twice. |
| `/rankdemo simple` | XP that counts from 0 at each rank: rank 3, 40 / 100 XP. |
| `/rankdemo top` | The top rank: a full meter and a faded header. |
| `/rankdemo prestige` | A header of the example's own, "Prestige 2", in place of the game's. |
| `/rankdemo server` | The server sets the rank with `NativeRank.SetFor`; again adds 750 XP. |
| `/rankdemo off` | Clears the example's rank: the bar goes back to rank 1 with the player's name. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-rank/config.lua` holds the [library's settings](/lib/guide/settings); the bar has none of
its own. See [Configuration](/rank/reference/configuration).
