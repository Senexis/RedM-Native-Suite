# Events

`NativeCatalog.AddEventHandler(name, handler, options?)` listens to events on **your own**
catalogs, after their handlers have run, whether or not a handler is set. With
`{ allResources = true }` it hears every resource's catalogs. It returns a function that stops
listening. An unknown event name, or a handler that isn't a function, prints a warning and
listens to nothing.

```lua
local off = NativeCatalog.AddEventHandler("close", function(event)
    print(("Catalog closed: %s"):format(event.reason))
end)
```

Each event has the same `event` as the matching [handler](/catalog/book/prompts#handlers):
`event.catalog`, `event.section`, `event.item`, `event.data`, `event.page` and `event.context`,
plus:

| Event | When | Extra in `event` |
| --- | --- | --- |
| `open` | The book opened. | |
| `close` | The book closed. | `reason` |
| `turn` | A page turn ended. | `page`, `section` |
| `focus` / `blur` | Focus moved onto or off an item. | |
| `select` | Select. | |
| `buy` | The Buy hold completed. | |
| `view` | View. | `shown`, or `weapon = true` |
| `customize` | A customization menu opened or closed. | `open` |
| `prompt` | An extra prompt. | `prompt` |

## Close reasons

| Reason | Means |
| --- | --- |
| `"player"` | The player closed the book. |
| `"script"` | `book:Close()`, `NativeCatalog.Close()` or `book:Remove()`. |
| `"disabled"` | A resource turned the suite's UIs [off](/lib/guide/interrupts#turning-every-ui-off). |
| `"stop"` | `native-catalog` or the catalog's resource stopped. |
| `"error"` | Something went wrong in `native-catalog`. |
| `"damage"`, `"dead"`, `"combat"`, `"turret"`, `"mounted"`, `"water"`, `"moving"`, `"horse"`, `"fade"` | An [interrupt](/catalog/reference/configuration#library-settings) started. The game putting the handheld book away by itself as the player is hurt or set on fire is `"damage"` too. |
