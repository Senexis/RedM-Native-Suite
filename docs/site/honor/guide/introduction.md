# Introduction

`native-honor` shows the honor bar: the thin bar in the bottom middle of the screen with a
round icon that moves along it from the red, bad end to the white, good end. It shows for a few
seconds whenever the level changes. No NUI: only the game's UI files.

![The honor bar, red at the left end and white at the right, with the good icon near the right end](/screenshots/honor/honor-bar.webp)

## How it works

- The bar shows one of 16 [levels](/honor/bar/levels): 1 is the worst honor and 16 the
  best. Levels 1 to 8 show the bad icon, 9 to 16 the good one.
- The bar is a view. Your resource keeps the player's honor and tells the bar which level to
  show; `NativeHonor.GetLevelFor` turns your own points into a level.
- A new level [shows the bar](/honor/bar/showing) for 4 seconds. You can also
  show it for a time, or hold it up until you hide it.
- There is one bar, so the level is the last one any resource set. Each resource's shows are its
  own: hiding yours leaves another resource's.
- One field is written when the level changes, and nothing runs while the bar is hidden.

## Where to go next

- [Installation](./installation) to get the bar running.
- [Quick Start](./quick-start) to set your first level.
- [Levels](/honor/bar/levels) for what each level looks like.
