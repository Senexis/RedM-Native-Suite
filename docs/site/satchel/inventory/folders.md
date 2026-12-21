# Folders

A folder groups items of one category into one tile that opens into a list. It shows as a tile
once it holds its `minItems` items (2 by default); with fewer, its items show on their own, unless
they are `folderOnly`. native-satchel has the game's folders (cigarette cards, letters,
collectibles and so on), which the item database fills by tag; add your own with
`NativeSatchel.AddFolder`, and change one of the game's with `NativeSatchel.GetFolderHandle(id)`
(the game's comes back when your resource removes it or stops). An open folder whose last item
leaves, used up or moved, goes back to the tab's grid.

```lua
NativeSatchel.AddFolder({
    id = "keys",
    category = "quest",
    label = "Keys",
    description = "Keys to doors you may want to open again.",
    image = { "inventory_items", "folder_kit_keychain" },
})
```

![The open Collector's Tarot Cards - Swords folder: its title in the header and a list of three tarot cards](/screenshots/satchel/folder-open.webp)

::: details With its prompts
![The same open folder in full frame, with the example's Favorite on Z and the game's Send All, Read and Back prompts](/screenshots/satchel/folder-open-prompts.webp)
:::

| Key | Is |
| --- | --- |
| `id` | Its id, which items name in `folder`. |
| `category` | The tab it shows in. |
| `label`, `description` | Its tile's name and description. |
| `title` | The open folder's header; the label when left out. |
| `image` | `{ dict, texture }`. |
| `order` | Its place in its tab, lower first. |
| `tags` | Item database tags that put an item in this folder. |
| `count` | The number its tile shows: a whole number, or `true` for how many items it holds. The game's tiles show none. |
| `minItems` | The fewest items it needs to show as a tile; 2 by default. |
| `openEnabled` | `false` grays out its Open prompt. |
| `extra1`, `extra2` | [Extra prompts](./prompts) on its tile, with `extra1Hold`, `extra1Enabled`, `extra1Visible` and the same for `extra2`, as an item's. A press raises `extra1` or `extra2` with `folder`. |
| `tip` | The footer while its tile is focused. When left out, the footer counts the items it holds, as an item's count ("Carrying 3"). |
