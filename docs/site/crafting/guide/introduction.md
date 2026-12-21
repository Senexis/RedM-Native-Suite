# Introduction

`native-crafting` shows the game's own crafting menu: filter tabs at the top, the list of
recipes, the ingredients of the focused recipe with how many the player has, a tip line, and an
Effects page with the item's description and the core meters it fills. Any resource can open it, for a
campfire, a workbench, a stew pot or a recipe book. No NUI: only the game's UI files.

![The crafting menu titled Campfire on the Tonics tab, with three recipes, the focused recipe's ingredients and the tip](/screenshots/crafting/menu.webp)

## How it works

- The menu is a view. Your resource gives it [recipes](/crafting/menu/recipes), each a handle
  with a setter for every key the menu shows: whether it can be crafted (`craftable`), how many
  crafts (`crafts`, for the tip), and each ingredient's count (`have`) and whether it is
  `enough`. The menu never works one out from another or from an inventory.
- When the player crafts, the menu hides as the game's does and asks your `onCraft`. It runs in
  a thread of its own, so it may ask the server or play an animation, and answers `true`, or
  `false` and a reason. See [Crafting](/crafting/menu/crafting).
- The menu changes nothing on its own answer: `onCraft` sets what the craft changed through the
  recipes' handles. `example-crafting` shows a campfire that keeps the player's items and sets
  every key from them.
- There is one menu at a time. The resource that opened it owns it: only it can change its
  recipes, and only its `onCraft` is asked.
- The menu closes for the suite's [interrupts](/lib/guide/interrupts), such as damage or
  getting on a horse.

## Where to go next

- [Installation](./installation) to set it up.
- [Quick Start](./quick-start) for a first menu.
- [Recipes](/crafting/menu/recipes) for every key.
