# Satchel Example

A tour of Native Satchel, written only against the public API: a player inventory with every kind of item, a tab and a folder of the example's own, a Favorites tab, a horse's saddlebags, a stash with room for 10, and handlers that make each prompt do what it says.

## Setup

```
ensure native-lib
ensure native-satchel
ensure example-satchel
```

## Commands

| Command | What it does |
| --- | --- |
| `/satchel_example` | Opens the satchel, as the satchel key does. The player's items show Favorite on X, a hold (the satchel's `extra2` prompt with `extra2Hold`, `favoriteSlot`); completing it puts the item in the Favorites tab, second after Recent, and turns the prompt into Unfavorite. |
| `/satchel_example horse` | Opens the satchel with the horse's saddlebags, on the Horse tab. |
| `/satchel_example stash` | Opens the satchel on the stash's tab, after the player's tabs: 3 items in a stash with room for 10, the rest of the last row locked. Take (Z, the satchel's `extra1` prompt) moves one of a stash item into the satchel, Store (Z on the player's items, in folders too) one of a satchel item into the stash. `/satchel_example stash extra2` puts them on X, the `extra2` prompt, in place of `moveSlot`, and Favorite on Z. An item of a folder, such as the Cabin Key, goes into the same folder in the stash, which takes one slot, and back into the player's folder on Take. |
| `/satchel_example shop` | Opens the satchel as a shop's sell screen, which shows the items' value. The bread, first in Provisions, also shows its total value (75¢ for the stack of 3, `totalValue`) and a second line under it (`selectionLabel` and `selectionValue`, "Offer for all: 60¢"). Folder tiles, such as the Keys on the Recent tab, show how many items they hold in the footer. |
| `/satchel_example foldertest` | Opens the satchel with test prompts on the Keys folder's tile: Test Z (`extra1`) and Test X (`extra2`), presses that post a notice. Any other open takes them off. |
| `/satchel_example reset` | Gives every item back. |

## What to try

- Eat the bread, drink the whiskey, use the tonic: each takes one. The tonic is full (10 of 10).
- Hold to cook the prime beef: it becomes cooked meat.
- Open the cigarette card folder and send the cards.
- Flip the Lucky Coin in the Quest tab: the footer says how it landed.
- Drop or discard the lockpicks, and open the Keys folder (its keys only show inside it).
- In the stash, Take a bread: the stash's count drops and the satchel's rises. Past 10 of 10 in
  the satchel, Take is refused with a notice. Store items until the stash's 10 slots are full: an
  11th is refused too.
- In the stash, open a folder of the player's, such as the Keys: its items show Store on Z too.
  Store the Cabin Key: the stash shows the Keys folder with the key inside.
- In an open folder's list the game draws nothing on X / RT, so Favorite shows on Z / LT there. In
  the stash, where Z is Store, folder items show only Store; with `stash extra2` only Favorite.
- Hold Favorite on the bread and on the Cabin Key (open the Keys folder in the Quest tab first): both show in
  the Favorites tab, the key on its own, with live counts. Hold Unfavorite on one there and it leaves the
  tab; the tab says it is empty once none are left. Favorites last until the resource restarts.
