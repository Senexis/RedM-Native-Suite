# Events

```lua
local off = NativeSatchel.AddEventHandler("use", function(event)
    print(event.item, event.inventory, event.count, event.prompt)
end)
```

Your handlers hear the events of your own items, tabs and folders; with `{ allResources = true }`
they hear every resource's, and another resource's item is `{ resource = ..., id = ... }`.
`open`, `close`, `folder` and `focus` on a folder are the satchel's own: every handler hears them.
A tab or folder of the game's raises its events for every handler too. The function returned
stops listening.

| Event | When | Fields |
| --- | --- | --- |
| `open` | It opened. | `inventories`, `category`, `mode` |
| `close` | It closed. | `reason`: `"back"` (the player closed it), `"script"`, `"interrupt"`, `"disabled"` or `"stopped"` (the satchel, or a resource that gave it items, tabs or folders, stopped) |
| `category` | The player moved to a tab. | `category`, `inventory` |
| `focus` | The player moved to an item or a folder. | `item` or `folder`, `inventory` |
| `folder` | The player opened a folder. | `folder`, `inventory` |
| `use` | The select prompt. | `item`, `inventory`, `count`, `prompt` (`"eat"`, `"drink"`, ..., or `"custom"` for a text of the item's own) |
| `hold` | The hold prompt. | `item`, `inventory`, `count`, `prompt` (`"breakdown"`, `"cook"` or `"custom"`) |
| `drop` | Drop. | `item`, `inventory`, `count` |
| `discard` | Discard All. | `item`, `inventory`, `count` |
| `send` | Send All, in a folder's list. | `item`, `inventory`, `count` |
| `extra1` | The [extra prompt](/satchel/inventory/prompts) on Z. | `item`, `inventory`, `count`; on a folder's tile `folder`, `inventory` |
| `extra2` | The extra prompt on X (on Z in an open folder's list, for an item without `extra1`). | `item`, `inventory`, `count`; on a folder's tile `folder`, `inventory` |

`open` also has a `"before"` phase, which runs before it opens and can stop it:

```lua
NativeSatchel.AddEventHandler("open", function(event)
    if isInJail then
        return false -- or event:Cancel()
    end
end, { phase = "before" })
```

A `"before"` handler must answer at once, without waiting.


## Client events

Local client events, for resources that don't load the API:

| Event | Arguments |
| --- | --- |
| `native-satchel:opened` | a table with `inventories`, `category` and `mode`, as `open` gives them |
| `native-satchel:closed` | the reason, as `close` gives it |
