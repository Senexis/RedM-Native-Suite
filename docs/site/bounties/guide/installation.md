# Installation

`native-bounties` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-bounties` in your resources folder and start them, in that order,
before anything that uses the board:

```
ensure native-lib
ensure native-bounties
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-bounties` lines.

Nothing shows until a resource shows the board.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-bounties"
client_script "@native-bounties/client/api.lua"
```

It defines `NativeBounties` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-bounties`, which hangs bounties on a board beside Valentine's
sheriff office. It needs `native-translate` too, to read a poster out.

```
ensure native-lib
ensure native-translate
ensure native-bounties
ensure example-bounties
```

Walk up to the board beside the sheriff's office in Valentine and use **Bounty Board**.

| Command | What it does |
| --- | --- |
| `/bounties_example done` | Turns in the bounty you hunt. |
| `/bounties_example reset` | Hangs every bounty again. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-bounties/config.lua` sets the browse's sounds, light and camera, and how long the board
may take to load. The example's board, distances and command are set in `example-bounties/config.lua`.
See [Configuration](/bounties/reference/configuration).
