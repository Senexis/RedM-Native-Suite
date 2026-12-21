# Events

`native-honor` raises a local client event, which any resource can hear with `AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `native-honor:levelChanged` | `level`, `previous`, `resource` | The level changed, including when the resource that set it stopped (its name is `resource`). Setting the level it already has raises nothing. |

`level` and `previous` are 1-16, or `nil` for a cleared level. `resource` is the resource that set
it; a level set through the server API has `server:` before the server-side resource's name.

```lua
AddEventHandler("native-honor:levelChanged", function(level, previous)
    if level and previous and level < previous then
        print("Your honor went down")
    end
end)
```
