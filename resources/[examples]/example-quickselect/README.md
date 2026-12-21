# Quick Select Example

A tour of Native Quick Select, written only against the public API: food and horse treats in the item wheel that get used when picked, a named horse for the horse item wheel's panel, bait and a lure in the fishing wheel with the one on the line marked, a block, a canceled put away, and a console line for every wheel event.

## Setup

```
ensure native-lib
ensure native-quickselect
ensure example-quickselect
```

## Commands

| Command | What it does |
| --- | --- |
| `/quickselect_example horse` | Names the horse you ride or stand next to "Buttercup" (owned, Palomino Dapple, Standard handling) for the horse item wheel's panel. |
| `/quickselect_example tackle` | Switches the fishing wheel's mark between the bait slot and the lure slot. |
| `/quickselect_example block` | Keeps the wheels closed, or opens them again. |
| `/quickselect_example keeprod` | Makes the fishing wheel's Put Away keep the rod in hand (a canceled `putAway`), or not. |
| `/quickselect_example events` | Prints every wheel event in the F8 console, or stops. |
| `/quickselect_example reset` | Puts the example's items back in the wheels. |
| `/quickselect_example clear` | Takes them out. |

## What to try

- Hold the wheel key and move to the item wheel: 3 bread rolls, 2 apples and a coffee. Pick one: a notice says it was used, and the count goes down by one.
- On or next to a horse, the horse item wheel has 4 carrots and 2 haycubes.
- Name your horse, then open the horse item wheel: its name, coat and handling show above it.
- With a fishing rod in hand (or `/test_quickselect fishing on`), the fishing wheel's bait slot has 10 worms and its lure slot a river lure, both added to the game inventory as fishing tackle (`SLOTID_UPGRADE`), with the worms marked as on the line. `/quickselect_example tackle` moves the mark; a `select` of either one (see `events`) marks it too.
