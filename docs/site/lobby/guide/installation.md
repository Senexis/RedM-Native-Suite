# Installation

`native-lobby` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-lobby` in your resources folder and start them, in that order,
before anything that uses the lobby:

```
ensure native-lib
ensure native-lobby
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-lobby` lines.

Nothing shows until a resource opens a lobby.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-lobby"
client_script "@native-lobby/client/api.lua"
```

It defines `NativeLobby` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-lobby`, a team shootout lobby with you and five sample players.
Nothing starts: when everyone is ready, the countdown runs and the lobby closes.

```
ensure native-lib
ensure native-lobby
ensure example-lobby
```

| Command | What it does |
| --- | --- |
| `/lobby` | Opens the lobby. Leaving it shows the game's alert for leaving alone. |
| `/lobby solo` | The same. |
| `/lobby posse` | Opens the lobby as a posse leader: the leave alert also offers to leave with your posse. |

In the lobby:

- **Ready Up** readies you, or not. The sample players ready up one by one, and once everyone is
  ready the start timer counts down and the lobby closes.
- **Teams Lock In** counts down a minute from the open; once it runs out it reads **Locked**, the
  teams stepper dims and **Join Team** hides.
- The game details page shows a map card over the description, and each mission on
  the nominate page shows its own; the one you nominate shows it on the main page's card too.
- The **Nominate** row shows an exclamation mark until you nominate, then a tick. The nominate
  page's footer reads "No mode nominated", then "Nominated:" and the mission's name.
- The teams stepper and the players page's tabs show a team; **Join Team** moves you onto it while
  it has room, you aren't ready and the teams aren't locked.
- The preferred position, the game options and the outfits keep what you pick, and print it in
  the F8 console. The outfit you picked gets the tick.
- Picking a player opens the player options; using one prints it, and **Mute** turns into
  **Unmute**.
- **Allow Matchmaking** toggles to **Disable Matchmaking** and back.
- **Show Stable** on the players page prints the horse you picked.
- On the purchases page, the **Health Tonic** shows its effect icons; the **Hearty Stew** has none.
- The invite players page shows its tabs' prompt; its **Crew** tab has nobody, so the empty list
  reads **Nobody to invite**.
- Each `/lobby` starts a fresh lobby: you on the Sheriffs, nobody ready, the example's cash back.
- Hold Back on the main page, or pick **Quit to Free Roam**, to leave.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-lobby/config.lua` has `notifyDurationMs` and the library's settings. The example's team size, ready up delay
and countdown are set in `example-lobby/config.lua`. See
[Configuration](/lobby/reference/configuration).
