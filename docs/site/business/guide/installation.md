# Installation

`native-business` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-business` in your resources folder and start them, in that order,
before anything that shows a board:

```
ensure native-lib
ensure native-business
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-business` lines.

Nothing shows until a resource calls `NativeBusiness.Show`.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-business"
client_script "@native-business/client/api.lua"
```

It defines `NativeBusiness` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-business`, a tour of every board with sample stock and short
plays that run a business, and the trader's menu:

```
ensure native-lib
ensure native-business
ensure example-business
```

| Command | What it does |
| --- | --- |
| `/businessdemo` | Lists the boards and the plays in the F8 console. |
| `/businessdemo trader` | The trader, with a preview behind the materials and a divider at 25%. |
| `/businessdemo halted` | The trader out of materials: both bars red, production halted. |
| `/businessdemo stew <quality>` | The camp stew pot at a quality, such as `/businessdemo stew best`. |
| `/businessdemo moonshine` | The moonshiner with a half-full still, Wild Cider and bottles. |
| `/businessdemo production` | A trader's run until production halts, then a delivery. |
| `/businessdemo distilling` | A flavor's time bar fills, then the mash turns into bottles. |
| `/businessdemo flavors` | Every moonshine flavor in turn. |
| `/businessdemo off` | Hides the board. |
| `/traderdemo` | Opens the [trader menu](/business/menus/trader-menu) over a small business that runs while it is open, with the trader board beside it. Run it again to close the menu. |
| `/traderdemo reset` | Puts the business back to 20 materials, 30 goods and production halted. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-business/client/config.lua` sets the trader menu's timings and the library's interrupt
checks for it. The boards have no settings. See [Configuration](/business/reference/configuration).
