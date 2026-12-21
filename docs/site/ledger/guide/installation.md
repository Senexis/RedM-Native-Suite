# Installation

`native-ledger` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-ledger` in your resources folder and start them, in that order,
before anything that uses the book:

```
ensure native-lib
ensure native-ledger
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-ledger` lines.

Nothing shows until a resource opens the book.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-ledger"
client_script "@native-ledger/client/api.lua"
```

It defines `NativeLedger` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-ledger`, which keeps a camp's ledger: who gave what, the camp's
funds, and upgrades the funds buy. The money is the example's own: it never touches the player's.

```
ensure native-lib
ensure native-ledger
ensure example-ledger
```

| Command | What it does |
| --- | --- |
| `/ledger` | Lays the ledger on a crate in front of the player, who opens it. |
| `/ledger donate [dollars]` | Gives money to the camp (25 by default): a new row, and more funds. |
| `/ledger close` | Closes the ledger. |

In the book, the previous and next page controls turn the pages, the arrows point at a price,
Accept buys it from the camp's funds and Back closes the book. See
[The Example's Camp](/ledger/display/camp).

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-ledger/config.lua` holds the load and close timings and the camera. The example's funds
and crate are set in `example-ledger/config.lua`. See
[Configuration](/ledger/reference/configuration).
