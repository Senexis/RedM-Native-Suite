# Crafting Example

A tour of Native Crafting, written only against the public API: a campfire with a recipe of every kind and crafts that take a moment with the player kneeling. The example keeps the player's items itself and sets every key the menu shows from them: each recipe's `craftable` and `crafts`, each ingredient's `have` and `enough`, and `full` with `carrying` at a max. After a craft, and when the player shows another variant, it sets them again through the recipes' handles. A server would keep the items and answer `onCraft`.

## Setup

```
ensure native-lib
ensure native-crafting
ensure example-crafting
```

## Commands

| Command | What it does |
| --- | --- |
| `/crafting_example` | Opens the campfire, or gives the open one back its fire. |
| `/crafting_example nofire` | Opens it without a fire, or puts out the open one's: fire arrows can't be made. |
| `/crafting_example fail` | Makes the next craft fail, with a reason in the tip. |
| `/crafting_example reset` | Gives every item back. |

## What to try

- Cook prime beef, then turn on Change Quantity to cook 3 at once.
- Cycle the game meat's two recipes with left and right.
- Brew coffee until you carry 5: the tip says you can't carry more.
- Open a tonic's Effects page to see the cores it fills; the horse stimulant shows the horse's.
- Snake oil is locked; Show Craftable hides what you can't make.
