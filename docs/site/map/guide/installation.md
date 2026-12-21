# Installation

`native-map` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-map` in your resources folder and start them, in that order, before
anything that gives the map cards:

```
ensure native-lib
ensure native-map
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-map` lines.

With no resource using it, it only writes the game's footer ("Town, District") while the map is
open.

## Using it from your resource

```lua
-- fxmanifest.lua
dependency "native-map"
client_script "@native-map/client/api.lua"
```

The client API defines `NativeMap` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-map`: four blips around the player with a mission card, a job
card, a player card and a race with a prompt and stickers, a blip on Valentine with the game's
own town card, tags over Valentine and Big Valley and a footer over the Heartlands.

| Command | What it does |
| --- | --- |
| `/map_example` | Puts the blips on the map and opens it on the player. |
| `/map_example valentine` | The same, opened on Valentine. |
| `/map_example clear` | Takes the blips, cards and zones away. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

How long a card waits for its picture and the map card type a blip gets are set in
`native-map/config.lua`. See
[Configuration](/map/reference/configuration) for every setting.
