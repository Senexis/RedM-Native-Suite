# Events

Listen with `NativeRewards.AddEventHandler(name, handler)` on the client. Each handler gets the
event in a thread of its own. See [Player Actions](/rewards/pass/actions) for what each action
expects.

| Event | When | Fields |
| --- | --- | --- |
| `open` | The page opened, by `Open`, `OpenFor`, the tile or a toast | `pass` |
| `close` | The page closed | `pass`, `reason`: `"back"`, `"script"`, `"interrupt"`, `"disabled"`, `"ended"` or `"stopped"` |
| `focus` | A reward has the focus, or none | `pass`, `rank`, `reward` |
| `page` | The season page moved to another page | `pass`, `page` |
| `info` | A VIP page shows | `pass`, `page`: `"purchase"`, `"welcome"` or `"info"` |
| `claim` | A reward's `"claim"` prompt | `pass`, `rank`, `reward`, `Refuse` |
| `skip` | A reward's `"skip"` prompt | `pass`, `rank`, `reward`, `Refuse` |
| `buyVip` | The purchase page's buy prompt | `pass`, `Refuse` |
| `start` | `native-rewards` started again: set your pass and tile again | none |

```lua
NativeRewards.AddEventHandler("claim", function(event)
    print(("Claim rank %d's %s reward"):format(event.reward.rank, event.reward.track))
end)
```
