# Installation

`native-tithing` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-tithing` in your resources folder and start them, in that order,
before anything that shows the panel:

```
ensure native-lib
ensure native-tithing
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-tithing` lines.

Nothing shows until a resource calls `NativeTithing.Show`.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-tithing"
client_script "@native-tithing/client/api.lua"
```

It defines `NativeTithing` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-tithing`, a sample camp with donations, supply levels and a
tithing box spot:

```
ensure native-lib
ensure native-tithing
ensure example-tithing
```

| Command | What it does |
| --- | --- |
| `/tithing` | Shows the panel: "Camp Supplies" with the three supply icons, $1,680.00 in camp funds and $50.27 in cash. |
| `/tithing donate <dollars>` | Moves cash into the camp's funds, such as `/tithing donate 5.25`. |
| `/tithing supplies <health> <ammo> <food>` | Sets the camp's supply levels, 0 to 100, which the example colors by level; `-` hides that icon. |
| `/tithing text <words>` | Sets the top line's text; `/tithing text` alone clears it. |
| `/tithing sign [sign]` | Shows `sign` before both amounts instead of `$`; `/tithing sign` alone gives the `$` back. |
| `/tithing box` | Marks where you stand as a tithing box: the panel shows within 3 meters. Again to remove it. |
| `/tithing off` | Hides the panel. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The panel's HUD context is set in `native-tithing/config.lua`. The supply colors are your
resource's to give. See [Configuration](/tithing/reference/configuration).
