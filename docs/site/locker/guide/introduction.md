# Introduction

`native-locker` shows the game's own weapon locker menu. It lists the player's guns and bows with an icon for where
each one is (equipped, on the horse, in the locker), filter tabs for All, Locker, Horse and
Equipped, the focused weapon's stat bars, and four prompts on every row: equip it to its first
slot, equip it to its second slot, store it in the locker, or stow it on the horse. No NUI: only
the game's UI files.

![The weapon locker on the All tab, with place icons, club and diamond marks, the stat bars and the footer](/screenshots/locker/menu.webp)

## How it works

- Your resource owns the weapons. It gives the locker a list of [weapons](/locker/usage/weapons)
  with where each one is, and the locker shows them in this order: pistols, revolvers,
  shotguns, repeaters, rifles, then bows.
- When the player uses a prompt, the locker works out the [move](/locker/usage/moves)
  with its slot rules and sends it to your `move` handlers. It moves nothing itself: your
  handler moves the weapons on screen with `NativeLocker.ApplyMoves(event.moves)` (or sets
  each weapon's place), or says why not with `event.Refuse(reason)`. Putting the weapons on the
  player's ped, in their framework's inventory, or in a database is up to your resource.
- Opened [from the server](/locker/usage/server), every move goes to your server's
  handler, which moves what it allows with `ApplyMovesFor`.
- One locker is open at a time, as there is one locker app. The resource that opened it is
  the only one that can change it.

## Where to go next

- [Installation](./installation) to set it up.
- [Quick Start](./quick-start) for a first locker.
- [Weapons](/locker/usage/weapons) for every key.
