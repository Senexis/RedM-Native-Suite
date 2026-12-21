# Events

## API events

`NativeCrafting.AddEventHandler(name, handler, options)` hears the menu your resource opened, or
with `allResources = true` every resource's. Handlers run in a thread of their own, except
`before` handlers, which run at once and must not wait.

| Event | Event keys | When |
| --- | --- | --- |
| `open` | `category` | The menu opened. With `phase = "before"`, before it opens: return `false` or call `event:Cancel()` to keep it closed (`Open` returns `"canceled"`). |
| `close` | `reason` | The menu closed: `"back"` (Leave), `"script"` (`Close` or `CloseFor`), `"interrupt"`, `"disabled"` (a resource turned the suite's UIs off) or `"stopped"` (the resource that opened it stopped). |
| `category` | `category` | The player moved to another tab: its id. |
| `focus` | `recipe` | The player moved to a recipe: its handle (its id for another resource's menu). |
| `variant` | `recipe`, `variant` | The player showed another variant of a recipe: set what its ingredients allow. |
| `crafted` | `recipe`, `item`, `variant`, `count`, `amount`, `ingredients` | A craft succeeded, as [the craft](/crafting/menu/crafting#the-craft). |

```lua
local off = NativeCrafting.AddEventHandler("crafted", function(event)
    print(("Made %d of %s"):format(event.amount, event.item))
end)
```

The function `AddEventHandler` returns stops listening.

## Local events

`native-crafting` also raises local client events, which any resource can hear with
`AddEventHandler`:

| Event | Arguments | When |
| --- | --- | --- |
| `native-crafting:opened` | `details` (`category`) | A menu opened. |
| `native-crafting:closed` | `reason` | A menu closed. |
