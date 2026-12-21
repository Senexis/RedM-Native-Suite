# Installation

`native-shelf` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-shelf` in your resources folder and start them, in that order, before
anything that adds goods:

```
ensure native-lib
ensure native-shelf
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-shelf` lines.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-shelf"
client_script "@native-shelf/client/api.lua"
```

It defines `NativeShelf` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-shelf`, which stocks the Valentine general store's shelves with
seven goods and their prices:

```
ensure native-lib
ensure native-shelf
ensure example-shelf
```

| Command | What it does |
| --- | --- |
| `/shelf` | Stocks the store and puts the player in buy mode: walk up to the bread, the cans or the pomade. |
| `/shelf steal` | Steal mode: the goods show Steal. |
| `/shelf take` | No mode: the goods show Take. |
| `/shelf sale` | Halves every price, and the examine card shows the old price. Again to end the sale. |
| `/shelf lock` | Dims every Buy (or Steal, Take) prompt. Again to undim them. |
| `/shelf ammo` | Adds an ammo line to the sweet corn can's examine card. Again to take it off. |
| `/shelf off` | Takes every good and the mode back: the goods show no prompt. |

The example prints what the player did in the F8 console. It charges nothing, gives nothing and
adds no bounty.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

See [Configuration](/shelf/reference/configuration).
