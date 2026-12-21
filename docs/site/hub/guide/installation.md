# Installation

`native-hub` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-hub` in your resources folder and start them, in that order, before
anything that opens the pages:

```
ensure native-lib
ensure native-hub
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place
of the `native-lib` and `native-hub` lines.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-hub"
client_script "@native-hub/client/api.lua"
```

It defines `NativeHub` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-hub`, a rewards tile with a rank and four sample coupons:

```
ensure native-lib
ensure native-hub
ensure example-hub
```

| Command | What it does |
| --- | --- |
| `/hub` | Opens the hub: the rewards tile says "Rank 12", the coupons tile shows the four coupons' icons. |
| `/hub coupons` | Opens the coupons page. Hold Use on a coupon to mark it used. |
| `/hub vip` | Turns the tile's VIP title and gold rank text on or off. |
| `/hub rank <n>` | Sets the tile's rank line. |
| `/hub lock` | Turns the rewards tile's prompt off or on again. |
| `/hub add` | Adds a bonus coupon at the end. |
| `/hub remove <n>` | Removes the coupon at place `n`. |
| `/hub use <n>` | Marks the coupon at place `n` used. |
| `/hub clear` | Removes every coupon: both pages show the game's empty coupon. |
| `/hub reset` | Gives the sample tile and coupons back. |
| `/hub off` | Closes the pages. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

See [Configuration](/hub/reference/configuration).
