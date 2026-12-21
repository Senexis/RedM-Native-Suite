# Installation

`native-location` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-location` in your resources folder and start them, in that order,
before anything that uses the bar:

```
ensure native-lib
ensure native-location
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-location` lines.

Nothing shows until a resource shows the bar.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-location"
client_script "@native-location/client/api.lua"
```

It defines `NativeLocation` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-location`, which shows the bar by rules of its own: when the
player reveals the HUD, on the way into a town, and on the way into another state while wanted.

```
ensure native-lib
ensure native-location
ensure example-location
```

| Command | What it does |
| --- | --- |
| `/location` | Shows the bar for where you stand. |
| `/location bounty <dollars>` | Sets your bounty (0 clears it) and shows the bar, which warns of it once. |
| `/location wanted <on\|off>` | Makes you wanted dead or alive in the state you stand in, or not. |
| `/location restricted <on\|off>` | Makes the region (or district) you stand in restricted, or not. |
| `/location name <texture\|off>` | Forces a name instead of the place's. |
| `/location custom <texture> <text>` | Shows the bar with a picture and line of your own. |
| `/location hide` | Takes the bar off. |
| `/location state` | Prints the region, district, state, water and landmark you are in, and the law. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-location/config.lua` has only the library's settings. When the bar shows and for how
long are set in `example-location/config.lua`. See
[Configuration](/location/reference/configuration).
