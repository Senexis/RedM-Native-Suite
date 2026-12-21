# Installation

`native-honor` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-honor` in your resources folder and start them, in that order,
before anything that sets a level:

```
ensure native-lib
ensure native-honor
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-honor` lines.

The bar holds the middle level (9) from the start; nothing shows until a resource sets a level or
shows the bar.

## Using it from your resource

Load the API in your resource's manifest, on the side that keeps the honor:

```lua
dependency "native-honor"
client_script "@native-honor/client/api.lua"
server_script "@native-honor/server/api.lua"
```

Each defines `NativeHonor` on its side. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-honor`:

```
ensure native-lib
ensure native-honor
ensure example-honor
```

| Command | What it does |
| --- | --- |
| `/honor` | Lists the commands in the F8 console. |
| `/honor <1-16>` | Sets the level: the icon moves there and the bar shows for a few seconds. |
| `/honor quiet <1-16>` | Sets the level without showing the bar. |
| `/honor value <points>` | Turns points from -100 to 100 into a level, prints it and sets it. |
| `/honor walk` | Holds the bar up and walks the icon from 1 to 16 and back. |
| `/honor show [ms]` | Shows the bar for `ms`, or until `/honor hide`. |
| `/honor hide` | Hides the bar the example showed. |
| `/honor clear` | Clears the level. |
| `/honor_points <points>` | Adds honor points on the server, which sets your level through the server API. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The HUD context that shows the bar is set in `native-honor/config.lua`. See
[Configuration](/honor/reference/configuration).
