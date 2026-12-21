# Events

`NativeShop.AddEventHandler(name, handler, options?)` listens to events on **your own** menus,
after their handlers have run, whether or not a handler is set. It returns a function
that stops listening.

```lua
local off = NativeShop.AddEventHandler("close", function(event)
    print(("Shop closed on %s: %s"):format(event.menu.id, event.reason))
end)
```

| Option | Default | What it does |
| --- | --- | --- |
| `phase` | `"after"` | `"before"` runs the handler ahead of the event, where it can cancel it. See [Before events](#before-events). |
| `allResources` | `false` | `true` hears the menus of every resource, not only your own. See [Every resource's menus](#every-resource-s-menus). |

## Before events

A handler with `phase = "before"` runs before the event happens and before the item's or menu's
own handler. It cancels the event by returning `false` or calling `event:Cancel()`: then nothing
happens, the item's handler does not run and the event's "after" handlers are not called. Three
events have a before phase:

| Event | Canceling it |
| --- | --- |
| `open` | Keeps the shop closed: `NativeShop.Open` returns `false, "canceled"`. |
| `prompt` | Ignores the press: no handler runs and Select opens no menu. A canceled left or right press also keeps the row's value. |
| `change` | Keeps the row's value. The event has the new `value` and the `previous` one. |

```lua
-- Nobody buys while the store is being robbed
NativeShop.AddEventHandler("prompt", function(event)
    if event.prompt == "select" and storeIsBeingRobbed then
        event.item:SetTooltip("~COLOR_RED~The clerk is busy")
        return false
    end
end, { phase = "before" })

-- Cap a stepper without writing it into its own onChange
NativeShop.AddEventHandler("change", function(event)
    if event.item and event.item.id == "volume" and event.value > 3 then
        event:Cancel()
    end
end, { phase = "before" })
```

A before handler runs while the core waits for its answer, so it must return straight away: it
must not `Wait`, and one that does is stopped and the event goes ahead. Changing items, tooltips
and other keys from it is fine.

## Every resource's menus

With `allResources = true` a handler hears the events of every resource's menus, in either
phase: for logging, a framework that blocks shops during a job, or a server-wide rule. The
event's `menu` is a handle to the other resource's menu, so `event.menu.key` names it
(`"resource:id"`), and `event.item` works the same way. `event.data` stays with the resource that
owns the item, so it is nil here. The owner's before handlers run first, then those of other
resources, and the first one that cancels stops the rest.

```lua
NativeShop.AddEventHandler("open", function(event)
    if LocalPlayer.state.jailed then return false end
end, { phase = "before", allResources = true })
```

## Shop events

| Event | When | `event` |
| --- | --- | --- |
| `open` | the shop opens on one of your menus | `menu` |
| `close` | the shop closes | `menu`, `reason` |
| `enter` / `leave` | a menu is shown or left | `menu`, `from` / `to` |
| `focus` / `blur` | an item gets or loses focus | `menu`, `item`, `index` |
| `prompt` | any prompt is used, left or right included | `menu`, `item`, `index`, `prompt` (`"select"`, `"option"`, `"adjust"`, ..., or a key or extra prompt's name), `direction` |
| `seen` | an [unseen item](/shop/menus/items#unseen-items) is focused | `menu`, `item`, `index`, `data` |
| `change` | a value changes, after the row's [debounce](/shop/menus/values#debounce), and again when a refused change [rolls back](/shop/menus/values#the-value) | `menu`, `item`, `value`, `previous`, and `text` on a [value row](/shop/menus/values); `changed` on a row with a [default](/shop/menus/values#defaults-restore-default); `reset = true` after Restore Default; `rolledBack = true` on a roll back |
| `tab` | the tab changes | `menu`, `tab`, `previous` |
| `search` | a menu's [search](/shop/menus/search) changes | `menu`, `search` |
| `filter` | a menu's [filter](/shop/menus/filter) changes | `menu`, `filter` |
| `sort` | a menu's [sort](/shop/menus/sort) changes | `menu`, `sort` |
| `permission` | one of your [permissions](/shop/menus/permissions) is allowed or denied | `permission` (its name), `allowed` |
| `language` | any resource picked another [language](/shop/guide/translations#picking-a-language) | `language` (its code) |
| `units` | any resource picked [units](/shop/guide/formatting#units) for the player | `setting` (`"measurements"`, `"weight"`, `"temperature"` or `"clock"`), `metric` |

Events of a menu or item also carry the other fields of a [handler's `event`](/shop/menus/prompts#handlers), such as `value`, `context`, `search`, `filter` and `sort`.

Close reasons:

| Reason | Why |
| --- | --- |
| `"player"` | The player closed it. |
| `"picked"` | The player picked a row of a [picker](/shop/menus/pickers#pickers) that opened the shop. |
| `"script"` | `NativeShop.Close()` or `menu:Remove()`. |
| `"hide"` | `NativeShop.Hide()`. |
| `"disabled"` | A resource called `NativeShop.Disable()`. |
| `"error"` | The shop's UI did not launch, a menu's items builder failed with no menu to go back to, or something went wrong in the core. |
| `"stop"` | The core resource stopped. |
| `"damage"`, `"dead"`, `"combat"`, `"turret"`, `"mounted"`, `"carrying"`, `"water"`, `"moving"`, `"horse"`, `"fade"` | An [interrupt](/shop/menus/navigation#options) started. |
| `"idle"` | The player gave no input for the [idle](/shop/menus/navigation#idle) time. |
| `"condition"`, or your own | A menu's [close condition](/shop/menus/navigation#close-conditions) returned `true`, or that reason. |

The catalog book's events are [Native Catalog's](/catalog/reference/events), with
`NativeCatalog.AddEventHandler`.

## Server events

On the server, the core fires one plain server event, for `AddEventHandler` in any server script:

| Event | When | Arguments |
| --- | --- | --- |
| `native-lib:audit` | a call to an audited [server callback](/shop/menus/server-actions#audit-log) is answered | `entry`: `resource`, `name`, `player`, `playerName`, `arguments`, `status`, `ok`, `reason`, `time` |
