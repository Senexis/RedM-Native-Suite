# Introduction

`native-emotes` shows the emote wheel: four slots around a ring (Actions, Taunts,
Reactions and Greets), each holding any number of emotes the player cycles through, a Favor
prompt and a Manage prompt. Your resource gives it emotes and sets what each field shows; what
the player does arrives as an event, and your resource decides what happens: it plays the emote,
keeps favorites, makes the people around answer.

![The emote wheel beside the player, on the Actions slot with Air Banjo focused, and the Manage Emotes and Favor Emote prompts](/screenshots/emotes/wheel.webp)

`native-emotes` itself plays nothing, equips nothing and keeps nothing. The `example-emotes`
resource shows a server's way: it plays every kit emote, hands the slots to the game's own
buttons, keeps the player's favorites, makes the people around answer and spins guns.

## The slots

| Category | Slot | Default name | Its button |
| --- | --- | --- | --- |
| `actions` | top | Actions | `INPUT_EMOTE_DANCE` |
| `taunts` | right | Taunts | `INPUT_EMOTE_TAUNT` |
| `reactions` | bottom | Reactions | `INPUT_EMOTE_COMM` |
| `greets` | left | Greets | `INPUT_EMOTE_GREET` |

Every resource's emotes share the one wheel. Each slot shows one emote at a time; the slot's
cycle prompt shows the next, and the center shows its name and "1 of 3". Each time the wheel
opens, every slot starts on its favorite (an emote set as one), or its first emote.

## Concepts

| Word | Meaning |
| --- | --- |
| **Wheel** | The emote wheel. It opens while the player holds the emote control. |
| **Category** | One of the four slots: `actions`, `taunts`, `reactions` or `greets`. |
| **Emote** | One entry in a slot, added by a resource: a handle with a setter for each field it shows. |
| **Kit emote** | One of the game's own emotes (`KIT_EMOTE_*`), which a resource plays with the game's emote task. |
| **Favorite** | The emote a slot starts on, which your resource sets. |

## Where to go next

- [Installation](./installation) to get the wheel running.
- [Quick Start](./quick-start) for your first emotes.
- [Emotes](/emotes/wheel/emotes) for every key of an emote.
