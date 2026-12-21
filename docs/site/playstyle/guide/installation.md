# Installation

`native-playstyle` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-playstyle` in your resources folder and start them, in that order,
before anything that uses the icon:

```
ensure native-lib
ensure native-playstyle
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-playstyle` lines.

Nothing shows until a resource shows the icon.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-playstyle"
client_script "@native-playstyle/client/api.lua"
```

It defines `NativePlaystyle` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-playstyle`, which runs an Offensive and a Defensive playstyle and
switches them with commands:

```
ensure native-lib
ensure native-playstyle
ensure example-playstyle
```

| Command | What it does |
| --- | --- |
| `/playstyle` | Prints the commands in the F8 console. |
| `/playstyle defensive` | Asks for Defensive: the icon pulses, then stays after 30 seconds. |
| `/playstyle offensive` | Asks for Offensive; while going Defensive, it cancels. |
| `/playstyle instant` | Switches to the other playstyle at once. |
| `/playstyle revoke` | Takes Defensive away. |
| `/playstyle block` | Turns on or off blocking every switch. |
| `/playstyle icon <style>` | Shows the icon as `pending`, `defensive` or `revoked`, or `off`; `reset` shows the playstyle again. |
| `/playstyle state` | Prints the mode, the time left and the icon. |
| `/playstyles` | Lists every player's playstyle, from the server. |
| `/playstyle_server <defensive\|offensive\|revoke> [force]` | Switches you from the server. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-playstyle/config.lua` has only the library's settings. The playstyle's delays, the
passive flag, revoking on attacks and the tickers are set in `example-playstyle/config.lua`. See
[Configuration](/playstyle/reference/configuration).
