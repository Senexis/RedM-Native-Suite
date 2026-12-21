# Introduction

`native-objectives` shows the game's own objective line: the short instruction at the bottom
center of the screen, such as "Plant the ~o~Dynamite~s~", and the row of dots above it that shows
how far along a job the player is. No NUI: only the game's UI files.

![The objective line Pick up the Wire Spool, with Wire Spool highlighted, under four step dots with the second lit](/screenshots/objectives/objective-steps.webp)

## How it works

- There is one objective at a time, because the game has one objective line. Showing an
  objective replaces the one on screen, whichever resource showed it. See
  [Who Owns the Line](/objectives/objective/ownership).
- An objective is a [text](/objectives/objective/line) and, if you like,
  [steps](/objectives/objective/steps): a dot for each, with the current one lit. The dots only
  show while the line shows.
- Going back a step flashes that step's dot.
- Only what changed is written: the same text again posts nothing, and a step change only
  touches the dots that changed.

## The definition

| Key | Is | Page |
| --- | --- | --- |
| `text` | The line's text. | [The Line](/objectives/objective/line) |
| `steps` | A number of steps, or a list with each step's text. | [Steps](/objectives/objective/steps) |
| `step` | The current step, from 1. | [Steps](/objectives/objective/steps) |
| `durationMs` | How long the line shows; until hidden when left out. | [The Line](/objectives/objective/line#timed-lines) |
| `onExpire` | A function that runs once when a timed line runs out. | [The Line](/objectives/objective/line#timed-lines) |
| `sound` | `false` leaves the objective sound out; `true` by default. | [The Line](/objectives/objective/line#sound-and-fade) |
| `fastFade` | `true` fades the line in faster; `false` by default. | [The Line](/objectives/objective/line#sound-and-fade) |
| `pauseMenu` | `true` has the pause menu's cached objective follow the line; `false` by default. | [The Line](/objectives/objective/line#the-pause-menu-s-objective) |

Texts are plain strings (with the game's color codes such as `~o~` and `~s~`), numbers, or a game
text from `NativeObjectives.GetGameText(key)`.

## Where to go next

- [Installation](./installation) to get it running.
- [Quick Start](./quick-start) for your first objective.
- [Steps](/objectives/objective/steps) for the dots and the failed flash.
