# Installation

`native-missioninfo` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-missioninfo` in your resources folder and start them, in that order,
before anything that uses the screen:

```
ensure native-lib
ensure native-missioninfo
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place
of the `native-lib` and `native-missioninfo` lines.

Nothing shows until a resource opens the screen.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-missioninfo"
client_script "@native-missioninfo/client/api.lua"
```

It defines `NativeMissionInfo` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-missioninfo`, which shows a mission briefing on the screen. It only
shows it: no mission starts.

```
ensure native-lib
ensure native-missioninfo
ensure example-missioninfo
```

| Command | What it does |
| --- | --- |
| `/missioninfo` | Shows the briefing, or hides it when it shows. |
| `/missioninfo lobby` | Shows the briefing with the lobby's panel: a start timer counting down from a minute, a lock timer, the posse's count, the wallet and the ammo. The screen closes when the timer runs out. |
| `/missioninfo set <key> <value>` | Sets one key of the screen until it closes, to try it: `true`, `false`, a whole number, a picture as `dict/texture`, `long` (a long built-in text), or any text. |
| `/missioninfo clear <key>` | Gives a key to native-missioninfo's default until the screen closes. |
| `/missioninfo reset <key>` | Gives a key back to the briefing's value. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-missioninfo/config.lua` says whether Back closes the screen and how long an open waits
for the picture. The example's mission picture, player counts and timers are set in
`example-missioninfo/config.lua`. See [Configuration](/missioninfo/reference/configuration).
