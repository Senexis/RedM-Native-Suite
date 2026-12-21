# Objectives Example

A tour of every Native Objectives feature, written only against the public API: a plain objective line, steps whose dots move as the player goes, a step back that flashes as failed, and a line that runs out on its own, and a line the pause menu's cached objective follows (unverified).

## Setup

```
ensure native-lib
ensure native-objectives
ensure example-objectives
```

## Commands

| Command | What it does |
| --- | --- |
| `/objectivesdemo` | Lists the demos in the F8 console. |
| `/objectivesdemo text` | A plain objective line with no steps. |
| `/objectivesdemo delivery` | Three steps, each with its own text, moving on every few seconds. |
| `/objectivesdemo dynamite` | The game's dynamite job: four steps, a text of its own for picking up the wire spool, and one step back that flashes as failed. |
| `/objectivesdemo timed` | A line that shows for ten seconds, then says time ran out. |
| `/objectivesdemo pausemenu` | A line with `pauseMenu = true`: the pause menu's cached objective follows its text, then is cleared when the key is turned off. Unverified in game. |
| `/objectivesdemo off` | Hides the objective. |
