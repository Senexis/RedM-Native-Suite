# Installation

`native-hud` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases) of
the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-hud` in your resources folder and start them, in that order, before
anything that shows a HUD:

```
ensure native-lib
ensure native-hud
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-hud` lines.

Nothing shows until a resource calls `NativeHud.Show`.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-hud"
client_script "@native-hud/client/api.lua"
```

It defines `NativeHud` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-hud`, a tour of every layout with sample parts, plus short plays of
the other parts:

```
ensure native-lib
ensure native-hud
ensure example-hud
```

| Command | What it does |
| --- | --- |
| `/huddemo` | Lists the layouts and the plays in the F8 console. |
| `/huddemo <layout>` | Shows a layout with every part it has filled in, such as `/huddemo timerAvatars`. |
| `/huddemo race` | A race: the countdown, a stopwatch, a lap meter and the wrong-way warning. |
| `/huddemo match` | A team match: a countdown that turns red, scores that go up, and "Overtime". |
| `/huddemo tug` | A tug of war. |
| `/huddemo duel` | A duel scored only in the top right corner's two lines, with no central block. |
| `/huddemo circle` | The HUD's countdown circle: 5 down to 1 and "GO". |
| `/huddemo splash` | The countdown splash: 3, 2, 1 and Go. |
| `/huddemo capitale` | The [capitale counter](/hud/parts/capitale) counting up to 10 of 10. |
| `/huddemo transitions` | Every transition screen in turn, each fading its text in and out. |
| `/huddemo transition <screen>` | One transition screen, such as `/huddemo transition winner`. |
| `/huddemo corona` | Places a corona prop ahead of you with a series title on it. |
| `/huddemo stack` | The score stack with one row of each kind: two texts, a time and a meter. |
| `/huddemo standings` | A race in the score stack alone: four riders whose places change, a lap time and a stamina meter. |
| `/huddemo bait` | Shows the [bait counter](/hud/parts/bait-counter) with a tackle box: `next` changes the tackle, `cast` uses one bait, `refill` fills the box, `rod` shows it only while you hold a fishing rod, `hide` hides it. |
| `/huddemo off` | Hides the HUD, the score stack and the bait counter, and removes the corona prop. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The HUD's timings and its HUD context are set in `native-hud/client/config.lua`. See
[Configuration](/hud/reference/configuration) for every setting.
