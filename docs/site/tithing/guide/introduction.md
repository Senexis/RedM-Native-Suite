# Introduction

`native-tithing` shows the game's own tithing panel, the block at the top right of the screen: a
line of text with the camp's supplies as colored icons, the camp's funds with a tent icon, and
the player's cash with a money icon. Any resource
can show it, for a gang camp, a posse fund, a church collection box or anything else with a shared
pot of money. No NUI: only the game's UI files.

![The tithing panel: Camp Supplies with red, white and yellow supply icons, the camp's funds $1680.00 and the player's cash $50.27](/screenshots/tithing/camp-supplies.webp)

## How it works

- There is one panel at a time, because the game has one tithing widget. Showing a panel replaces
  the one on screen, whichever resource showed it. See [Who Owns the Panel](/tithing/panel/ownership).
- A panel is a plain table of [six keys](/tithing/panel/keys), each with a setter on the panel's
  handle (`panel:SetText`, `panel:Set(key, value)`, `panel:Update(keys)` ...). The panel works
  nothing out: a supply icon's color is what your resource gives it.
- Your resource gives every amount, the player's cash too: a server's money lives in its
  framework, not in the game.
- The panel only writes what changed, and nothing runs while it shows.

## Where to go next

- [Installation](./installation) to set it up.
- [Quick Start](./quick-start) for a first panel.
- [The Panel](/tithing/panel/keys) for every key.
