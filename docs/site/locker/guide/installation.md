# Installation

`native-locker` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-locker` in your resources folder and start them, in that
order, before anything that opens the locker:

```
ensure native-lib
ensure native-locker
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-locker` lines.

Nothing shows until a resource opens the locker.

## Using it from your resource

Load the API in your resource's manifest, on the side you open it from:

```lua
dependency "native-locker"
client_script "@native-locker/client/api.lua"
server_script "@native-locker/server/api.lua"
```

They define `NativeLocker` in your client and server scripts. See
[Quick Start](./quick-start).

## Trying the example

The examples zip has `example-locker`, a sample set of guns and bows, and a locker
the server opens and decides:

```
ensure native-lib
ensure native-locker
ensure example-locker
```

| Command | What it does |
| --- | --- |
| `/locker` | Opens the locker with eight weapons. Each move prints to the F8 console and is kept for the next open; storing your last long arm is refused. |
| `/locker nohorse` | The same, without Stow on your horse. |
| `/locker nooffhand` | The same, without the off-hand holster. |
| `/locker equipped` | Opens on the Equipped tab. |
| `/locker server` | The server opens the locker and answers each move. It refuses to store the Varmint Rifle, and the footer says why. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

How long a refusal shows, the notice's duration, the sounds and the interrupts are set in
`native-locker/config.lua`. The off-hand holster, the horse and the ticker are keys of the
[definition](/locker/usage/weapons) you open the locker with. See
[Configuration](/locker/reference/configuration) for every setting.
