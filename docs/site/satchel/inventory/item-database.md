# The Item Database

An item with `itemDatabase` gets these keys from the game, unless it sets them itself. Setting a
key to `false` keeps the game's value out.

![An item database item's name, effect icons and description](/screenshots/satchel/item-effects.webp)

| Key | From |
| --- | --- |
| `label`, `description` | The game's name and description for the item. A `label` or `description` the item sets wins. |
| `image` | Its inventory icon. |
| `effects` | Its effects. |
| `quality` | 3 for legendary or perfect, 2 for high, 1 for poor. |
| `special` | Overpowered, or tagged legendary. |
| `category`, `folder` | Its tags, through the categories' and folders' `tags`. |
| `use` | As the game's satchel picks it: drink or eat for food and drink, use for other consumables, equip for watches, read for documents. |
| `hold` | `"breakdown"` for items the game breaks down, `"cook"` for raw meat and fish. |
| `drop`, `discard` | `true`, unless the game says the item can't be discarded (set `drop` and `discard` on the item to allow it anyway). |

A focused item from the item database also shows the game's preview of how it changes the cores
outside shop mode, unless the item sets `preview = false`. An item's own `category` or `folder`
wins over its tags, and `false` keeps the tags from picking one.

