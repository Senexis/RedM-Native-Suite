# Categories

The satchel has the game's tabs (listed below); add your own with `NativeSatchel.AddCategory`. A tab you add
goes after the others, or after the tab its `after` names, and is removed when your resource
stops. The game has room for 11 tabs in one open; the rest are left out with a warning.

![The satchel's tab strip with the Recent tab selected](/screenshots/satchel/categories.webp)

```lua
NativeSatchel.AddCategory({
    id = "quest",
    inventory = "player",
    icon = "satchel_nav_valuables",
    title = "Quest",
    description = "Things you picked up on your journey.",
    empty = { description = "Nothing for your journey yet." },
})
```

| Key | Is |
| --- | --- |
| `id` | Its id, which items name in `category`. |
| `inventory` | The inventory it shows, `"player"` by default. |
| `after` | The id of the tab it follows, in its inventory's tabs: `"recent"` puts it second. Left out, it goes last. |
| `show` | `"recent"`: the inventory's newest items, at most `maxItems` (16 by default), with the items in folders unless `folderItems = false`. `"all"`: every item in the inventory. Left out: the items and folders of this category, and the items whose `categories` list it. |
| `icon` | Its icon, a texture in `satchel_textures` (the tab strip reads no other dictionary). |
| `title` | Its title. |
| `description` | What the panel says under the title while no item or folder is focused: on an empty slot, and on an empty tab unless `empty` says otherwise. The game's tabs have the game's ("Stores your most recently collected items."). |
| `empty` | `{ label, description }`: what the panel says while the tab holds no item or folder, on its empty slots too; `label` is the title and `description` the tab's when left out. |
| `locked` | `{ label, description }`: what the panel says on a locked slot, whether or not the tab holds items; `label` is the title and `description` "This slot is locked." (native-lib's `slots.locked`, in the player's language) when left out. |
| `slots` | The satchel's capacity: free slots show empty, and the rest of the last row locked. A focused empty slot shows the tab's title and `description`, so a stash that holds items never shows its `empty` text. Locked slots show `locked`. |
| `tags` | Item database tags that put an item in this tab. |
| `lockedImage` | The image of a locked slot, `{ "generic_textures", "lock" }` by default. |
| `maxItems`, `folderItems` | A `"recent"` tab's most items (16) and whether it shows items that are in folders (`true`). |

![The example stash with a locked slot focused: Stash, "Buy more stash space to use this slot."](/screenshots/satchel/stash-locked.webp)

## A tab of chosen items

An item shows in its own tab, and also in each tab its `categories` key lists, on its own there
(outside its folder). A Favorites tab is a tab that items list once the player marks them; the
example's Favorite and Unfavorite are an [extra prompt](./prompts) per item:

```lua
NativeSatchel.AddCategory({
    id = "favorites",
    after = "recent",
    icon = "satchel_nav_fire",
    title = "Favorites",
    description = "The items you marked as favorites.",
    empty = { description = "Mark items as favorites to find them here." },
})

NativeSatchel.UpdateItem("bread", { categories = { "favorites" }, extra2 = "Unfavorite" })
NativeSatchel.UpdateItem("bread", { categories = NativeSatchel.unset, extra2 = "Favorite" })
```

![The example's Favorites tab, second after Recent with the fire icon: a Bread Chunk and the Cabin Key, which shows its Keys folder's picture outside the folder](/screenshots/satchel/tab-favorites.webp)

The game's tabs are `recent`, `provisions`, `remedies`, `ingredients`, `materials`, `kit`,
`valuables` and `documents` for `"player"`, then `horse`, `wagon`, `donations`, `send` and `sell`,
each for the inventory of the same name. `NativeSatchel.GetCategoryHandle(id)` gives a handle to
one of the game's tabs too: its keys change it for every open (such as `slots`, the satchel's
capacity), and the game's comes back when your resource removes it or stops.

The player's tabs, with the `quest` tab from the example above (`remedies` is titled Tonics):

::: details Recent
![The Recent tab: the newest items, with the Keys folder tile focused and its Carrying 2 footer](/screenshots/satchel/tab-recent.webp)
:::

::: details Provisions
![The Provisions tab: four food items with counts; Bread Chunk is focused, with its health icon and Carrying 3 of 10](/screenshots/satchel/tab-provisions.webp)
:::

::: details Tonics
![The Tonics tab: two bottles; the focused Tennessee Whiskey Bottle shows four effect icons with level badges](/screenshots/satchel/tab-tonics.webp)
:::

::: details Ingredients
![The Ingredients tab: a Prime Beef Joint with a count of 2](/screenshots/satchel/tab-ingredients.webp)
:::

::: details Materials
![The Materials tab: pelts, a carcass and feathers with quality stars; Good Wolf Carcass is focused](/screenshots/satchel/tab-materials.webp)
:::

::: details Valuables
![The Valuables tab: a Gold Pendant Necklace](/screenshots/satchel/tab-valuables.webp)
:::

::: details Documents
![The Documents tab: the Collector's Tarot Cards - Swords folder tile](/screenshots/satchel/tab-documents.webp)
:::

::: details Quest
![The Quest tab added with AddCategory: the Keys folder, a letter, a coin and a lock with a count of 5](/screenshots/satchel/tab-quest.webp)
:::
