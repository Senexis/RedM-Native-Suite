# Introduction

`native-satchel` shows a satchel: the tabs along the top, a grid of items, folders
that open into lists, and the selected item's name, description, effects and value, with the
game's prompts to use, eat, drink, read, cook, break down, drop, discard and send. Your resource
gives it items; the player acts on them and your resource decides what happens.

![The satchel on the Recent tab, with the item grid, the focused item's name and description, and the footer](/screenshots/satchel/satchel.webp)

The satchel is a view. It never changes an item by itself: when the player eats bread, your
resource hears it, checks it (on the server, if your inventory lives there) and sets the new
count. Each resource's items are its own, so several resources can fill the same satchel.

## How it is laid out

- **Inventories** are sets of items: `"player"` (the satchel itself) and any other you name,
  such as `"horse"` or `"stash"`. Each open shows the inventories it asks for.
- **Categories** are the tabs. Each belongs to one inventory: the player's Recent, Provisions,
  Remedies, Ingredients, Materials, Kit, Valuables and Documents, and one tab each for the horse,
  wagon, donations, send and sell inventories. You can add your own.
- **Folders** group items of one category into one tile that opens into a list.

## Concepts

| Word | Meaning |
| --- | --- |
| **Satchel** | The game's satchel UI. One is open at a time. |
| **Inventory** | A set of items, such as `"player"` or `"horse"`. |
| **Category** | A tab, belonging to one inventory. |
| **Folder** | A tile that groups items of one category and opens into a list. |
| **Item** | One entry your resource gives, with its count and keys. |
| **Item database** | The game's own data for its items, which can fill an item's name, picture, effects and prompts. |

## Where to go next

- [Installation](./installation) to get the satchel running.
- [Quick Start](./quick-start) for a first satchel.
- [Items](/satchel/inventory/items) for every key of an item.
