# Installation

`native-playermenu` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-playermenu` in your resources folder and start them, in that order,
before anything that uses the menu:

```
ensure native-lib
ensure native-playermenu
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-playermenu` lines.

Nothing shows until a resource opens the menu.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-playermenu"
client_script "@native-playermenu/client/api.lua"
```

It defines `NativePlayerMenu` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-playermenu`, which fills the menu with a sample camp, options and
playlists, and prints what you pick in the F8 console.

```
ensure native-lib
ensure native-playermenu
ensure example-playermenu
```

| Command | What it does |
| --- | --- |
| `/playermenu` | Opens the menu on the root page. |
| `/playermenu camp` | Opens it on the camp size page. Pick a size, then a location: the camp's stats and flag follow. |
| `/playermenu join`, `emotes`, `moonshine`, `playlists`, `telegrams`, `sightings`, `bounties`, `freeroam`, `mail`, `invites`, `log` | Opens it on Quick Join, the emote types, the moonshine shacks, the telegram playlists, the telegram missions, the animal sightings, the legendary bounties, Free Roam Missions, the post office, the invites or the single player Log. |
| `/playermenu poker`, `pokerlanding`, `pokerjoin` | Opens it on a minigame menu, its landing page or its join in progress landing page. |
| `/playermenu close` | Closes the menu. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-playermenu/config.lua` says whether Set Camp Location moves on by itself. The example's
fees, locations and playlists are in `example-playermenu/config.lua`. See
[Configuration](/playermenu/reference/configuration).
