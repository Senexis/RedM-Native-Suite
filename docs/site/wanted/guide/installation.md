# Installation

`native-wanted` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-wanted` in your resources folder and start them, in that order,
before anything that uses the display:

```
ensure native-lib
ensure native-wanted
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-wanted` lines.

Nothing shows until a resource shows a message.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-wanted"
client_script "@native-wanted/client/api.lua"
```

It defines `NativeWanted` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-wanted`, which plays the messages in steps for
a crime. It only shows them: you aren't wanted, and the law doesn't come.

```
ensure native-lib
ensure native-wanted
ensure example-wanted
```

| Command | What it does |
| --- | --- |
| `/wanted [crime]` | Plays the whole show: the witness, the report, the law spotting and searching for you, and the cooldown. |
| `/wanted witness [crime]` | A witness saw the crime: **WITNESS** over **Investigating**, then the crime. |
| `/wanted reported` | The crime is reported: **WANTED** over **Crime Reported**, then **Unknown Suspect**. |
| `/wanted spotted [dollars\|dead] [crime]` | The law spots you: a flash, **Outlaw**, the crime, then the bounty (or **No Bounty**, **Dead or Alive**). |
| `/wanted searching` | **Law Searching**, its title pulsing. |
| `/wanted cooldown <short\|long>` | The title's color drains away (10 or 35 seconds), then the message hides. |
| `/wanted hunters` | The bounty hunter warning at the top center, for 4 seconds. |
| `/wanted bountyline [dollars\|off]` | The bounty line under the cash at the top right, with the amount (the config's `bountyDollars` by default), or hides it. |
| `/wanted custom <title> <line>` | A message with a title and line of your own. |
| `/wanted clear` | Hides every message. |

The crimes are `murder`, `assault`, `theft`, `horseTheft`, `trespassing` and `lockpicking`.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

`native-wanted/config.lua` has only the library's settings. The example's bounty, crime and
sounds are set in `example-wanted/config.lua`. See
[Configuration](/wanted/reference/configuration).
