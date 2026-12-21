# Events

Listen with `NativeRoles.AddEventHandler(name, handler)` in your client script. Each handler runs
in a thread of its own and gets one event table, with the handles it is about. See
[Player Actions](/roles/roles/actions).

| Event | Fields | Answer |
| --- | --- | --- |
| `open` | none | none |
| `close` | `reason`: `"back"`, `"script"`, `"interrupt"`, `"disabled"` or `"stopped"` | none |
| `focus` | `role`, `rank`, `item` | none |
| `page` | `role` | none |
| `unlock` | `role` | set what changed, or `event:Refuse(text)` |
| `claim` | `role`, `item` | set what changed, or `event:Refuse(text)` |
| `buy` | `role`, `item` | set what changed, or `event:Refuse(text)` |
| `tokens` | `role`, `item` | set what changed, or `event:Refuse(text)` |
| `start` | none: `native-roles` started again | add your roles again |

```lua
NativeRoles.AddEventHandler("unlock", function(event)
    if MyServer.Unlock(event.role.id) then
        event.role:SetLocked(false)
    else
        event:Refuse("You can't afford this.")
    end
end)
```
