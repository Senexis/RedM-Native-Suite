# Events

`native-leaderboard` raises local client events, which any resource can hear with
`AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `native-leaderboard:opened` | `screen`, `resource` | A screen opened: `"standings"` or `"results"`. |
| `native-leaderboard:closed` | `screen`, `reason`, `resource` | A screen closed. `reason` is `"accept"`, `"back"`, `"script"`, `"released"` (the hold key), `"interrupt"`, `"game"`, `"replaced"`, `"removed"`, `"disabled"` or `"stopped"`. |
| `native-leaderboard:action` | `action`, `resource`, `row` | An action, before its default: a results prompt was used, the [cursor](/leaderboard/board/screens#the-cursor) moved (`"focus"`, with the id of the row it moved to as `row`), or a screen closed (`"closed"`) or the board was replaced (`"replaced"`). |

`resource` is the resource whose board it is.

```lua
AddEventHandler("native-leaderboard:closed", function(screen, reason, resource)
    if resource ~= GetCurrentResourceName() then return end
    print(("The %s closed: %s"):format(screen, reason))
end)
```

A board's own `onAction` is the simpler way to hear its own prompts.
