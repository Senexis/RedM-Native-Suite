# Items

The item wheel and the horse item wheel show the items in the player's game inventory satchel, and the fishing wheel shows its fishing tackle (see
[Tackle](/quickselect/wheels/fishing#tackle)). Your resource puts its own items there with a count:

![The item wheel with the Bread Roll focused: Provisions, Bread Roll, its health effect and description, and Release Tab To Use](/screenshots/quickselect/item-wheel.webp)

```lua
NativeQuickSelect.SetItem("CONSUMABLE_BREAD_ROLL", 3)
NativeQuickSelect.SetItem("CONSUMABLE_CARROT", 4) -- the horse item wheel shows horse treats
```

- The item is its name in the game's item database (or its hash). The wheel shows the game's own
  picture, name and description for it.
- Only items the game lists for the quick select wheels show there, whatever their count.
- The count is the player's whole count of that item in the game inventory: setting 3 makes it
  3, whatever was there before. `0` takes it out.
- `NativeQuickSelect.GetItems()` gives your items and counts; `ClearItems()` takes them all out.
- Your items are your own: `select` and `highlight` for them reach your resource with the item
  as you named it. Another resource listening with `allResources` gets
  `{ resource = "your-resource", id = "CONSUMABLE_BREAD_ROLL" }`. When two resources set the same
  item, the last one owns it.
- When your resource stops, its items leave the wheel. When `native-quickselect` restarts, your
  resource gives them again by itself.
- The counts are put back each time the wheel opens and when the player spawns, in case something
  else changed the game inventory.

## Using an item

Nothing is used by itself. When the player picks your item, your resource hears `select` and does
what using it means, then sets the new count:

```lua
NativeQuickSelect.AddEventHandler("select", function(event)
    local counts = NativeQuickSelect.GetItems()
    if event.item == "CONSUMABLE_BREAD_ROLL" and counts[event.item] then
        NativeQuickSelect.SetItem(event.item, counts[event.item] - 1)
        -- ... restore some health
    end
end)
```

With the counts on the server, ask the server and set the count it sends back, as in the
[Quick Start](/quickselect/guide/quick-start).

## Setter forms

`NativeQuickSelect.Set(key, value)`, `Set({ ... })`, `Update({ ... })` and `Get(key)` take the keys
`items` (item to count, merged), `tackle`, `blocked`, `putAway` and `horsePanel`, and each key has a
`Set<Key>` and `Get<Key>` form, such as `NativeQuickSelect.SetTackle("lure")` and `GetItems()`.
