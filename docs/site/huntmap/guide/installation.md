# Installation

`native-huntmap` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-huntmap` in your resources folder and start them, in that order,
before anything that uses the map:

```
ensure native-lib
ensure native-huntmap
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-huntmap` lines.

Nothing shows until a resource opens the map.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-huntmap"
client_script "@native-huntmap/client/api.lua"
```

It defines `NativeHuntMap` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-huntmap`, which marks a treasure hunt or the legendary animals on
the map. It only shows the map: no treasure or animal is put in the world.

```
ensure native-lib
ensure native-huntmap
ensure example-huntmap
```

| Command | What it does |
| --- | --- |
| `/huntmap` | Takes out the map, with what is marked on it. |
| `/huntmap treasure` | Marks a few areas at random for a treasure hunt, and takes out the map. |
| `/huntmap animal <1-14>` | Unlocks a legendary animal: its two areas are marked. Takes out the map. |
| `/huntmap all` | Unlocks every animal, and takes out the map. |
| `/huntmap swap <zone> <from>` | Marks a zone and draws it with another zone's drawing. Takes out the map. |
| `/huntmap clear` | Forgets the unlocks and the hunt, and blanks the map. |
| `/huntmap close` | Puts the map away. |

The commands that change the map also work while it is open: the map changes in the player's
hands.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-huntmap/config.lua` holds how long the map may take to come out and how long its notices
stay. The example's treasure hunt, and whether commands tell the player what changed, are set in
`example-huntmap/config.lua`. See
[Configuration](/huntmap/reference/configuration).
