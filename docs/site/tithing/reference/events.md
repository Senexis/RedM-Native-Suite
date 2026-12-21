# Events

`native-tithing` raises local client events, which any resource can hear with `AddEventHandler`.

| Event | Arguments | When |
| --- | --- | --- |
| `native-tithing:shown` | `resource` | A panel showed. |
| `native-tithing:hidden` | `resource` | A panel was hidden. |
| `native-tithing:replaced` | `resource`, `byResource` | A resource's panel was replaced by another's. |

`resource` is the resource whose panel it is. Every `NativeTithing.Show` raises `shown`. A panel
that another resource replaces raises `replaced`, not `hidden`; a resource that replaces its own
panel raises `shown` only. A stopped resource's panel raises `hidden`.

```lua
AddEventHandler("native-tithing:replaced", function(resource, byResource)
    if resource ~= GetCurrentResourceName() then return end
    print(("%s took over the tithing panel"):format(byResource))
end)
```
