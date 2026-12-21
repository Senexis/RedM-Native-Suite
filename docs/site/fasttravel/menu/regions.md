# Regions

The filter above the list shows one region at a time, and the player moves through them with left
and right. Each destination's `region` says which one lists it.

## The game's regions

By default (`regions = true`, or left out) the filter has the game's own regions, in the game's
order, with the game's names:

| Id | Name |
| --- | --- |
| `all` | All: every destination |
| `ambarino` | Ambarino |
| `lemoyne` | Lemoyne |
| `west_elizabeth` | West Elizabeth |
| `new_hanover` | New Hanover |
| `new_austin` | New Austin |

## Your own regions

```lua
NativeFastTravel.Open({
    destinations = destinations,
    regions = {
        { id = "everywhere", label = "Everywhere", all = true },
        { id = "north", label = "North" },
        { id = "south", label = "South" },
    },
    region = "north", -- the region it opens on; the first by default
})
```

A region with `all = true` lists every destination. The game's "All" is
`CAMP_LOCATION_CATEGORY_ALL`; when RedM has no text for it, the menu shows the game's other "All"
(`FILTER_ALL` and the like) in its place. With `regions = false` there is no filter:
every destination shows and the line above the list is empty.

## Moving through them

Left and right skip regions that list no destination, so a menu with stations in two regions only
moves between "All" and those two. The `region` event says which one the player moved to.
