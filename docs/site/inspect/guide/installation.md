# Installation

`native-inspect` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-inspect` in your resources folder and start them, in that order,
before anything that uses the card:

```
ensure native-lib
ensure native-inspect
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-inspect` lines.

Nothing shows until a resource shows the card.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-inspect"
client_script "@native-inspect/client/api.lua"
```

It defines `NativeInspect` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-inspect`, which fills the card for the gun in your hands. It only
shows the card: it doesn't clean or change the weapon.

```
ensure native-lib
ensure native-inspect
ensure example-inspect
```

| Command | What it does |
| --- | --- |
| `/inspect` | Shows the card for the gun in your hands, and keeps it up to date until you put the gun away or change it. |
| `/inspect clean` | Shows the card as the gun is cleaned: over 3 seconds the bars fill up to their perfect condition. The gun itself isn't cleaned. |
| `/inspect demo` | Shows a made-up weapon with every bar set by hand. |
| `/inspect close` | Takes the card down. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-inspect/config.lua` sets the HUD context the card shows with and how long it waits for
its flow block. The example's wear, cleaning time and bar track are set in
`example-inspect/config.lua`. See [Configuration](/inspect/reference/configuration).
