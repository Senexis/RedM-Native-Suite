# Events

Listen with `NativeShelf.AddEventHandler(name, handler)` on the client. Each handler gets the
event in a thread of its own.

| Event | When | Fields |
| --- | --- | --- |
| `examine` | The player examines a good: the examine card opens | `item`, `entity` |
| `putBack` | The player puts an examined good back | `item`, `entity` |
| `buy` | The player took a good in buy mode | `item`, `entity`, `quantity`, `examined`, `price`, `gold` |
| `take` | The player took a good with no store mode | `item`, `entity`, `quantity`, `examined`, `price`, `gold` |
| `steal` | The player stole a good in steal mode | `item`, `entity`, `quantity`, `examined`, `price`, `gold` |
| `start` | `native-shelf` started again, and the API gave it your goods and mode | none |

`item` is the good's handle (its `id` is the item's unsigned hash), `entity` the shelf prop.
`examined` is `true` when the player took it from the examine card. `price` and `gold` are the
good's keys when it was taken.

The game has already taken the prop off the shelf when `buy`, `take` or `steal` arrives.
`native-shelf` charges, gives and adds bounty for nothing: that is the handler's job.

```lua
NativeShelf.AddEventHandler("steal", function(event)
    print(("Stole a good worth $%.2f"):format(event.price))
end)
```
