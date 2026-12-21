# Installation

`native-camera` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-camera` in your resources folder and start them, in that order,
before anything that uses the display:

```
ensure native-lib
ensure native-camera
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-camera` lines.

Nothing shows until a resource shows the display.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-camera"
client_script "@native-camera/client/api.lua"
```

It defines `NativeCamera` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-camera`, which raises a camera on the HUD. It only shows the lines:
no photo is taken and no camera opens.

```
ensure native-lib
ensure native-camera
ensure example-camera
```

| Command | What it does |
| --- | --- |
| `/camera` | Raises the camera (the display shows, with the roll as **0 / 30**), or lowers it again. |
| `/camera snap` | Takes a photo on the example's roll, while the camera is up and the roll has room. |
| `/camera filter <name\|none> [intensity]` | Picks a filter and its intensity (0 to 100): **Filter: Noir** over **Intensity: 60%**. `none` takes it off. |
| `/camera clear` | Empties the roll. |

The filters are `cyanotype`, `daguerreotype`, `noir`, `platinum`, `tintype` and `western`.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-camera/config.lua` sets the HUD context the display shows with. The example's roll and
filter intensity are set in `example-camera/config.lua`. See
[Configuration](/camera/reference/configuration).
