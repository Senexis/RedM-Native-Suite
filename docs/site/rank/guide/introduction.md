# Introduction

`native-rank` shows the player's rank and XP in the game's own rank bar: the rank shield, the
"1,250 / 2,000 XP" header and the XP meter at the top left of the
weapon wheel. No NUI: only the game's UI files.

![The rank bar: the shield with rank 12, the header 3,000 / 12,000 XP and the meter a quarter full](/screenshots/rank/rank-bar.webp)

Your server's leveling decides what a rank is and how much XP it takes. `native-rank` only
shows it.

## How it works

- The bar is part of the weapon wheel: it shows while the player holds the wheel open,
  and nowhere else.
- There is one bar, so there is one rank on it at a time. The last resource to set a key owns
  the bar. See [Who Owns the Bar](/rank/bar/ownership).
- The bar has one key for each field the game reads: the rank, the meter's value, minimum and
  maximum, the header and whether it shows faded (or its exact alpha). The bar works nothing out:
  your resource keeps the XP and decides the rank. See [The Bar's Keys](/rank/bar/values).
- `NativeRank.SetValue(250)`, `NativeRank.Set("value", 250)`, `NativeRank.Set({ value = 250 })`
  and `NativeRank.Update({ value = 250 })` all do the same, and only fields whose value changed
  are written. Nothing runs per frame.
- The server can set a player's rank too, and keeps it for them. See
  [From the Server](/rank/bar/server).

## Where to go next

- [Installation](./installation) to get the bar running.
- [Quick Start](./quick-start) for your first rank.
- [The Bar's Keys](/rank/bar/values) for every key.
