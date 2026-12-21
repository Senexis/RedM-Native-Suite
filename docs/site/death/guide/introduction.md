# Introduction

`native-death` shows the game's multiplayer death screen: the frozen frame of the moment the
player died, turned and inked, with **Killed by** over the killer's name and posse, how the
player died (**Shot with a Cattleman Revolver**), and the kills and deaths between the two. Under
it sit the death prompts: **Respawn**, **Toggle Respawn**, **Parley**, **Press Charges**
and **Feud**. The screen and each prompt are handles with a setter for each property.

![The death screen: Killed by Wade Barrow of The Barrow Boys, Shot with a Cattleman Revolver, the tally 2 over 3, the parley help text at the top left and the five prompts at the bottom right](/screenshots/death/screen-player.webp)

`native-death` decides nothing. It doesn't notice that the player died, show the screen by
itself or bring anyone back: a prompt's press is an event that carries the screen and the
prompt, and your resource does what it says. `example-death` plays its own rules that way,
written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Screen** | The death screen: the killer, the posse, the cause, the tally and a help text box. See [The Screen](/death/screen/screen). |
| **Lines** | The dividers around the killer, the posse and the cause. The game hides them when nobody killed the player. |
| **Tally** | The two numbers under the cause: the kills and deaths between the player and the killer. |
| **Prompt** | One of the five death prompts at the bottom right, a press, a hold, or a hold that fills by itself. See [The Prompts](/death/screen/prompts). |
| **Rules** | What the screen says and which prompts show, as `example-death` decides it. See [The Example's Rules](/death/screen/rules). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show the screen.
- [The Example's Rules](/death/screen/rules) for the example's rules.
