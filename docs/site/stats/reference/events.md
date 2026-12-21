# Events

`native-stats` raises local client events, which any resource can hear with `AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `native-stats:opened` | `page` | The screen opened: on the page asked for, or `nil` on the first screen. |
| `native-stats:page` | `page` | A page was selected: the player picked its card or tile, on the screen or in the pause menu's Player tile. A screen opened on one page alone raises `opened` with it. |
| `native-stats:closed` | `reason` | The screen closed: `"back"` (the player), `"script"` (`Close` or `CloseFor`), `"interrupt"`, `"disabled"` or `"stopped"`. |
| `native-stats:completionFocus` | `index`, `row` | The player moved onto a row of the [Total Completion](/stats/pause/completion) page: its place in `rows`, from 1, and the row. |

```lua
AddEventHandler("native-stats:page", function(page)
    if page == "stats" then
        RequestMyStatsFromServer()
    end
end)
```
