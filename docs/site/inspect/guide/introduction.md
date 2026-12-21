# Introduction

`native-inspect` shows the game's weapon inspect card: a panel with the weapon's name at the top, five stat bars (**Damage**, **Range**,
**Fire Rate**, **Reload** and **Accuracy**), the **Condition** bar and a tip such as **Weapon
needs cleaning**. The card is a handle with a setter for each property it shows.

![The weapon inspect card for a Cattleman Revolver with five stat bars, the condition bar and the tip](/screenshots/inspect/weapon-card.webp)

`native-inspect` decides nothing: it reads no weapon, works out no stat and cleans nothing. Your
resource says what the card shows and when. `example-inspect` fills it for the gun in the
player's hands, written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Card** | The weapon inspect card. It shows from `card:Show()` until `card:Hide()`. See [The Inspect Card](/inspect/card/card). |
| **Bar** | One of the stat bars, from 0 to 100. Each has a value (the bright fill), a maximum (the track it can fill to) and a value in perfect condition (the red part from the value up to it, which shows the wear). |
| **Condition** | The bottom bar: a value and a maximum, with no perfect condition. |
| **Tip** | The line at the bottom, such as **Weapon is clean**. |
| **Example** | What the card says for a weapon in the example. See [The Example's Card](/inspect/card/example). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show the card.
- [The Inspect Card](/inspect/card/card) for every key.
