# Events

`native-business` raises local client events, which any resource can hear with
`AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `native-business:shown` | `resource`, `business` | A board showed. |
| `native-business:hidden` | `resource` | A board was hidden, by its resource, by a call or because the resource stopped. A replaced board raises `replaced` instead. |
| `native-business:replaced` | `resource`, `byResource` | A resource's board was replaced by another resource's. Not raised when a resource replaces its own. |

`resource` is the resource whose board it is, and `business` its business (`"trader"`,
`"stewPot"` or `"moonshine"`).

```lua
AddEventHandler("native-business:replaced", function(resource, byResource)
    if resource ~= GetCurrentResourceName() then return end
    print(("%s took over the business board"):format(byResource))
end)
```
