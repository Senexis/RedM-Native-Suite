# Player Actions

What the player does on the screens arrives as an event with the handles it is about. The screens
change nothing by themselves: set what changed, or call `event:Refuse(text)` to show why nothing
did. The text shows as the tooltip until the focus moves: in red on the role cards, and plain on a
role's page, whose tooltip takes no color or markup.

```lua
NativeRoles.AddEventHandler("buy", function(event)
    local ok, reason = MyServer.Buy(event.role.id, event.item.id)
    if ok then
        event.item:SetOwned(true)
    else
        event:Refuse(reason)
    end
end)
```

Each handler runs in a thread of its own, so it may wait for your server.

| Event | When | Fields |
| --- | --- | --- |
| `unlock` | The player held Unlock on a locked card with an `unlockPrice` | `role` |
| `claim` | The player used the accept prompt of an item whose `price` is `{}` | `role`, `item` |
| `buy` | The player used the accept prompt of an item with a price | `role`, `item` |
| `tokens` | The player held the token prompt of an item with `tokens` | `role`, `item` |

Only a prompt the screens show sends its event: an item that isn't `unlocked`, or is `owned`,
sends none.

Other events tell you what the player looks at; they need no answer:

| Event | Fields |
| --- | --- |
| `open` | none |
| `close` | `reason`: `"back"`, `"script"`, `"interrupt"`, `"disabled"` or `"stopped"` |
| `focus` | `role`, and on a role's page `rank` (the focused rank, or the item's rank) and `item` |
| `page` | `role`: its page shows |
| `start` | `native-roles` started again: add your roles again |

`NativeRoles.AddEventHandler` returns a function that stops listening.

The unlock and take sounds play when your handler sets `locked` to `false` or `owned` to `true`
while the screens are open.
