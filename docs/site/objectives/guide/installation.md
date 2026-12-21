# Installation

`native-objectives` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-objectives` in your resources folder and start them, in that order,
before anything that shows an objective:

```
ensure native-lib
ensure native-objectives
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-objectives` lines.

Nothing shows until a resource calls `NativeObjectives.Show`.

## Using it from your resource

Load the API in your resource's manifest:

```lua
dependency "native-objectives"
client_script "@native-objectives/client/api.lua"
```

It defines `NativeObjectives` in your client scripts. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-objectives`, a tour of every feature:

```
ensure native-lib
ensure native-objectives
ensure example-objectives
```

| Command | What it does |
| --- | --- |
| `/objectivesdemo` | Lists the demos in the F8 console. |
| `/objectivesdemo text` | A plain objective line with no steps. |
| `/objectivesdemo delivery` | Three steps, each with its own text, moving on every few seconds. |
| `/objectivesdemo dynamite` | A dynamite job in steps, with one step back that flashes as failed. |
| `/objectivesdemo timed` | A line that shows for ten seconds, then says time ran out. |
| `/objectivesdemo pausemenu` | A line the pause menu's cached objective follows (unverified in game), then turned off. |
| `/objectivesdemo off` | Hides the objective. |

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The most dots and how timed lines are checked are set in
`native-objectives/client/config.lua`. See [Configuration](/objectives/reference/configuration)
for every setting.
