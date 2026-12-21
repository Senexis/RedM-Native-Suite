# Installation

`native-minigames` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-minigames` in your resources folder and start them, in that order,
before anything that uses the table HUD:

```
ensure native-lib
ensure native-minigames
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-minigames` lines.

Nothing shows until a resource opens a table.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-minigames"
client_script "@native-minigames/client/api.lua"
```

It defines `NativeMinigames` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-minigames`, which plays poker against bots and shows dominoes and
five finger fillet tables. Its money is only shown: nobody pays or wins anything.

```
ensure native-lib
ensure native-minigames
ensure example-minigames
```

| Command | What it does |
| --- | --- |
| `/poker [set]` | Sits you at a poker table of four bots, with the cards of set 1 to 9, and plays hands until you leave or run out of money. |
| `/poker fold`, `/poker call`, `/poker raise` | Answers your turn, as the prompts do. |
| `/dominoes [set]` | Sits you at a dominoes table of three bots, with the tiles of set 1 to 6, and plays rounds. |
| `/fillet` | Shows five finger fillet for you and an opponent: the lives and the score timer. |
| `/filletprop`, `/filletprop leave` | Hangs a prop with the five finger fillet prop screen's key icons in front of you, or removes it. |
| `/poker rules`, `/dominoes rules`, `/fillet rules` | Shows or hides the open table's rules menu. |
| `/poker leave`, `/dominoes leave`, `/fillet leave` | Closes the table. |

A new game stops the one before.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-minigames/config.lua` has the flow block's timeout and the HUD context it turns on. The
example's seats, blinds, buy-in, turn length and prompts are set in `example-minigames/config.lua`. See
[Configuration](/minigames/reference/configuration).
