# Installation

`native-fasttravel` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-fasttravel` in your resources folder and start them, in that order,
before anything that uses the menu:

```
ensure native-lib
ensure native-fasttravel
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place
of the `native-lib` and `native-fasttravel` lines.

Nothing shows until a resource opens the menu.

## Using it from your resource

```lua
-- fxmanifest.lua
dependency "native-fasttravel"
client_script "@native-fasttravel/client/api.lua"
```

The client API defines `NativeFastTravel` in your client scripts. There is no server API: the menu
is each player's own, so your server reaches it through your resource's client side. See
[Quick Start](./quick-start).

## Trying the example

The examples zip has `example-fasttravel`: every train station as a destination, with the
game's own names and descriptions and a fare by distance.

| Command | What it does |
| --- | --- |
| `/fasttravel_example` | Opens the menu with every station. |
| `/fasttravel_example cash <dollars>` | Sets the cash the example says you have; it disables the stations that cost more. |
| `/fasttravel_example bounty` | Shows a bounty line, or hides it. |
| `/fasttravel_example refuse` | Refuses Saint Denis with a reason in the footer, or allows it again. |
| `/fasttravel_example manual` | Has the example wait for a stand-in for the server to take the fare before moving you, or move you right away again. |
| `/fasttravel_example events` | Prints every menu event in the F8 console, or stops. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The library settings, the interrupts among them, are in `native-fasttravel/config.lua`. See
[Configuration](/fasttravel/reference/configuration) for every setting.
