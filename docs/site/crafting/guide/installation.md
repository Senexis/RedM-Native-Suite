# Installation

`native-crafting` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-crafting` in your resources folder and start them, in that order,
before anything that opens the menu:

```
ensure native-lib
ensure native-crafting
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-crafting` lines.

Nothing shows until a resource calls `NativeCrafting.Open`.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-crafting"
client_script "@native-crafting/client/api.lua"
```

It defines `NativeCrafting` in your client scripts. A server script that opens the menu for a
player loads `@native-crafting/server/api.lua`. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-crafting`, a campfire with a recipe of every kind:

```
ensure native-lib
ensure native-crafting
ensure example-crafting
```

| Command | What it does |
| --- | --- |
| `/crafting_example` | Opens the campfire, or gives the open one back its fire. |
| `/crafting_example nofire` | Opens it without a fire, or puts out the open one's: fire arrows can't be made. |
| `/crafting_example fail` | Makes the next craft fail, with a reason in the tip. |
| `/crafting_example reset` | Gives every item back. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The tabs, the optional prompts, how long a craft may take and the interrupts are set in
`native-crafting/config.lua`. See [Configuration](/crafting/reference/configuration) for every
setting.
