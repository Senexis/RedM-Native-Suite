# Installation

`native-fishing` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-fishing` in your resources folder and start them, in that order,
before anything that uses the card:

```
ensure native-lib
ensure native-fishing
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-fishing` lines.

Nothing shows until a resource shows the card.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-fishing"
client_script "@native-fishing/client/api.lua"
```

It defines `NativeFishing` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-fishing`, which shows the card for a catch. It only shows the card:
no fish is caught or given.

```
ensure native-lib
ensure native-fishing
ensure example-fishing
```

| Command | What it does |
| --- | --- |
| `/fish [fish] [poisoned]` | Shows the card for a catch: the named fish, or a random one, at a random weight. `poisoned` words it as caught with poisoned bait. |
| `/fish keep` | Keeps the fish: the card goes. |
| `/fish release` | Throws the fish back: the card goes. |

The fish are `bluegill`, `bullheadCatfish`, `chainPickerel`, `largemouthBass`, `muskie`,
`perch`, `sockeyeSalmon` and `steelheadTrout`.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-fishing/config.lua` sets how long the card waits for its flow block and when it steps back
for other UI. The example's fish, weight decimals and prompt controls are set in
`example-fishing/config.lua`. See
[Configuration](/fishing/reference/configuration).
