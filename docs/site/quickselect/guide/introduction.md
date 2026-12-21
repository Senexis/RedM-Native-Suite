# Introduction

`native-quickselect` works with the game's own quick select wheels, the ones the player holds the
wheel key for: the weapon wheel, the item wheel, the horse item wheel and the fishing wheel (with
a fishing rod in hand). The game opens them, draws them and fills them itself, from the player's
weapons and game inventory. This resource tells your resource what the player does in them, and
lets it add to them:

- **Events** for the wheel opening and closing, each wheel and weapon slot coming in, the item
  under the pointer, and what the player picks.
- **Items** in the item wheel and the horse item wheel: your resource sets an item's count, hears
  when the player picks it, and decides what happens.
- **The horse panel** above the horse item wheel: the closest horse's speed, acceleration and
  bonding, with the name, coat and handling your resource gives.
- **The fishing wheel's** Put Away prompt and tackle icon.
- **Keeping the wheels closed** while your resource needs them closed, and the suite's
  [interrupts](/lib/guide/interrupts).

A picked item does nothing until your resource acts on it.

## Concepts

| Word | Meaning |
| --- | --- |
| **Wheel** | One of the four: `"weapons"`, `"items"`, `"horse"` or `"fishing"`. One is in at a time, and the player moves between them. |
| **Slot** | A weapon wheel's slot, such as `"sidearms"` or `"longarms"`. |
| **Item** | A game inventory item, such as `CONSUMABLE_BREAD_ROLL`. Your own items come by the name you gave them; the game's come as their hash. |
| **Highlighted** | The item under the wheel's pointer. |
| **Block** | Your resource keeping the wheels closed. |

## Where to go next

- [Installation](./installation) to get it running.
- [Quick Start](./quick-start) for a first item in the item wheel.
- [Events](/quickselect/reference/events) for every event and its fields.
