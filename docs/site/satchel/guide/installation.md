# Installation

`native-satchel` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-satchel` in your resources folder and start them, in that order,
before anything that gives the satchel items:

```
ensure native-lib
ensure native-satchel
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-satchel` lines.

The satchel key (`INPUT_OPEN_SATCHEL_MENU`, held for a moment) opens it, with every tab empty
until a resource gives it items.

## Using it from your resource

```lua
-- fxmanifest.lua
dependency "native-satchel"
client_script "@native-satchel/client/api.lua"
server_script "@native-satchel/server/api.lua" -- only to open it from the server
```

The client API defines `NativeSatchel` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-satchel`: a player inventory with every kind of item, a tab
and a folder of its own, a Favorites tab, a horse's saddlebags, a stash with room for 10, and
handlers that make each prompt do what it says.

| Command | What it does |
| --- | --- |
| `/satchel_example` | Opens the satchel, as the satchel key does. Holding Favorite (X) on an item puts it in the Favorites tab, second after Recent; Unfavorite takes it out. |
| `/satchel_example horse` | Opens it with the horse's saddlebags, on the Horse tab. |
| `/satchel_example stash` | Opens the satchel on the stash's tab, after the player's tabs: 3 items in a stash with room for 10. Take and Store are on Z, Favorite on X; `/satchel_example stash extra2` swaps them. An item of a folder brings the folder along. |
| `/satchel_example shop` | Opens it as a shop's sell screen, which shows the items' value. |
| `/satchel_example reset` | Gives every item back. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The key that opens it, the notice's duration, the controls it blocks and the
interrupts are set in `native-satchel/config.lua`. See
[Configuration](/satchel/reference/configuration) for every setting.
