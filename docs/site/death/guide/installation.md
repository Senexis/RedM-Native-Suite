# Installation

`native-death` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-death` in your resources folder and start them, in that order,
before anything that uses the screen:

```
ensure native-lib
ensure native-death
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-death` lines.

native-death loads the screen's flow block when it starts. Nothing shows until a resource shows
the screen or a prompt.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-death"
client_script "@native-death/client/api.lua"
```

It defines `NativeDeath` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-death`, which shows the screen when you die and brings you back with the Respawn prompt. It takes respawning over from RedM's
`spawnmanager` while it runs (`takeOverRespawn` in its config).

```
ensure native-lib
ensure native-death
ensure example-death
```

| Command | What it does |
| --- | --- |
| `/death show [player\|npc\|animal\|fall\|self]` | Shows the screen for a made-up death without dying; Respawn only hides it. |
| `/death kill` | Kills you, to see the real thing: the kill cam, the screen and the respawn. |
| `/death hide` | Hides the screen and its prompts. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-death/config.lua` has no settings of its own. The example's timers, camp and
prompts are set in `example-death/config.lua`. See
[Configuration](/death/reference/configuration).
